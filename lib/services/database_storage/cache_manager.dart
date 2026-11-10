import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:anime_waifu/core/backend/backend_hardening.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/isolates/isolate_helpers.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cache Manager — AB145 unified LRU cache backed by SQLite.
///
/// Consolidates the previously scattered `SharedPreferences` caches into one
/// LRU manager (AB145) with:
/// * strict LRU (touch-on-read, oldest-first eviction, max 200 entries);
/// * SQLite persistence via [AppDB] (crash-safe, AB104-pattern) with
///   debounced single-flush writes instead of a full serialize per mutation;
/// * AB149 versioned keys (`cache_data_v2`) + one-time v1 migration;
/// * AB144 global memory-pressure hook, AB140 standard dispose, AB141
///   `catch (e, st)` → AppLogger, AB146 guarded broadcast emits, AB147 PII
///   audit entry point.
class CacheManager {
  static final CacheManager _instance = CacheManager._internal();
  factory CacheManager() => _instance;
  CacheManager._internal();

  static const int _maxCacheEntries = 200;
  static const Duration _defaultTTL = Duration(hours: 24);
  static const Duration _persistDebounce = Duration(milliseconds: 500);
  static const int _cacheVersion = 2;

  static String get _cacheKey => versionedKey('cache_data', _cacheVersion);
  static const String _legacyPrefsKey = 'cache_data';

  SharedPreferences? _prefs;
  // AB145: insertion-ordered LRU — reads re-insert to mark recency.
  final LinkedHashMap<String, CacheEntry> _cache =
      LinkedHashMap<String, CacheEntry>();
  final AsyncMutex _persistMutex = AsyncMutex();
  Timer? _persistTimer;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  // AB146: eviction notifications only when observed.
  final StreamController<String> _evictionController =
      StreamController<String>.broadcast();
  Stream<String> get onEvict => _evictionController.stream;

  Future<void> initialize() async {
    _isDisposed = false;
    try {
      _prefs = PrefsCache.instance;
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'PrefsCache unavailable: $e', e, st);
      _prefs = null;
    }
    await _load();
    MemoryPressureDispatcher.addListener(_onMemoryPressure);
    DisposableRegistry.instance.register(() async => dispose());
    AppLogger.debug(
      'CacheManager',
      '✅ Cache Manager initialized with ${_cache.length} entries',
    );
  }

  Future<void> _load() async {
    try {
      var raw = await AppDB.instance.get(_cacheKey);
      if ((raw == null || raw.isEmpty) && _prefs != null) {
        // AB149: migrate legacy unversioned payload once.
        try {
          final legacy = _prefs!.getString(_legacyPrefsKey);
          if (legacy != null && legacy.isNotEmpty) {
            raw = legacy;
            await AppDB.instance.set(_cacheKey, legacy);
            await _prefs!.remove(_legacyPrefsKey);
            AppLogger.info(
              'CacheManager',
              'Migrated legacy cache to $_cacheKey',
            );
          }
        } catch (e, st) {
          AppLogger.warn('CacheManager', 'Legacy migration failed: $e', e, st);
        }
      }
      if (raw == null || raw.isEmpty) return;
      Map<String, dynamic> map;
      try {
        // PERF-005: whole-cache blob can be large — decode off the UI thread.
        map = shouldOffloadToIsolate(raw)
            ? await compute(decodeJsonObject, raw)
            : decodeJsonObject(raw);
      } catch (e, st) {
        AppLogger.warn('CacheManager', 'initialize decode failed: $e', e, st);
        return;
      }
      for (final entry in map.entries) {
        try {
          final v = StrictJson.asStringMap(entry.value);
          if (v == null) continue;
          final expiresAt = StrictJson.asDateTime(v['expiresAt']);
          final createdAt = StrictJson.asDateTime(v['createdAt']);
          if (expiresAt == null || createdAt == null) continue;
          if (expiresAt.isBefore(DateTime.now())) continue;
          _cache[entry.key] = CacheEntry(
            key: entry.key,
            value: '${v['value'] ?? ''}',
            expiresAt: expiresAt,
            createdAt: createdAt,
          );
          if (_cache.length >= _maxCacheEntries) break;
        } catch (e, st) {
          AppLogger.warn(
            'CacheManager',
            'Skipping corrupt entry ${entry.key}: $e',
            e,
            st,
          );
        }
      }
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'Load failed: $e', e, st);
    }
  }

  /// Cache data with TTL.
  Future<void> cache(
    String key,
    dynamic value, {
    Duration ttl = _defaultTTL,
  }) async {
    if (_isDisposed) return;
    final safeKey = key.length > 256 ? key.substring(0, 256) : key;
    try {
      final encoded = jsonEncode(value);
      final entry = CacheEntry(
        key: safeKey,
        value: encoded,
        expiresAt: DateTime.now().add(ttl),
        createdAt: DateTime.now(),
      );
      // AB145 strict LRU: refresh recency, then evict oldest while over cap.
      _cache.remove(safeKey);
      _cache[safeKey] = entry;
      while (_cache.length > _maxCacheEntries) {
        final oldestKey = _cache.keys.first;
        _cache.remove(oldestKey);
        addIfListening(_evictionController, oldestKey);
      }
      _schedulePersist();
      AppLogger.debug(
        'CacheManager',
        '✅ Cached: $safeKey (TTL: ${ttl.inHours}h)',
      );
    } catch (e, st) {
      AppLogger.warn('CacheManager', '❌ Error caching data: $e', e, st);
    }
  }

  /// Get cached data — LRU touch on hit.
  Future<T?> get<T>(String key) async {
    try {
      final entry = _cache[key];
      if (entry == null) return null;
      if (entry.expiresAt.isBefore(DateTime.now())) {
        await remove(key);
        return null;
      }
      // LRU recency bump.
      _cache.remove(key);
      _cache[key] = entry;
      final decoded = jsonDecode(entry.value);
      // Strict cast: wrong-typed cache payloads are treated as misses.
      if (decoded is T) {
        AppLogger.debug('CacheManager', '✅ Cache hit: $key');
        return decoded;
      }
      if (T == String && decoded is String) {
        return decoded as T;
      }
      // Allow num/int/double cross-casts from JSON numbers.
      if (decoded is num && (T == int || T == double || T == num)) {
        if (T == int) return decoded.toInt() as T;
        if (T == double) return decoded.toDouble() as T;
        return decoded as T;
      }
      AppLogger.warn('CacheManager', 'Type skew for $key — treating as miss');
      return null;
    } catch (e, st) {
      AppLogger.warn(
        'CacheManager',
        '❌ Error retrieving cached data: $e',
        e,
        st,
      );
      return null;
    }
  }

  /// Cache image URL.
  Future<void> cacheImageUrl(String url, String base64Data) async {
    await cache('img_$url', base64Data, ttl: const Duration(days: 7));
  }

  /// Get cached image.
  Future<String?> getCachedImage(String url) async {
    return get<String>('img_$url');
  }

  /// Lazy load data - only load if not cached.
  Future<T?> lazyLoad<T>(
    String key,
    Future<T> Function() loader, {
    Duration ttl = _defaultTTL,
  }) async {
    try {
      final cached = await get<T>(key);
      if (cached != null) return cached;
      final data = await loader();
      await cache(key, data, ttl: ttl);
      return data;
    } catch (e, st) {
      AppLogger.warn('CacheManager', '❌ Error in lazy load: $e', e, st);
      return null;
    }
  }

  /// Remove cached data.
  Future<void> remove(String key) async {
    try {
      _cache.remove(key);
      _schedulePersist(immediate: true);
      AppLogger.debug('CacheManager', '✅ Removed from cache: $key');
    } catch (e, st) {
      AppLogger.warn('CacheManager', '❌ Error removing cached data: $e', e, st);
    }
  }

  /// Clear all cache (AB117-pattern: also the memory-pressure escape hatch).
  Future<void> clearAll() async {
    try {
      _cache.clear();
      _persistTimer?.cancel();
      await _persistMutex.run(() async {
        await AppDB.instance.delete(_cacheKey);
      });
      AppLogger.debug('CacheManager', '✅ Cache cleared');
    } catch (e, st) {
      AppLogger.warn('CacheManager', '❌ Error clearing cache: $e', e, st);
    }
  }

  /// Clean expired entries.
  Future<void> cleanExpired() async {
    try {
      final now = DateTime.now();
      final expiredKeys = _cache.entries
          .where((e) => e.value.expiresAt.isBefore(now))
          .map((e) => e.key)
          .toList();
      for (final key in expiredKeys) {
        _cache.remove(key);
        addIfListening(_evictionController, key);
      }
      if (expiredKeys.isNotEmpty) {
        await _persistNow();
        AppLogger.debug(
          'CacheManager',
          '✅ Cleaned ${expiredKeys.length} expired cache entries',
        );
      }
    } catch (e, st) {
      AppLogger.warn('CacheManager', '❌ Error cleaning cache: $e', e, st);
    }
  }

  /// Get cache statistics.
  Future<CacheStats> getStats() async {
    await cleanExpired();
    var totalSize = 0;
    for (final entry in _cache.values) {
      totalSize += entry.value.length;
    }
    return CacheStats(
      entriesCount: _cache.length,
      totalSizeBytes: totalSize,
      maxSizeBytes: _maxCacheEntries,
      usagePercentage: _cache.isEmpty
          ? 0
          : (_cache.length / _maxCacheEntries) * 100,
    );
  }

  /// AB147: audit cached keys/values for PII or credential leakage.
  Future<List<String>> auditForPii() async {
    try {
      final snapshot = <String, Object?>{
        for (final e in _cache.entries) e.key: e.value.value,
      };
      return PiiAudit.auditMap(snapshot);
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'PII audit failed: $e', e, st);
      return <String>[];
    }
  }

  Future<void> _onMemoryPressure() async {
    try {
      await cleanExpired();
      // Trim oldest quarter on pressure so hot entries survive.
      final trimCount = _cache.length ~/ 4;
      for (var i = 0; i < trimCount && _cache.isNotEmpty; i++) {
        final oldest = _cache.keys.first;
        _cache.remove(oldest);
        addIfListening(_evictionController, oldest);
      }
      await _persistNow();
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'Pressure trim failed: $e', e, st);
    }
  }

  /// AB140: standard singleton dispose.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _persistTimer?.cancel();
    MemoryPressureDispatcher.removeListener(_onMemoryPressure);
    try {
      await _persistNow();
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'Dispose persist failed: $e', e, st);
    }
    try {
      await _evictionController.close();
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'Eviction stream close failed: $e', e, st);
    }
  }

  void _schedulePersist({bool immediate = false}) {
    if (_isDisposed) return;
    _persistTimer?.cancel();
    if (immediate) {
      unawaited(_persistNow());
      return;
    }
    _persistTimer = Timer(_persistDebounce, () async {
      if (_isDisposed) return;
      await _persistNow();
    });
  }

  Future<void> _persistNow() async {
    try {
      await _persistMutex.run(() async {
        await AppDB.instance.set(_cacheKey, jsonEncode(_serializeCache()));
      });
    } catch (e, st) {
      AppLogger.warn('CacheManager', 'Persist failed: $e', e, st);
    }
  }

  Map<String, dynamic> _serializeCache() {
    final result = <String, dynamic>{};
    for (final entry in _cache.entries) {
      result[entry.key] = entry.value.toJson();
    }
    return result;
  }
}

/// Cache Entry Model
class CacheEntry {
  final String key;
  final String value;
  final DateTime expiresAt;
  final DateTime createdAt;

  CacheEntry({
    required this.key,
    required this.value,
    required this.expiresAt,
    required this.createdAt,
  });

  bool get isExpired => expiresAt.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => <String, dynamic>{
    'key': key,
    'value': value,
    'expiresAt': expiresAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// Cache Statistics
class CacheStats {
  final int entriesCount;
  final int totalSizeBytes;
  final int maxSizeBytes;
  final double usagePercentage;

  CacheStats({
    required this.entriesCount,
    required this.totalSizeBytes,
    required this.maxSizeBytes,
    required this.usagePercentage,
  });

  String get humanReadableSize =>
      '${(totalSizeBytes / 1024 / 1024).toStringAsFixed(2)} MB';

  @override
  String toString() =>
      'CacheStats(entries: $entriesCount, size: $humanReadableSize, usage: ${usagePercentage.toStringAsFixed(1)}%)';
}

/// Global instance
final cacheManager = CacheManager();

/// C34 — Multi-Level Cache: L1 (in-memory LRU) → L2 (SharedPreferences) → L3 (SQLite)
///
/// Provides a unified `get`/`put`/`invalidate`/`clear` API backed by three
/// progressively slower but more durable storage tiers:
///
///   L1  In-memory LRU (max 100 entries, sub-millisecond)
///   L2  SharedPreferences JSON (survives hot-restart, ~1ms)
///   L3  SQLite via AppDB (survives cold start, ~5ms)
///
/// TTL eviction: every [get] checks the stored expiry. Expired entries are
/// treated as cache misses and removed from all tiers.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/isolates/isolate_helpers.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────────────────────────────────────
// _CacheEntry  (internal envelope)
// ─────────────────────────────────────────────────────────────────────────────

class _CacheEntry<V> {
  final V value;
  final DateTime? expiresAt; // null = never expires

  const _CacheEntry(this.value, this.expiresAt);

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  Map<String, dynamic> toJson(Object? Function(V) toJsonFn) => {
        'value': toJsonFn(value),
        'expiresAt': expiresAt?.toIso8601String(),
      };

  static _CacheEntry<V> fromJson<V>(
    Map<String, dynamic> json,
    V Function(Object?) fromJsonFn,
  ) {
    final expRaw = json['expiresAt'] as String?;
    return _CacheEntry<V>(
      fromJsonFn(json['value']),
      expRaw != null ? DateTime.parse(expRaw) : null,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MultiLevelCache<K, V>
// ─────────────────────────────────────────────────────────────────────────────

/// Three-tier cache for arbitrary key-value pairs.
///
/// ### Type parameters
///   [K] must have sensible `==` / `hashCode`. Prefer `String` keys.
///   [V] must be JSON-serialisable via the [toJson] / [fromJson] callbacks.
///
/// ### Constructor
/// ```dart
/// final cache = MultiLevelCache<String, Map<String,dynamic>>(
///   namespace: 'anime_recs',
///   toJson: (v) => v,
///   fromJson: (raw) => raw as Map<String,dynamic>,
/// );
/// ```
class MultiLevelCache<K, V> {
  // ── Config ────────────────────────────────────────────────────────────────
  static const int _l1MaxEntries = 100;
  static const String _tag = 'MultiLevelCache';

  // ── State ─────────────────────────────────────────────────────────────────
  final String namespace;
  final Object? Function(V value) toJson;
  final V Function(Object? raw) fromJson;

  // L1: LinkedHashMap in insertion order; we evict from the front (oldest).
  final LinkedHashMap<K, _CacheEntry<V>> _l1 =
      LinkedHashMap<K, _CacheEntry<V>>();

  MultiLevelCache({
    required this.namespace,
    required this.toJson,
    required this.fromJson,
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  /// Retrieves a value, checking L1 → L2 → L3 in order.
  ///
  /// Returns `null` on miss or if the stored entry has expired.
  Future<V?> get(K key) async {
    // ── L1 ──
    final l1 = _l1[key];
    if (l1 != null) {
      if (l1.isExpired) {
        await invalidate(key);
        AppLogger.debug(_tag, 'L1 EXPIRED [$namespace/$key]');
        return null;
      }
      // Promote to MRU (re-insert at tail).
      _l1.remove(key);
      _l1[key] = l1;
      AppLogger.debug(_tag, 'L1 HIT [$namespace/$key]');
      return l1.value;
    }

    // ── L2 ──
    final l2 = _readL2(key);
    if (l2 != null) {
      if (l2.isExpired) {
        await invalidate(key);
        AppLogger.debug(_tag, 'L2 EXPIRED [$namespace/$key]');
        return null;
      }
      _promoteToL1(key, l2);
      AppLogger.debug(_tag, 'L2 HIT [$namespace/$key]');
      return l2.value;
    }

    // ── L3 ──
    final l3 = await _readL3(key);
    if (l3 != null) {
      if (l3.isExpired) {
        await invalidate(key);
        AppLogger.debug(_tag, 'L3 EXPIRED [$namespace/$key]');
        return null;
      }
      _promoteToL1(key, l3);
      await _writeL2(key, l3);
      AppLogger.debug(_tag, 'L3 HIT [$namespace/$key]');
      return l3.value;
    }

    AppLogger.debug(_tag, 'MISS [$namespace/$key]');
    return null;
  }

  /// Stores [value] in all three tiers simultaneously.
  ///
  /// [ttl] is optional; when omitted the entry never expires.
  Future<void> put(K key, V value, {Duration? ttl}) async {
    final expiresAt = ttl != null ? DateTime.now().add(ttl) : null;
    final entry = _CacheEntry<V>(value, expiresAt);

    _promoteToL1(key, entry);
    await Future.wait([_writeL2(key, entry), _writeL3(key, entry)]);
    AppLogger.debug(_tag, 'PUT [$namespace/$key] ttl=$ttl');
  }

  /// Removes [key] from all tiers.
  Future<void> invalidate(K key) async {
    _l1.remove(key);
    await PrefsCache.instance.remove(_l2Key(key));
    await AppDB.instance.delete(_l3Key(key));
    AppLogger.debug(_tag, 'INVALIDATED [$namespace/$key]');
  }

  /// Clears every entry in every tier for this [namespace].
  Future<void> clear() async {
    // L1
    _l1.clear();
    // L2 — SharedPreferences has no namespace scan; track keys via an index.
    final indexKey = '${namespace}__index';
    final rawIndex = PrefsCache.getString(indexKey);
    if (rawIndex != null) {
      try {
        final keys = (jsonDecode(rawIndex) as List).cast<String>();
        for (final k in keys) {
          await PrefsCache.instance.remove(k);
        }
        await PrefsCache.instance.remove(indexKey);
      } catch (e, stackTrace) {
        debugPrint('Ignoring error in multi_level_cache.dart: $e $stackTrace');
      }
    }
    // L3 — delete by prefix pattern
    await AppDB.instance.delete('${namespace}__all');
    AppLogger.info(_tag, 'CLEARED namespace=$namespace');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Private helpers
  // ─────────────────────────────────────────────────────────────────────────

  String _l2Key(K key) => '${namespace}__$key';
  String _l3Key(K key) => '${namespace}__$key';

  void _promoteToL1(K key, _CacheEntry<V> entry) {
    _l1.remove(key); // remove first so re-insert goes to tail (MRU)
    _l1[key] = entry;
    // Evict LRU when over capacity.
    while (_l1.length > _l1MaxEntries) {
      _l1.remove(_l1.keys.first);
    }
  }

  _CacheEntry<V>? _readL2(K key) {
    final raw = PrefsCache.getString(_l2Key(key));
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return _CacheEntry.fromJson<V>(decoded, fromJson);
    } catch (e) {
      AppLogger.warn(_tag, 'L2 decode error for [$namespace/$key]: $e');
      return null;
    }
  }

  Future<void> _writeL2(K key, _CacheEntry<V> entry) async {
    try {
      final encoded = jsonEncode(entry.toJson(toJson));
      await PrefsCache.setString(_l2Key(key), encoded);
      // Maintain key index so clear() can find all keys.
      final indexKey = '${namespace}__index';
      final rawIndex = PrefsCache.getString(indexKey);
      final List<String> index = rawIndex != null
          ? (jsonDecode(rawIndex) as List).cast<String>()
          : [];
      final prefKey = _l2Key(key);
      if (!index.contains(prefKey)) {
        index.add(prefKey);
        await PrefsCache.setString(indexKey, jsonEncode(index));
      }
    } catch (e) {
      AppLogger.warn(_tag, 'L2 write error [$namespace/$key]: $e');
    }
  }

  Future<_CacheEntry<V>?> _readL3(K key) async {
    try {
      final raw = await AppDB.instance.get(_l3Key(key));
      if (raw == null) return null;
      // PERF-005: large L3 payloads (cached API responses) decode in an isolate.
      final decoded = shouldOffloadToIsolate(raw)
          ? await compute(decodeJsonObject, raw)
          : decodeJsonObject(raw);
      return _CacheEntry.fromJson<V>(decoded, fromJson);
    } catch (e) {
      AppLogger.warn(_tag, 'L3 decode error for [$namespace/$key]: $e');
      return null;
    }
  }

  Future<void> _writeL3(K key, _CacheEntry<V> entry) async {
    try {
      // PERF-005: L3 writes are infrequent — encode in an isolate.
      final encoded = await compute(encodeJsonValue, entry.toJson(toJson));
      await AppDB.instance.set(_l3Key(key), encoded);
    } catch (e) {
      AppLogger.warn(_tag, 'L3 write error [$namespace/$key]: $e');
    }
  }
}

/// C43 — Content Cache
///
/// Single-purpose in-memory cache for the app's most frequently accessed,
/// rarely changing data.  Each [ContentCacheKey] has its own default TTL that
/// balances freshness against network overhead.
///
/// ### Design
/// • Pure in-memory (process lifetime) — no disk persistence.
/// • Type-safe via generics: `get<List<AnimeModel>>(ContentCacheKey.animeRecommendations)`.
/// • TTL per entry — a stale entry is treated as a miss.
/// • Thread-safe reads via synchronous map operations (Dart single-threaded).
///
/// ### Usage
/// ```dart
/// final cache = ContentCache.instance;
///
/// // Write
/// cache.put(ContentCacheKey.weather, weatherData);
///
/// // Read
/// final data = cache.get<WeatherData>(ContentCacheKey.weather);
/// if (data == null) {
///   // fetch from network ...
/// }
/// ```
library;

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// ContentCacheKey
// ─────────────────────────────────────────────────────────────────────────────

/// Typed keys for [ContentCache].
enum ContentCacheKey {
  /// Personalized anime recommendations (refreshed daily).
  animeRecommendations,

  /// Last-7-days mood history (refreshed hourly).
  moodHistory,

  /// Current weather data (refreshed every 30 minutes).
  weather,

  /// Active persona profile (refreshed on persona switch).
  personaProfile,

  /// Pre-generated offline fallback responses.
  offlineResponses,
}

// ─────────────────────────────────────────────────────────────────────────────
// Default TTLs per key
// ─────────────────────────────────────────────────────────────────────────────

const Map<ContentCacheKey, Duration> _defaultTtl = {
  ContentCacheKey.animeRecommendations: Duration(hours: 24),
  ContentCacheKey.moodHistory: Duration(hours: 1),
  ContentCacheKey.weather: Duration(minutes: 30),
  ContentCacheKey.personaProfile: Duration(hours: 12),
  ContentCacheKey.offlineResponses: Duration(hours: 6),
};

// ─────────────────────────────────────────────────────────────────────────────
// _Entry  (internal)
// ─────────────────────────────────────────────────────────────────────────────

class _Entry {
  final Object value;
  final DateTime expiresAt;

  const _Entry(this.value, this.expiresAt);

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

// ─────────────────────────────────────────────────────────────────────────────
// ContentCache
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton in-memory cache for frequently accessed content.
class ContentCache {
  ContentCache._();
  static final ContentCache instance = ContentCache._();

  static const String _tag = 'ContentCache';

  final Map<ContentCacheKey, _Entry> _store = {};

  // ── Public API ─────────────────────────────────────────────────────────

  /// Returns the cached value for [key], or `null` if absent or expired.
  T? get<T>(ContentCacheKey key) {
    final entry = _store[key];
    if (entry == null) {
      AppLogger.debug(_tag, 'MISS ${key.name}');
      return null;
    }
    if (entry.isExpired) {
      _store.remove(key);
      AppLogger.debug(_tag, 'EXPIRED ${key.name}');
      return null;
    }
    AppLogger.debug(_tag, 'HIT ${key.name}');
    return entry.value as T;
  }

  /// Stores [value] under [key] with an optional custom [ttl].
  ///
  /// Defaults to the key's built-in TTL from [_defaultTtl].
  void put<T extends Object>(
    ContentCacheKey key,
    T value, {
    Duration? ttl,
  }) {
    final effectiveTtl = ttl ??
        _defaultTtl[key] ??
        const Duration(hours: 1);
    final expiresAt = DateTime.now().add(effectiveTtl);
    _store[key] = _Entry(value, expiresAt);
    AppLogger.debug(_tag, 'PUT ${key.name} ttl=${effectiveTtl.inMinutes}min');
  }

  /// Explicitly removes [key] from the cache.
  void invalidate(ContentCacheKey key) {
    _store.remove(key);
    AppLogger.debug(_tag, 'INVALIDATED ${key.name}');
  }

  /// Removes all expired entries from the cache.
  ///
  /// Call periodically (e.g. from [StartupSequencer.addBackground]).
  void evictExpired() {
    final expired =
        _store.entries.where((e) => e.value.isExpired).map((e) => e.key).toList();
    for (final key in expired) {
      _store.remove(key);
    }
    if (expired.isNotEmpty) {
      AppLogger.debug(_tag, 'Evicted ${expired.length} expired entries');
    }
  }

  /// Clears all entries (use on sign-out or memory pressure).
  void clear() {
    _store.clear();
    AppLogger.info(_tag, 'Cache cleared');
  }

  /// Returns `true` if [key] is cached and not expired.
  bool has(ContentCacheKey key) {
    final entry = _store[key];
    if (entry == null) return false;
    if (entry.isExpired) {
      _store.remove(key);
      return false;
    }
    return true;
  }

  /// Number of live (non-expired) entries.
  int get liveCount =>
      _store.values.where((e) => !e.isExpired).length;
}

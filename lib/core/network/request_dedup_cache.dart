/// C38 — Request Deduplication Cache
///
/// Prevents redundant HTTP requests by:
///   1. Deduplicating in-flight requests — a second call for the same URL
///      receives the same [Future] as the first.
///   2. Caching successful responses for 30 seconds so repeat reads within
///      that window never hit the network.
///
/// ### Usage
/// ```dart
/// final cache = RequestDedupCache.instance;
///
/// final data = await cache.fetch(
///   'https://api.example.com/recs',
///   () => http.get(Uri.parse('https://api.example.com/recs'))
///           .then((r) => r.body),
/// );
/// ```
library;

import 'dart:async';

import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// _CachedResponse  (internal envelope)
// ─────────────────────────────────────────────────────────────────────────────

class _CachedResponse<T> {
  final T data;
  final DateTime cachedAt;

  const _CachedResponse(this.data, this.cachedAt);

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}

// ─────────────────────────────────────────────────────────────────────────────
// RequestDedupCache
// ─────────────────────────────────────────────────────────────────────────────

/// Singleton request deduplicator + short-lived response cache.
class RequestDedupCache {
  // ── Singleton ──────────────────────────────────────────────────────────
  RequestDedupCache._();
  static final RequestDedupCache instance = RequestDedupCache._();

  static const String _tag = 'RequestDedupCache';

  /// How long a cached response is considered fresh.
  static const Duration defaultTtl = Duration(seconds: 30);

  // ── State ──────────────────────────────────────────────────────────────

  /// In-flight requests keyed by URL. Multiple callers share the same Future.
  final Map<String, Future<dynamic>> _inflight = {};

  /// Completed response cache with TTL.
  final Map<String, _CachedResponse<dynamic>> _cache = {};

  // ── Public API ─────────────────────────────────────────────────────────

  /// Fetches [url] using [loader], deduplicating concurrent calls and caching
  /// the result for [ttl].
  ///
  /// [loader] is called at most once per URL within the TTL window. All callers
  /// awaiting the same URL receive the same resolved value.
  Future<T> fetch<T>(
    String url,
    Future<T> Function() loader, {
    Duration ttl = defaultTtl,
  }) async {
    // ── Cache hit ──
    final cached = _cache[url];
    if (cached != null && !cached.isExpired(ttl)) {
      AppLogger.debug(_tag, 'CACHE HIT $url');
      return cached.data as T;
    }

    // ── In-flight dedup ──
    final inflight = _inflight[url];
    if (inflight != null) {
      AppLogger.debug(_tag, 'IN-FLIGHT DEDUP $url');
      return await (inflight as Future<T>);
    }

    // ── New request ──
    AppLogger.debug(_tag, 'FETCH $url');
    final completer = Completer<T>();
    _inflight[url] = completer.future;

    try {
      final result = await loader();
      _cache[url] = _CachedResponse<T>(result, DateTime.now());
      completer.complete(result);
      return result;
    } catch (e, st) {
      AppLogger.warn(_tag, 'FETCH ERROR $url: $e');
      completer.completeError(e, st);
      rethrow;
    } finally {
      // In-flight map stores Future<dynamic>; remove returns that Future.
      // Ignore the returned Future to satisfy unawaited_futures.
      _inflight.remove(url)?.ignore();
    }
  }

  /// Removes the cached response for [url] (next [fetch] will reload).
  void invalidate(String url) {
    _cache.remove(url);
    AppLogger.debug(_tag, 'INVALIDATED $url');
  }

  /// Clears all cached responses and in-flight futures.
  ///
  /// In-flight futures are abandoned (their completers are orphaned).
  void clear() {
    _cache.clear();
    _inflight.clear();
    AppLogger.info(_tag, 'CLEARED all entries');
  }

  /// Number of entries currently in the response cache.
  int get cacheSize => _cache.length;

  /// Number of requests currently in-flight.
  int get inFlightCount => _inflight.length;

  /// Purges all expired entries from the response cache.
  ///
  /// Call this periodically (e.g. from [StartupSequencer.phase3Background])
  /// to prevent unbounded memory growth.
  void evictExpired({Duration ttl = defaultTtl}) {
    final expired = _cache.entries
        .where((e) => e.value.isExpired(ttl))
        .map((e) => e.key)
        .toList(growable: false);
    for (final key in expired) {
      _cache.remove(key);
    }
    if (expired.isNotEmpty) {
      AppLogger.debug(_tag, 'Evicted ${expired.length} expired entries');
    }
  }
}

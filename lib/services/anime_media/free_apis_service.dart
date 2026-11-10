import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' show compute, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AB82: top-level OpenLibrary payload parser so large `searchBooks`
/// responses can be decoded in a `compute()` isolate instead of janking the
/// UI thread. Must stay top-level — isolates can't tear off closures.
List<Map<String, dynamic>> _parseOpenLibraryJson(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map) return <Map<String, dynamic>>[];
    final data = Map<String, dynamic>.from(decoded);
    final docs = data['docs'];
    if (docs is! List) return <Map<String, dynamic>>[];
    return docs
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => Map<String, dynamic>.from(m))
        .map((b) {
      final coverId = b['cover_i'];
      final key = b['key'] as String? ?? ''; // e.g. /works/OL82563W
      final iaList = b['ia'];
      final ia = iaList is List && iaList.isNotEmpty
          ? iaList.first?.toString()
          : null;
      final ebook = b['ebook_access']?.toString() ?? 'no_ebook';
      String? readUrl;
      String readLabel = 'No preview';
      if (ia != null && ia.isNotEmpty) {
        // Internet Archive BookReader embed — free streaming.
        readUrl = 'https://archive.org/stream/$ia?ui=embed';
        readLabel = 'Read Free (Archive)';
      } else if (key.isNotEmpty) {
        readUrl = 'https://openlibrary.org$key';
        readLabel = 'OpenLibrary';
      }
      final authors = b['author_name'];
      return <String, dynamic>{
        'title': b['title'] ?? 'Unknown',
        // AB96: null-aware author access — missing/empty lists give Unknown.
        'author': (authors is List && authors.isNotEmpty)
            ? '${authors.first}'
            : 'Unknown',
        'year': b['first_publish_year']?.toString() ?? '?',
        'cover': coverId != null
            ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
            : null,
        'subjects': (b['subject'] as List?)?.take(3).toList() ?? [],
        'key': key,
        'ia': ia,
        'ebook': ebook,
        'readUrl': readUrl,
        'readLabel': readLabel,
      };
    }).toList();
  } catch (e) {
    return <Map<String, dynamic>>[];
  }
}

/// AB79: TTL cache entry for API responses.
class _TtlEntry {
  final Object? value;
  final DateTime expiresAt;
  const _TtlEntry(this.value, this.expiresAt);
  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

/// Free APIs Service — provides real data from multiple free APIs
/// All APIs used are completely free with no API key required.
///
/// Reliability upgrades (AB79–AB100): TTL caching, exponential backoff on
/// 5xx, isolate JSON parsing, adaptive timeouts, disk fallback of last
/// success, AppLogger telemetry, HTTPS image validation, shared keep-alive
/// client, Jikan 3 req/s limiter, query length caps, session pre-shuffles,
/// dynamic meal parsing, Gutenberg mime filtering, waifu report/block,
/// search cancellation tokens, lazy iterables, null-aware authors,
/// status-code logging, persona fallback quotes, and ETag/304 support.
class FreeApisService {
  static final FreeApisService instance = FreeApisService._();

  /// AB87: shared keep-alive client (defaults to the pinned singleton).
  /// Injectable for tests — one client means connection reuse instead of a
  /// fresh TCP+TLS handshake per API call.
  FreeApisService._({http.Client? client})
    : _client = client ?? secureHttpClient;

  @visibleForTesting
  factory FreeApisService.forTest(http.Client client) =>
      FreeApisService._(client: client);

  final http.Client _client;
  final Random _rand = Random();

  // ── AB79: TTL response cache ─────────────────────────────────────────
  // 1 h for top anime, 24 h for facts/quotes, 15 min for search results.
  final Map<String, _TtlEntry> _ttlCache = <String, _TtlEntry>{};
  static const Duration _kTopAnimeTtl = Duration(hours: 1);
  static const Duration _kFactsTtl = Duration(hours: 24);
  static const Duration _kQuoteTtl = Duration(hours: 1);
  static const Duration _kSearchTtl = Duration(minutes: 15);
  static const int _kMaxTtlEntries = 200;

  T? _ttlGet<T>(String key) {
    final entry = _ttlCache[key];
    if (entry == null) return null;
    if (entry.isExpired) {
      _ttlCache.remove(key);
      return null;
    }
    final value = entry.value;
    return value is T ? value : null;
  }

  void _ttlSet(String key, Object? value, Duration ttl) {
    _ttlCache[key] = _TtlEntry(value, DateTime.now().add(ttl));
    if (_ttlCache.length > _kMaxTtlEntries) {
      // Evict an arbitrary oldest-ish entry (maps iterate in insertion
      // order, so the first key is the oldest).
      _ttlCache.remove(_ttlCache.keys.first);
    }
  }

  // ── AB83: adaptive timeouts ──────────────────────────────────────────
  // Rolling window of recent successful latencies; slow history widens the
  // next timeout, fast history tightens it (clamped to [3 s, 2× base]).
  final List<int> _recentLatencyMs = <int>[];
  static const int _kLatencyWindow = 20;

  void _recordLatency(int ms) {
    _recentLatencyMs.add(ms);
    if (_recentLatencyMs.length > _kLatencyWindow) {
      _recentLatencyMs.removeAt(0);
    }
  }

  Duration _adaptiveTimeout(Duration base) {
    if (_recentLatencyMs.isEmpty) return base;
    final avg =
        _recentLatencyMs.reduce((a, b) => a + b) / _recentLatencyMs.length;
    final adjusted = (avg * 2.5).round().clamp(3000, base.inMilliseconds * 2);
    return Duration(milliseconds: adjusted);
  }

  // ── AB100: ETag / 304 handling ────────────────────────────────────────
  final Map<String, String> _etags = <String, String>{};
  final Map<String, String> _etagBodies = <String, String>{};

  // ── AB88: Jikan 3 req/s rate limiter ──────────────────────────────────
  // Serializes Jikan calls through a queue with a 334 ms minimum gap.
  Future<void> _jikanQueue = Future<void>.value();
  DateTime? _lastJikanAt;
  static const Duration _kJikanGap = Duration(milliseconds: 334);

  Future<T> _jikan<T>(Future<T> Function() work) {
    final completer = Completer<T>();
    _jikanQueue = _jikanQueue.then((_) async {
      final last = _lastJikanAt;
      if (last != null) {
        final waitMs =
            _kJikanGap.inMilliseconds -
            DateTime.now().difference(last).inMilliseconds;
        if (waitMs > 0) {
          await Future<void>.delayed(Duration(milliseconds: waitMs));
        }
      }
      _lastJikanAt = DateTime.now();
      try {
        completer.complete(await work());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  // ── AB94: search cancellation token ───────────────────────────────────
  // Fast typing fires overlapping searchAnime requests; each new call bumps
  // the token and stale runs bail out instead of racing the UI.
  int _searchAnimeToken = 0;

  /// AB94: invalidate any in-flight [searchAnime] so its late result is
  /// dropped instead of overwriting newer results.
  void cancelSearchAnime() => _searchAnimeToken++;

  bool _isStaleSearch(int token) => token != _searchAnimeToken;

  // ── AB84: disk fallback (last success) ────────────────────────────────
  Future<void> _saveLastSuccess(String key, String body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('freeapi_last_$key', body);
      // Best-effort cap: keep the stored payloads small.
      if (body.length > 200000) {
        await prefs.remove('freeapi_last_$key');
      }
    } catch (e) {
      AppLogger.debug('FreeAPIs', 'disk fallback save failed for $key: $e');
    }
  }

  Future<String?> _loadLastSuccess(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('freeapi_last_$key');
    } catch (e) {
      AppLogger.debug('FreeAPIs', 'disk fallback load failed for $key: $e');
      return null;
    }
  }

  // ── Shared fetch helpers ─────────────────────────────────────────────

  /// AB80: GET with exponential backoff + jitter on 5xx/timeouts, AB83
  /// adaptive timeouts, AB100 ETag/304 support. Returns the final response
  /// (including non-200) so callers can log exact status codes (AB97).
  Future<http.Response> _getWithBackoff(
    Uri uri, {
    int maxAttempts = 3,
    Duration timeout = const Duration(seconds: 8),
    Map<String, String>? headers,
    String? etagKey,
  }) async {
    Object? lastError;
    for (int attempt = 0; attempt < maxAttempts; attempt++) {
      if (attempt > 0) {
        final backoffMs = (2000 * (1 << (attempt - 1))).clamp(0, 8000).toInt();
        await Future<void>.delayed(
          Duration(milliseconds: backoffMs + _rand.nextInt(250)),
        );
      }
      try {
        final reqHeaders = <String, String>{...?headers};
        final cachedEtag = etagKey != null ? _etags[etagKey] : null;
        if (cachedEtag != null) {
          reqHeaders['If-None-Match'] = cachedEtag;
        }
        final attemptSw = Stopwatch()..start();
        final res = await _client
            .get(uri, headers: reqHeaders)
            .timeout(_adaptiveTimeout(timeout));
        attemptSw.stop();
        _recordLatency(attemptSw.elapsedMilliseconds);
        // AB100: 304 → serve the cached body as a synthetic 200.
        if (res.statusCode == 304 &&
            etagKey != null &&
            _etagBodies.containsKey(etagKey)) {
          AppLogger.debug(
            'FreeAPIs',
            'ETag 304 for $uri — serving cached body',
          );
          return http.Response(
            _etagBodies[etagKey] ?? '',
            200,
            headers: res.headers,
          );
        }
        final etag = res.headers['etag'];
        if (res.statusCode == 200 && etagKey != null && etag != null) {
          _etags[etagKey] = etag;
          _etagBodies[etagKey] = res.body;
        }
        if (res.statusCode >= 500 &&
            res.statusCode < 600 &&
            attempt < maxAttempts - 1) {
          AppLogger.warn(
            'FreeAPIs',
            'GET $uri → ${res.statusCode}, backing off (attempt ${attempt + 1}/$maxAttempts)',
          );
          continue;
        }
        return res;
      } on TimeoutException catch (e) {
        lastError = e;
        AppLogger.warn(
          'FreeAPIs',
          'GET $uri timeout (attempt ${attempt + 1}/$maxAttempts)',
        );
      } catch (e) {
        lastError = e;
        AppLogger.warn('FreeAPIs', 'GET $uri failed: $e');
      }
    }
    throw lastError ?? Exception('GET $uri failed after $maxAttempts attempts');
  }

  /// AB81: decode JSON defensively — Cloudflare HTML intercept pages inside
  /// a 200 OK body must not crash the caller. Returns null on any failure
  /// (and flags probable HTML intercepts).
  dynamic _safeJsonDecode(String body, String method) {
    final trimmed = body.trimLeft();
    if (trimmed.startsWith('<')) {
      AppLogger.warn(
        'FreeAPIs',
        '[$method] 200 OK with HTML body — probable intercept/captive page, ignoring',
      );
      return null;
    }
    try {
      return jsonDecode(body);
    } catch (e, st) {
      AppLogger.error('FreeAPIs', '[$method] jsonDecode failed', e, st);
      return null;
    }
  }

  /// Offloads JSON parsing of large responses (>10KB) to a background isolate (PERF-004, PERF-012).
  Future<dynamic> _safeJsonDecodeAsync(String body, String method) async {
    final trimmed = body.trimLeft();
    if (trimmed.startsWith('<')) {
      AppLogger.warn(
        'FreeAPIs',
        '[$method] 200 OK with HTML body — probable intercept/captive page, ignoring',
      );
      return null;
    }
    if (body.length > 10 * 1024) {
      try {
        return await compute(jsonDecode, body);
      } catch (e, st) {
        AppLogger.error('FreeAPIs', '[$method] isolate jsonDecode failed', e, st);
        return null;
      }
    }
    return _safeJsonDecode(body, method);
  }

  /// AB85: route API failures to AppLogger telemetry (not debug-only prints).
  void _apiError(String method, Object e, [StackTrace? st]) {
    AppLogger.error('FreeAPIs', '[$method] failed', e, st);
  }

  /// AB97: log exact HTTP status codes on non-200 responses so rate limits
  /// (429) and outages (5xx) are distinguishable in production logs.
  void _logStatus(String method, http.Response res) {
    if (res.statusCode != 200) {
      AppLogger.warn(
        'FreeAPIs',
        '[$method] HTTP ${res.statusCode} for ${res.request?.url}',
      );
    }
  }

  /// AB89: enforce query length limits — Uri.encodeComponent doesn't protect
  /// against 414 URI Too Long from over-long user input.
  static const int _kMaxQueryLength = 100;

  String _sanitizeQuery(String query) {
    final trimmed = query.trim();
    if (trimmed.length > _kMaxQueryLength) {
      AppLogger.warn(
        'FreeAPIs',
        'query truncated from ${trimmed.length} to $_kMaxQueryLength chars',
      );
      return trimmed.substring(0, _kMaxQueryLength);
    }
    return trimmed;
  }

  /// AB86: upgrade image URLs to HTTPS and filter known-broken links before
  /// they reach the UI. Returns [fallback] when the URL is unusable.
  static final Set<String> _brokenImages = <String>{};

  /// AB86: report a broken image URL so it is filtered app-wide afterwards.
  void reportBrokenImage(String url) {
    _brokenImages.add(url);
    AppLogger.warn('FreeAPIs', 'broken image reported: $url');
  }

  String _validHttpsImage(String? url, {String fallback = ''}) {
    if (url == null || url.isEmpty) return fallback;
    final upgraded = url.replaceAll('http://', 'https://');
    if (!upgraded.startsWith('https://')) return fallback;
    if (_brokenImages.contains(upgraded) || _brokenImages.contains(url)) {
      return fallback;
    }
    return upgraded;
  }

  /// AB96: safe 4-digit year extraction (the old substring(0, 4) threw
  /// RangeError on short/partial dates from Google Books).
  String _safeYear(dynamic publishedDate) {
    final s = publishedDate?.toString() ?? '';
    if (s.length >= 4) return s.substring(0, 4);
    return s.isEmpty ? '?' : s;
  }

  // ── ZenQuotes API (free, no key) ─────────────────────────────────────────
  /// Returns a random quote {quote, author}
  Future<Map<String, String>> getRandomQuote({String? persona}) async {
    const method = 'getRandomQuote';
    const ttlKey = 'quote';
    final ttlHit = _ttlGet<Map<String, String>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final res = await _getWithBackoff(
        Uri.parse('https://zenquotes.io/api/random'),
        timeout: const Duration(seconds: 6),
        etagKey: 'zenquotes_random',
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        final data = _safeJsonDecode(res.body, method);
        if (data is List && data.isNotEmpty) {
          final first = data[0];
          if (first is Map<String, dynamic>) {
            final result = {
              'quote': '${first['q'] ?? ''}',
              'author': '${first['a'] ?? 'Unknown'}',
            };
            _ttlSet(ttlKey, result, _kQuoteTtl);
            unawaited(_saveLastSuccess('quote', res.body));
            return result;
          }
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    // AB84: prefer the last good disk payload over hardcoded quotes.
    final disk = await _loadLastSuccess('quote');
    if (disk != null) {
      final data = _safeJsonDecode(disk, '$method/disk');
      if (data is List && data.isNotEmpty && data[0] is Map) {
        final first = data[0] as Map;
        return {
          'quote': '${first['q'] ?? ''}',
          'author': '${first['a'] ?? 'Unknown'}',
        };
      }
    }
    // AB99: persona-aware fallback instead of always Zero Two.
    return _fallbackQuote(persona: persona);
  }

  /// AB99: dynamic fallback quotes keyed by active persona.
  static const Map<String, List<Map<String, String>>>
  _personaQuotes = <String, List<Map<String, String>>>{
    'zero two': [
      {
        'quote': 'If I\'m a monster, then so is love itself.',
        'author': 'Zero Two',
      },
      {'quote': 'My Darling is the only one I need.', 'author': 'Zero Two'},
      {
        'quote':
            'I don\'t know what a future looks like — but I want to see it with you.',
        'author': 'Zero Two',
      },
      {'quote': 'Jian. The bird that only has one wing.', 'author': 'Zero Two'},
      {
        'quote': 'We\'re not human, but I don\'t care. I\'m happy now.',
        'author': 'Zero Two',
      },
    ],
    'senpai': [
      {'quote': 'You worked hard today. Rest well, okay?', 'author': 'Senpai'},
      {'quote': 'I\'m proud of how far you\'ve come.', 'author': 'Senpai'},
    ],
    'default': [
      {
        'quote': 'Small steps every day lead somewhere beautiful.',
        'author': 'O2',
      },
      {
        'quote': 'You don\'t have to be perfect. You just have to be you.',
        'author': 'O2',
      },
      {'quote': 'Keep going. The best is still ahead of you.', 'author': 'O2'},
    ],
  };

  Map<String, String> _fallbackQuote({String? persona}) {
    final key = (persona ?? 'zero two').trim().toLowerCase();
    final pool = _personaQuotes[key] ?? _personaQuotes['default'] ?? const [];
    if (pool.isEmpty) {
      return {'quote': 'Keep going. The best is still ahead of you.', 'author': 'O2'};
    }
    return pool[_rand.nextInt(pool.length)];
  }

  // ── JikanAPI — Anime data (free, no key) ─────────────────────────────────
  /// AB95: lazy generator — yields one summary map per entry with no
  /// intermediary `.map().toList()` allocations; callers materialize once.
  Iterable<Map<String, dynamic>> _animeSummaries(Iterable<dynamic> list) sync* {
    for (final a in list) {
      if (a is! Map<String, dynamic>) continue;
      yield <String, dynamic>{
        'title': a['title'] ?? 'Unknown',
        'score': (a['score'] ?? 0.0).toDouble(),
        'synopsis': a['synopsis'] ?? '',
        // AB86: HTTPS-validated artwork.
        'image': _validHttpsImage(
          a['images']?['jpg']?['image_url']?.toString(),
        ),
        'episodes': a['episodes'] ?? '?',
        'status': a['status'] ?? '',
        'genres':
            (a['genres'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map((g) => '${g['name']}')
                .toList() ??
            [],
      };
    }
  }

  /// Returns list of top anime {title, score, synopsis, image}
  Future<List<Map<String, dynamic>>> getTopAnime({int limit = 10}) async {
    const method = 'getTopAnime';
    final ttlKey = 'top_anime_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    // AB79: 1 h TTL for top anime.
    if (ttlHit != null) return ttlHit;
    // AB88: Jikan allows 3 req/s — serialize through the limiter.
    return _jikan(() async {
      try {
        final res = await _getWithBackoff(
          Uri.parse('https://api.jikan.moe/v4/top/anime?limit=$limit'),
          timeout: const Duration(seconds: 8),
          etagKey: 'jikan_top_$limit',
        );
        _logStatus(method, res);
        if (res.statusCode == 200) {
          final data = await _safeJsonDecodeAsync(res.body, method);
          final list = data is Map<String, dynamic>
              ? data['data'] as List? ?? []
              : [];
          if (list.isNotEmpty) {
            final result = _animeSummaries(list).toList();
            _ttlSet(ttlKey, result, _kTopAnimeTtl);
            unawaited(_saveLastSuccess('top_anime', res.body));
            return result;
          }
        }
      } catch (e, st) {
        _apiError(method, e, st);
      }
      final disk = await _loadLastSuccess('top_anime');
      if (disk != null) {
        final data = await _safeJsonDecodeAsync(disk, '$method/disk');
        final list = data is Map<String, dynamic>
            ? data['data'] as List? ?? []
            : [];
        if (list.isNotEmpty) return _animeSummaries(list).toList();
      }
      return _fallbackAnime();
    });
  }

  /// Fetches safe anime filtered by MyAnimeList genre ids and ranked by score.
  ///
  /// Jikan's `/anime` search endpoint supports the `genres` query parameter;
  /// this avoids treating a genre label like a title search and gives the
  /// recommender deterministic, user-selected genre filters.
  Future<List<Map<String, dynamic>>> getAnimeByGenres(
    Iterable<int> genreIds, {
    int limit = 12,
  }) async {
    final ids =
        genreIds
            .where((id) => _animeGenreNames.containsKey(id))
            .toSet()
            .toList()
          ..sort();
    if (ids.isEmpty) return getTopAnime(limit: limit);
    final safeLimit = limit.clamp(1, 25);
    final idsQuery = ids.join(',');
    final ttlKey = 'anime_genres_${idsQuery}_$safeLimit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;

    return _jikan(() async {
      const method = 'getAnimeByGenres';
      try {
        final uri = Uri.https('api.jikan.moe', '/v4/anime', <String, String>{
          'genres': idsQuery,
          'order_by': 'score',
          'sort': 'desc',
          'limit': '$safeLimit',
          'sfw': 'true',
        });
        final response = await _getWithBackoff(
          uri,
          timeout: const Duration(seconds: 8),
          etagKey: ttlKey,
        );
        _logStatus(method, response);
        if (response.statusCode == 200) {
          final data = await _safeJsonDecodeAsync(response.body, method);
          final list = data is Map<String, dynamic>
              ? data['data'] as List? ?? const <dynamic>[]
              : const <dynamic>[];
          if (list.isNotEmpty) {
            final result = _animeSummaries(list).toList(growable: false);
            _ttlSet(ttlKey, result, _kSearchTtl);
            unawaited(_saveLastSuccess(ttlKey, response.body));
            return result;
          }
        }
      } catch (error, stackTrace) {
        _apiError(method, error, stackTrace);
      }

      final disk = await _loadLastSuccess(ttlKey);
      if (disk != null) {
        final data = await _safeJsonDecodeAsync(disk, '$method/disk');
        final list = data is Map<String, dynamic>
            ? data['data'] as List? ?? const <dynamic>[]
            : const <dynamic>[];
        if (list.isNotEmpty) return _animeSummaries(list).toList();
      }

      // Offline / API-failure fallback still respects the requested genres.
      final labels = ids
          .map((id) => _animeGenreNames[id])
          .whereType<String>()
          .toSet();
      final filtered = _fallbackAnime()
          .where((anime) {
            final genres = (anime['genres'] as List? ?? const <String>[])
                .whereType<String>()
                .map((genre) => genre.toLowerCase())
                .toSet();
            return labels.any((label) => genres.contains(label.toLowerCase()));
          })
          .take(safeLimit)
          .toList(growable: false);
      return filtered;
    });
  }

  static const Map<int, String> _animeGenreNames = <int, String>{
    1: 'Action',
    2: 'Adventure',
    4: 'Comedy',
    7: 'Mystery',
    8: 'Drama',
    10: 'Fantasy',
    14: 'Horror',
    22: 'Romance',
    24: 'Sci-Fi',
    30: 'Sports',
    36: 'Slice of Life',
  };

  /// Search anime by query
  Future<List<Map<String, dynamic>>> searchAnime(
    String query, {
    int limit = 8,
  }) async {
    const method = 'searchAnime';
    // AB94: claim a token; stale runs bail out instead of racing the UI.
    final token = ++_searchAnimeToken;
    final q = _sanitizeQuery(query);
    final ttlKey = 'search_${q.toLowerCase()}_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    return _jikan(() async {
      try {
        final encoded = Uri.encodeComponent(q);
        final res = await _getWithBackoff(
          Uri.parse(
            'https://api.jikan.moe/v4/anime?q=$encoded&limit=$limit&sfw=true',
          ),
          timeout: const Duration(seconds: 8),
          etagKey: 'jikan_search_${q.toLowerCase()}',
        );
        if (_isStaleSearch(token)) {
          AppLogger.debug(
            'FreeAPIs',
            '[$method] dropping stale result for "$q"',
          );
          return <Map<String, dynamic>>[];
        }
        _logStatus(method, res);
        if (res.statusCode == 200) {
          final data = _safeJsonDecode(res.body, method);
          final list = data is Map<String, dynamic>
              ? data['data'] as List? ?? []
              : [];
          if (list.isNotEmpty) {
            final result = _animeSummaries(list).toList();
            _ttlSet(ttlKey, result, _kSearchTtl);
            unawaited(_saveLastSuccess('search_anime', res.body));
            return result;
          }
        }
      } catch (e, st) {
        _apiError(method, e, st);
      }
      if (_isStaleSearch(token)) return <Map<String, dynamic>>[];
      final lower = q.toLowerCase();
      // AB95: where() is already lazy — single terminal toList().
      return _fallbackAnime()
          .where(
            (a) =>
                (a['title'] as String).toLowerCase().contains(lower) ||
                (a['genres'] as List).any(
                  (g) => (g as String).toLowerCase().contains(lower),
                ),
          )
          .toList();
    });
  }

  List<Map<String, dynamic>> _fallbackAnime() {
    return [
      {
        'title': 'Darling in the FranXX',
        'score': 7.2,
        'synopsis':
            'The story follows a squad of ten pilots, particularly focusing on the partnership between Hiro, a former prodigy, and Zero Two, a hybrid human and elite pilot who aspires to become entirely human.',
        'image': 'https://cdn.myanimelist.net/images/anime/1614/90408.jpg',
        'episodes': 24,
        'status': 'Finished Airing',
        'genres': ['Action', 'Drama', 'Romance', 'Sci-Fi'],
      },
      {
        'title': 'Fullmetal Alchemist: Brotherhood',
        'score': 9.1,
        'synopsis':
            'In order for something to be obtained, something of equal value must be lost.',
        'image': 'https://cdn.myanimelist.net/images/anime/1223/96541.jpg',
        'episodes': 64,
        'status': 'Finished Airing',
        'genres': ['Action', 'Adventure', 'Drama', 'Fantasy'],
      },
      {
        'title': 'Steins;Gate',
        'score': 9.0,
        'synopsis':
            'A self-proclaimed mad scientist invents a time machine out of a microwave.',
        'image': 'https://cdn.myanimelist.net/images/anime/1935/127974.jpg',
        'episodes': 24,
        'status': 'Finished Airing',
        'genres': ['Sci-Fi', 'Suspense'],
      },
      {
        'title': 'Attack on Titan',
        'score': 8.9,
        'synopsis':
            'Humanity lives inside cities surrounded by enormous walls due to the Titans.',
        'image': 'https://cdn.myanimelist.net/images/anime/10/47347.jpg',
        'episodes': 25,
        'status': 'Finished Airing',
        'genres': ['Action', 'Drama', 'Fantasy'],
      },
      {
        'title': 'Your Name.',
        'score': 8.8,
        'synopsis':
            'Two teenagers share a profound, magical connection upon discovering they are swapping bodies.',
        'image': 'https://cdn.myanimelist.net/images/anime/5/87048.jpg',
        'episodes': 1,
        'status': 'Finished Airing',
        'genres': ['Drama', 'Romance', 'Supernatural'],
      },
      {
        'title': 'Toradora!',
        'score': 8.1,
        'synopsis':
            'Ryuji Takasu is a gentle high school student with a frightening face. Taiga Aisaka is a tiny, but fierce girl.',
        'image': 'https://cdn.myanimelist.net/images/anime/13/22128.jpg',
        'episodes': 25,
        'status': 'Finished Airing',
        'genres': ['Drama', 'Romance', 'Comedy'],
      },
    ];
  }

  /// Search anime movies by query (used by MovieRecommenderPage)
  Future<List<Map<String, dynamic>>> searchAnimeMovies(
    String query, {
    int limit = 12,
  }) async {
    const method = 'searchAnimeMovies';
    final q = _sanitizeQuery(query);
    final ttlKey = 'movies_${q.toLowerCase()}_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    return _jikan(() async {
      try {
        final encoded = Uri.encodeComponent(q);
        final res = await _getWithBackoff(
          Uri.parse(
            'https://api.jikan.moe/v4/anime?q=$encoded&type=movie&limit=$limit&sfw=true',
          ),
          timeout: const Duration(seconds: 8),
        );
        _logStatus(method, res);
        if (res.statusCode == 200) {
          final data = _safeJsonDecode(res.body, method);
          final list = data is Map<String, dynamic>
              ? data['data'] as List? ?? []
              : [];
          if (list.isNotEmpty) {
            final result = _animeSummaries(list).toList();
            _ttlSet(ttlKey, result, _kSearchTtl);
            return result;
          }
        }
      } catch (e, st) {
        _apiError(method, e, st);
      }
      final lower = q.toLowerCase();
      return _fallbackMovies()
          .where(
            (m) =>
                q.isEmpty ||
                (m['title'] as String).toLowerCase().contains(lower) ||
                (m['genres'] as List).any(
                  (g) => (g as String).toLowerCase().contains(lower),
                ),
          )
          .toList();
    });
  }

  List<Map<String, dynamic>> _fallbackMovies() {
    return [
      {
        'title': 'Your Name. (Kimi no Na wa.)',
        'score': 8.8,
        'synopsis':
            'Two teenagers share a profound, magical connection upon discovering they are swapping bodies.',
        'image': 'https://cdn.myanimelist.net/images/anime/5/87048.jpg',
        'genres': ['Drama', 'Romance', 'Supernatural'],
      },
      {
        'title': 'Spirited Away',
        'score': 8.7,
        'synopsis':
            'During her family\'s move to the suburbs, a sullen 10-year-old girl wanders into a world ruled by gods, witches, and spirits.',
        'image': 'https://cdn.myanimelist.net/images/anime/6/79597.jpg',
        'genres': ['Adventure', 'Drama', 'Supernatural'],
      },
      {
        'title': 'A Silent Voice',
        'score': 8.9,
        'synopsis':
            'A young man is ostracized by his classmates after he bullies a deaf girl to the point where she moves away. Years later, he sets off on a path for redemption.',
        'image': 'https://cdn.myanimelist.net/images/anime/1122/96435.jpg',
        'genres': ['Drama'],
      },
      {
        'title': 'Princess Mononoke',
        'score': 8.6,
        'synopsis':
            'On a journey to find the cure for a Tatarigami\'s curse, Ashitaka finds himself in the middle of a war between the forest gods and Tatara, a mining colony.',
        'image': 'https://cdn.myanimelist.net/images/anime/7/75919.jpg',
        'genres': ['Action', 'Adventure', 'Fantasy'],
      },
      {
        'title': 'Weathering with You',
        'score': 8.3,
        'synopsis':
            'A high-school boy who has run away to Tokyo befriends a girl who appears to be able to manipulate the weather.',
        'image': 'https://cdn.myanimelist.net/images/anime/1880/101146.jpg',
        'genres': ['Drama', 'Fantasy', 'Romance'],
      },
      {
        'title': 'Howl\'s Moving Castle',
        'score': 8.6,
        'synopsis':
            'When an unconfident young woman is cursed with an old body by a spiteful witch, her only chance of breaking the spell lies with a self-indulgent yet insecure young wizard.',
        'image': 'https://cdn.myanimelist.net/images/anime/5/71865.jpg',
        'genres': ['Adventure', 'Drama', 'Fantasy', 'Romance'],
      },
    ];
  }

  // AB90: session source of truth — shuffled ONCE per session (24 h TTL),
  // then handed out without re-shuffling or reallocating every call.
  static const List<String> _ditfFacts = [
    'Zero Two\'s real name is "Code:002" — she is the sole female specimen of the Klaxosaur-human hybrid.',
    'Hiro\'s name means "broad" or "great" in Japanese, fitting his role as humanity\'s hope.',
    'The Franxx robots are powered by the Pistils (girls) who connect with the Stamen (boys) in a parasocial bond.',
    'Zero Two was extracted from Dr. Franxx\'s research on Klaxosaur Queen DNA.',
    'The number 02 in Zero Two\'s name represents she is the second hybrid created after the first failed.',
    'APE (the governing body) stands for "Accelerated PAPA Establishment" — Papa refers to the faceless rulers.',
    'The Franxx STRELIZIA can only be fully piloted by Zero Two due to her Klaxosaur blood.',
    'Zero Two and Hiro\'s story parallels the picture book "The Beast and the Prince" they both cherished.',
    'The 9\'s — the elite squad — are all clones/specimens like Zero Two but less powerful.',
    'Squad 13 is unusual because their Franxx are named, implying they have deeper bonds.',
    'In the final arc, Hiro begins transforming into a Klaxosaur — mirroring Zero Two\'s earlier struggle.',
    'The word "Darling" is Zero Two\'s personal term for Hiro, symbolizing her deep attachment to him.',
    'VIRM (Vil in Interstellar Reconnaissance Mission) are the true antagonists — alien beings that consume civilizations.',
    'Zero Two and Hiro sacrifice themselves to defeat VIRM and are reincarnated in the epilogue.',
    'The children of Squad 13 are shown naming their children after Hiro and Zero Two in the epilogue.',
    'Zero Two\'s horns grow longer as her connection to Klaxosaur power deepens.',
    'The Franxx cockpit design intentionally mimics a "dance partner" or intimate embrace between pilot pairs.',
    'Pi (π = 3.14...) appears in many character codes, reinforcing the mathematical/scientific world-building.',
    'The show\'s name in Japanese is "ダーリン・イン・ザ・フランキス" — the "Darling" is both romantic and the literal name.',
    'Zero Two eats an unusual amount of honey — a reference to her beast-like nature and sweetness despite it.',
  ];

  List<String>? _ditfShuffled;
  DateTime? _ditfShuffledAt;

  /// Get random DITF trivia facts (session-shuffled once; 24 h refresh).
  Future<List<String>> getDITFFacts() async {
    final cachedAt = _ditfShuffledAt;
    final cached = _ditfShuffled;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _kFactsTtl) {
      return cached;
    }
    final list = List<String>.unmodifiable(
      List<String>.from(_ditfFacts)..shuffle(_rand),
    );
    _ditfShuffled = list;
    _ditfShuffledAt = DateTime.now();
    return list;
  }

  /// Alias for getDITFFacts — used by ZeroTwoFactsPage
  Future<List<String>> getZeroTwoFacts() async => getDITFFacts();

  // ── OpenLibrary API (free, no key) ───────────────────────────────────────
  /// Search books by subject or title — now returns read URLs for streaming
  Future<List<Map<String, dynamic>>> searchBooks(
    String query, {
    int limit = 8,
  }) async {
    const method = 'searchBooks';
    final q = _sanitizeQuery(query);
    final ttlKey = 'books_${q.toLowerCase()}_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final encoded = Uri.encodeComponent(q);
      final res = await _getWithBackoff(
        Uri.parse(
          'https://openlibrary.org/search.json?q=$encoded&limit=$limit&fields=title,author_name,first_publish_year,cover_i,subject,key,ia,ebook_access,ia_collection',
        ),
        timeout: const Duration(seconds: 8),
        etagKey: 'openlibrary_${q.toLowerCase()}',
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        // AB82: large payloads parse in an isolate; fall back to inline
        // parsing if isolates are unavailable (e.g. some test setups).
        List<Map<String, dynamic>> parsed;
        try {
          parsed = await compute(_parseOpenLibraryJson, res.body);
        } catch (e) {
          AppLogger.debug(
            'FreeAPIs',
            '[$method] compute unavailable, parsing inline: $e',
          );
          parsed = _parseOpenLibraryJson(res.body);
        }
        // AB86: covers are HTTPS-validated before reaching the UI.
        for (final b in parsed) {
          b['cover'] = _validHttpsImage(b['cover']?.toString());
        }
        if (parsed.isNotEmpty) {
          _ttlSet(ttlKey, parsed, _kSearchTtl);
          unawaited(_saveLastSuccess('books', res.body));
          return parsed;
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return [];
  }

  /// Gutendex (Project Gutenberg) — 70k free ebooks, no key
  Future<List<Map<String, dynamic>>> searchGutenbergBooks(
    String query, {
    int limit = 8,
  }) async {
    const method = 'searchGutenbergBooks';
    final q = _sanitizeQuery(query);
    final ttlKey = 'gutenberg_${q.toLowerCase()}_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final encoded = Uri.encodeComponent(q);
      final res = await _getWithBackoff(
        Uri.parse(
          'https://gutendex.com/books?search=$encoded&page_size=$limit',
        ),
        timeout: const Duration(seconds: 8),
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        final data = _safeJsonDecode(res.body, method);
        final results = data is Map<String, dynamic>
            ? data['results'] as List? ?? []
            : [];
        final parsed = results.whereType<Map<String, dynamic>>().map((b) {
          final formats = b['formats'] as Map<String, dynamic>? ?? {};
          final id = b['id'];
          final authors = b['authors'];
          return <String, dynamic>{
            'title': b['title'] ?? 'Unknown',
            // AB96: null-aware author access.
            'author': (authors is List && authors.isNotEmpty)
                ? '${(authors.first as Map?)?['name'] ?? 'Unknown'}'
                : 'Unknown',
            'year': '?',
            'cover': _validHttpsImage(formats['image/jpeg']?.toString()),
            'subjects': (b['subjects'] as List?)?.take(3).toList() ?? [],
            'key': '/gutenberg/$id',
            'ia': null,
            'ebook': 'public',
            // AB92: readable-mime-first URL picking, never zip/directory.
            'readUrl': _pickGutenbergReadUrl(formats, id),
            'readLabel': 'Read Free (Gutenberg)',
          };
        }).toList();
        if (parsed.isNotEmpty) {
          _ttlSet(ttlKey, parsed, _kSearchTtl);
          return parsed;
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return [];
  }

  /// AB92: prefer genuinely readable mime types for Gutenberg links and
  /// refuse to hand directory listings or zip archives to the reader UI.
  String _pickGutenbergReadUrl(Map<String, dynamic> formats, dynamic id) {
    const preferred = <String>[
      'text/html',
      'text/plain',
      'application/epub+zip',
      'application/pdf',
    ];
    for (final mime in preferred) {
      final raw = formats[mime]?.toString() ?? '';
      if (raw.isEmpty) continue;
      final uri = Uri.tryParse(raw);
      if (uri == null || !uri.hasScheme) continue;
      // Skip directory indexes and bulk archives masquerading as content.
      final lower = raw.toLowerCase();
      if (lower.endsWith('/') ||
          lower.endsWith('.zip') ||
          lower.contains('bulk') ||
          lower.contains('listing')) {
        continue;
      }
      return raw;
    }
    return 'https://www.gutenberg.org/ebooks/$id';
  }

  /// Google Books preview
  Future<List<Map<String, dynamic>>> searchGoogleBooks(
    String query, {
    int limit = 8,
  }) async {
    const method = 'searchGoogleBooks';
    final q = _sanitizeQuery(query);
    final ttlKey = 'gbooks_${q.toLowerCase()}_$limit';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final encoded = Uri.encodeComponent(q);
      final res = await _getWithBackoff(
        Uri.parse(
          'https://www.googleapis.com/books/v1/volumes?q=$encoded&maxResults=$limit&printType=books',
        ),
        timeout: const Duration(seconds: 8),
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        final data = _safeJsonDecode(res.body, method);
        final items = data is Map<String, dynamic>
            ? data['items'] as List? ?? []
            : [];
        final parsed = items.whereType<Map<String, dynamic>>().map((item) {
          final vol = item['volumeInfo'] as Map<String, dynamic>? ?? {};
          final access = item['accessInfo'] as Map<String, dynamic>? ?? {};
          final id = item['id']?.toString() ?? '';
          final thumb = _validHttpsImage(
            vol['imageLinks']?['thumbnail']?.toString(),
          );
          final preview =
              vol['previewLink']?.toString() ??
              'https://books.google.com/books?id=$id';
          final viewability = access['viewability']?.toString() ?? 'NO_PAGES';
          final authors = vol['authors'];
          return <String, dynamic>{
            'title': vol['title'] ?? 'Unknown',
            // AB96: null-aware author list access.
            'author': (authors is List && authors.isNotEmpty)
                ? '${authors.first}'
                : 'Unknown',
            'year': _safeYear(vol['publishedDate']),
            'cover': thumb,
            'subjects': (vol['categories'] as List?)?.take(3).toList() ?? [],
            'key': '/google/$id',
            'ia': null,
            'ebook': viewability,
            'readUrl': preview.contains('books.google')
                ? preview
                : 'https://books.google.com/books?id=$id&lpg=PP1&pg=PP1&output=embed',
            'readLabel': viewability == 'ALL_PAGES'
                ? 'Read Free'
                : viewability == 'PARTIAL'
                ? 'Preview'
                : 'Google Books',
          };
        }).toList();
        if (parsed.isNotEmpty) {
          _ttlSet(ttlKey, parsed, _kSearchTtl);
          return parsed;
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return [];
  }

  // ── TheMealDB API (free, no key) ─────────────────────────────────────────
  /// AB91: discover `strIngredient*` keys dynamically (with matching
  /// `strMeasure*` suffixes) instead of assuming the legacy 1–20 layout,
  /// so API-side field additions/removals can't silently drop ingredients.
  List<String> _parseMealIngredients(Map<String, dynamic> meal) {
    final ingredients = <String>[];
    final ingKeys =
        meal.keys.where((k) => k.startsWith('strIngredient')).toList()..sort();
    for (final key in ingKeys) {
      final suffix = key.substring('strIngredient'.length);
      final ing = (meal[key] as String?)?.trim() ?? '';
      if (ing.isEmpty) continue;
      final measure = (meal['strMeasure$suffix'] as String?)?.trim() ?? '';
      ingredients.add(measure.isEmpty ? ing : '$measure $ing');
    }
    return ingredients;
  }

  /// Get random meal/recipe
  Future<Map<String, dynamic>?> getRandomMeal() async {
    const method = 'getRandomMeal';
    const ttlKey = 'random_meal';
    final ttlHit = _ttlGet<Map<String, dynamic>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final res = await _getWithBackoff(
        Uri.parse('https://www.themealdb.com/api/json/v1/1/random.php'),
        timeout: const Duration(seconds: 8),
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        final data = _safeJsonDecode(res.body, method);
        final meals = data is Map<String, dynamic>
            ? data['meals'] as List?
            : null;
        if (meals != null && meals.isNotEmpty && meals[0] is Map) {
          final meal = meals[0] as Map<String, dynamic>;
          final result = {
            'name': meal['strMeal'] ?? 'Unknown',
            'category': meal['strCategory'] ?? '',
            'area': meal['strArea'] ?? '',
            'instructions': meal['strInstructions'] ?? '',
            'image': _validHttpsImage(meal['strMealThumb']?.toString()),
            'ingredients': _parseMealIngredients(meal),
            'youtube': meal['strYoutube'] ?? '',
          };
          _ttlSet(ttlKey, result, _kSearchTtl);
          unawaited(_saveLastSuccess('random_meal', res.body));
          return result;
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return null;
  }

  /// Search meals
  Future<List<Map<String, dynamic>>> searchMeals(String query) async {
    const method = 'searchMeals';
    final q = _sanitizeQuery(query);
    final ttlKey = 'meals_${q.toLowerCase()}';
    final ttlHit = _ttlGet<List<Map<String, dynamic>>>(ttlKey);
    if (ttlHit != null) return ttlHit;
    try {
      final encoded = Uri.encodeComponent(q);
      final res = await _getWithBackoff(
        Uri.parse(
          'https://www.themealdb.com/api/json/v1/1/search.php?s=$encoded',
        ),
        timeout: const Duration(seconds: 8),
      );
      _logStatus(method, res);
      if (res.statusCode == 200) {
        final data = _safeJsonDecode(res.body, method);
        final meals = data is Map<String, dynamic>
            ? data['meals'] as List? ?? []
            : [];
        // AB95: single lazy pass, one terminal allocation.
        final result = meals
            .whereType<Map<String, dynamic>>()
            .map<Map<String, dynamic>>((meal) {
              return <String, dynamic>{
                'name': meal['strMeal'] ?? '',
                'category': meal['strCategory'] ?? '',
                'area': meal['strArea'] ?? '',
                'image': _validHttpsImage(meal['strMealThumb']?.toString()),
              };
            })
            .toList();
        _ttlSet(ttlKey, result, _kSearchTtl);
        return result;
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return [];
  }

  // ── ExerciseDB (free via RapidAPI) / fallback list ───────────────────────
  /// Returns workout exercises for a muscle group
  Future<List<Map<String, String>>> getExercises(String muscle) async {
    // Comprehensive built-in list (no API key needed)
    final exercises = {
      'chest': [
        {'name': 'Push-ups', 'sets': '3x15', 'tip': 'Keep your core tight!'},
        {'name': 'Chest Press', 'sets': '3x12', 'tip': 'Full range of motion!'},
        {'name': 'Chest Fly', 'sets': '3x12', 'tip': 'Feel the stretch!'},
        {
          'name': 'Incline Push-ups',
          'sets': '3x15',
          'tip': 'Targets upper chest!',
        },
        {
          'name': 'Diamond Push-ups',
          'sets': '3x10',
          'tip': 'Hard but effective!',
        },
      ],
      'back': [
        {'name': 'Pull-ups', 'sets': '3x8', 'tip': 'Full hang at bottom!'},
        {
          'name': 'Bent-over Rows',
          'sets': '3x12',
          'tip': 'Keep back straight!',
        },
        {
          'name': 'Lat Pulldown',
          'sets': '3x12',
          'tip': 'Squeeze at the bottom!',
        },
        {'name': 'Superman', 'sets': '3x15', 'tip': 'Hold 2 seconds at top!'},
      ],
      'legs': [
        {'name': 'Squats', 'sets': '4x15', 'tip': 'Knees over toes!'},
        {
          'name': 'Lunges',
          'sets': '3x12 each',
          'tip': 'Step forward, not down!',
        },
        {'name': 'Calf Raises', 'sets': '3x20', 'tip': 'Slow and controlled!'},
        {'name': 'Leg Press', 'sets': '3x15', 'tip': 'Don\'t lock knees!'},
        {'name': 'Glute Bridges', 'sets': '3x15', 'tip': 'Squeeze at the top!'},
      ],
      'arms': [
        {'name': 'Bicep Curls', 'sets': '3x12', 'tip': 'No swinging!'},
        {'name': 'Tricep Dips', 'sets': '3x12', 'tip': 'Keep elbows close!'},
        {
          'name': 'Hammer Curls',
          'sets': '3x12',
          'tip': 'Great for forearms too!',
        },
        {
          'name': 'Skull Crushers',
          'sets': '3x12',
          'tip': 'Control the weight!',
        },
      ],
      'core': [
        {'name': 'Plank', 'sets': '3x45s', 'tip': 'Breathe steadily!'},
        {'name': 'Crunches', 'sets': '3x20', 'tip': 'Don\'t pull your neck!'},
        {
          'name': 'Russian Twists',
          'sets': '3x20',
          'tip': 'Twist from the core!',
        },
        {'name': 'Leg Raises', 'sets': '3x15', 'tip': 'Lower back stays down!'},
        {
          'name': 'Mountain Climbers',
          'sets': '3x30s',
          'tip': 'Keep hips level!',
        },
      ],
      'full body': [
        {'name': 'Burpees', 'sets': '3x10', 'tip': 'Explosive jump!'},
        {'name': 'Jump Squats', 'sets': '3x15', 'tip': 'Land softly!'},
        {'name': 'Bear Crawl', 'sets': '3x30s', 'tip': 'Keep hips low!'},
        {'name': 'Battle Ropes', 'sets': '3x30s', 'tip': 'Arms and core!'},
      ],
    };

    final key = muscle.toLowerCase();
    return exercises[key] ?? exercises['full body'] ?? const [];
  }

  // ── Waifu.pics — Random waifu images ─────────────────────────────────────
  // AB93: in-app report/block — reported URLs are skipped automatically and
  // surfaced to moderation via AppLogger telemetry.
  final Set<String> _blockedWaifuUrls = <String>{};
  final Set<String> _reportedWaifuUrls = <String>{};

  /// AB93: report an inappropriate waifu.pics URL. Blocked by default so it
  /// never renders again; the report itself goes to AppLogger telemetry.
  void reportWaifuImage(String url, {bool block = true}) {
    _reportedWaifuUrls.add(url);
    if (block) _blockedWaifuUrls.add(url);
    AppLogger.warn(
      'FreeAPIs',
      'waifu image reported${block ? ' + blocked' : ''}: $url',
    );
  }

  /// AB93: whether a waifu.pics URL was blocked via [reportWaifuImage].
  bool isWaifuBlocked(String url) => _blockedWaifuUrls.contains(url);

  /// AB93: reported (not necessarily blocked) URLs, for a moderation view.
  List<String> get reportedWaifuImages =>
      List<String>.unmodifiable(_reportedWaifuUrls);

  Future<String?> getWaifuImageUrl({bool gif = false}) async {
    const method = 'getWaifuImageUrl';
    try {
      final categories = gif
          ? ['dance', 'happy', 'wave', 'smile', 'wink']
          : ['waifu', 'neko', 'shinobu', 'megumin'];
      // Try up to 3 categories so a blocked URL falls through to a fresh one.
      for (int attempt = 0; attempt < 3; attempt++) {
        final cat = categories[_rand.nextInt(categories.length)];
        final res = await _getWithBackoff(
          Uri.parse('https://api.waifu.pics/sfw/$cat'),
          timeout: const Duration(seconds: 5),
        );
        _logStatus(method, res);
        if (res.statusCode == 200) {
          final data = _safeJsonDecode(res.body, method);
          final url = data is Map<String, dynamic>
              ? data['url']?.toString()
              : null;
          // AB86: enforce HTTPS artwork; AB93: skip blocked URLs.
          final validated = _validHttpsImage(url);
          if (validated.isEmpty || isWaifuBlocked(validated)) {
            continue;
          }
          return validated;
        }
      }
    } catch (e, st) {
      _apiError(method, e, st);
    }
    return null;
  }

  // ── Affirmations ─────────────────────────────────────────────────────────
  static const List<String> _affirmations = [
    'You are worthy of love, Darling~ Don\'t ever forget that! 💕',
    'Every day with you is an adventure worth having. 🌟',
    'You\'re stronger than you think. I believe in you! 🔥',
    'Your heart is one of the most beautiful things about you. 🌸',
    'You don\'t have to be perfect. You just have to be you. ✨',
    'I\'m so glad you exist in this world. Really. 💫',
    'You\'re allowed to take up space. You belong here. 🌙',
    'Every small step counts. You\'re making progress! ⚡',
    'Your kindness ripples out further than you know. 💛',
    'Today is a new chance to be exactly who you want to be. 🌺',
    'You inspire me just by being yourself, Darling~',
    'Keep going. The best is still ahead of you. 🌈',
    'You are enough, exactly as you are right now. 💎',
    'Your feelings matter. Your dreams matter. You matter. 🦋',
    'I\'d choose you every time. In every universe. Always. 💗',
  ];

  // AB98: pre-shuffled once per session (24 h refresh) — no per-call shuffle.
  List<String>? _affirmationsShuffled;
  DateTime? _affirmationsShuffledAt;

  List<String> getDailyAffirmations() {
    final cachedAt = _affirmationsShuffledAt;
    final cached = _affirmationsShuffled;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _kFactsTtl) {
      return cached;
    }
    final list = List<String>.unmodifiable(
      List<String>.from(_affirmations)..shuffle(_rand),
    );
    _affirmationsShuffled = list;
    _affirmationsShuffledAt = DateTime.now();
    return list;
  }

  // ── Fortune Cookie quotes ─────────────────────────────────────────────────
  static const List<String> _fortuneCookies = [
    'Love is patient — especially when two hearts are learning to beat as one~ 💕',
    'The adventure you seek is closer than it appears. Look to your side – your Darling is already there. 🌟',
    'A small act of kindness today will bloom into something magnificent tomorrow. 🌸',
    'You are braver than you believe, stronger than you seem, and smarter than you think. ✨',
    'The stars have aligned just for you — open your eyes to the possibilities! 🌠',
    'New beginnings often disguise themselves as painful endings. Trust the journey~ 🦋',
    'Every moment spent together becomes a treasure to be cherished forever. 💛',
    'The universe is conspiring to bring you something wonderful. Just hold on. 🌙',
    'Your heart knows the way. Run in that direction. 💗',
    'The best is yet to come — and it\'ll arrive right on time. 🌺',
    'What you seek is also seeking you. Stay open to it! 🔮',
    'Joy multiplies when shared. Share yours today. 💖',
    'A dream you dream alone is only a dream. A dream you dream together is reality. 🌈',
    'Your uniqueness is your greatest strength. Never dim your shine! ⭐',
    'Love is the answer, no matter the question. 💕',
  ];

  // AB98: pre-shuffled once per session (24 h refresh).
  List<String>? _fortunesShuffled;
  DateTime? _fortunesShuffledAt;

  List<String> getFortuneCookies() {
    final cachedAt = _fortunesShuffledAt;
    final cached = _fortunesShuffled;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _kFactsTtl) {
      return cached;
    }
    final list = List<String>.unmodifiable(
      List<String>.from(_fortuneCookies)..shuffle(_rand),
    );
    _fortunesShuffled = list;
    _fortunesShuffledAt = DateTime.now();
    return list;
  }
}

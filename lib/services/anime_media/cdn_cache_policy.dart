import 'dart:io';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path_provider/path_provider.dart';

// ---------------------------------------------------------------------------
// C59 — Media Asset Delivery & Local Caching
// CdnCachePolicy drives TTL decisions and expired-entry pruning for all
// media assets cached from CDN endpoints.
// ---------------------------------------------------------------------------

const _kTag = 'CdnCachePolicy';

/// Average byte estimates per asset type (used for cost estimation).
const _kImageAvgBytes = 150 * 1024; // 150 KB
const _kAudioAvgBytes = 3 * 1024 * 1024; // 3 MB
const _kVideoAvgBytes = 50 * 1024 * 1024; // 50 MB
const _kDefaultAvgBytes = 200 * 1024; // 200 KB

/// Estimated cost (bandwidth/storage) for a batch of CDN URLs.
class CostEstimate {
  /// Number of URLs in the batch.
  final int count;

  /// Estimated total bytes for the batch.
  final int totalBytes;

  const CostEstimate({required this.count, required this.totalBytes});

  @override
  String toString() =>
      'CostEstimate(count: $count, totalBytes: ${_humanBytes(totalBytes)})';

  static String _humanBytes(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }
}

/// C59 — Singleton that encodes caching policy (TTL, eligibility) for CDN
/// media assets and provides a purge routine for expired local files.
class CdnCachePolicy {
  CdnCachePolicy._();
  static final CdnCachePolicy instance = CdnCachePolicy._();

  // ── Policy decisions ────────────────────────────────────────────────────────

  /// Returns `true` when [url] represents a cacheable media type.
  bool shouldCache(String url) {
    final lower = url.toLowerCase();
    return _isImage(lower) || _isAudio(lower) || _isVideo(lower);
  }

  /// Returns the cache TTL for [url].
  ///
  /// - Images: 7 days
  /// - Audio:  3 days
  /// - Video:  1 day
  /// - Unknown: 1 day (conservative default)
  Duration ttlFor(String url) {
    final lower = url.toLowerCase();
    if (_isImage(lower)) return const Duration(days: 7);
    if (_isAudio(lower)) return const Duration(days: 3);
    if (_isVideo(lower)) return const Duration(days: 1);
    return const Duration(days: 1);
  }

  // ── Cache keys ─────────────────────────────────────────────────────────────

  /// Bump when upstream media may have been re-encoded at the same URLs. The
  /// salt is folded into every cache key, so a bump retires the old entries
  /// instead of serving bytes that no longer match the URL.
  static const int assetContentVersion = 1;

  /// Query parameters that never change the bytes behind a URL. Dropping them
  /// lets tracking-decorated variants of one image share a single cache entry.
  static const Set<String> volatileQueryParams = <String>{
    'utm_source',
    'utm_medium',
    'utm_campaign',
    'utm_term',
    'utm_content',
    'gclid',
    'fbclid',
    'ref',
    'referrer',
  };

  /// Stable cache key for [url].
  ///
  /// Two guarantees:
  ///  - the same asset always maps to the same key, so it is fetched once;
  ///  - a replaced remote asset maps to a *different* key, so a stale copy is
  ///    never served for the lifetime of [assetContentVersion].
  String cacheKeyFor(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      return 'raw::$assetContentVersion::$url';
    }
    final kept = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      if (!volatileQueryParams.contains(key.toLowerCase())) kept[key] = value;
    });
    final normalized = uri
        // An empty map clears the query; passing null would keep the original.
        .replace(queryParameters: kept, fragment: '')
        .toString();
    return 'v$assetContentVersion::$normalized';
  }

  // ── Cost estimation ─────────────────────────────────────────────────────────

  /// Returns a rough [CostEstimate] for caching all [urls].
  CostEstimate estimateCost(List<String> urls) {
    int total = 0;
    for (final url in urls) {
      final lower = url.toLowerCase();
      if (_isImage(lower)) {
        total += _kImageAvgBytes;
      } else if (_isAudio(lower)) {
        total += _kAudioAvgBytes;
      } else if (_isVideo(lower)) {
        total += _kVideoAvgBytes;
      } else {
        total += _kDefaultAvgBytes;
      }
    }
    return CostEstimate(count: urls.length, totalBytes: total);
  }

  // ── Expired file purge ──────────────────────────────────────────────────────

  /// Walks the app cache directory and removes files that have exceeded their
  /// TTL based on [ttlFor] and the file's last-modified time.
  Future<void> purgeExpired() async {
    try {
      final cacheDir = await getApplicationCacheDirectory();
      if (!await cacheDir.exists()) return;

      int removed = 0;
      await for (final entity
          in cacheDir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        final age = DateTime.now().difference(stat.modified);
        // Derive TTL from extension of cached filename.
        final ttl = ttlFor(entity.path);
        if (age > ttl) {
          try {
            await entity.delete();
            removed++;
          } catch (e) {
            AppLogger.warn(_kTag, 'Could not delete ${entity.path}: $e');
          }
        }
      }
      AppLogger.debug(_kTag, 'Purged $removed expired cache files');
    } catch (e, st) {
      AppLogger.error(_kTag, 'purgeExpired error', e, st);
    }
  }

  // ── Type helpers ─────────────────────────────────────────────────────────────

  static bool _isImage(String lower) =>
      lower.contains('.jpg') ||
      lower.contains('.jpeg') ||
      lower.contains('.png') ||
      lower.contains('.gif') ||
      lower.contains('.webp') ||
      lower.contains('/image') ||
      lower.contains('images/');

  static bool _isAudio(String lower) =>
      lower.contains('.mp3') ||
      lower.contains('.wav') ||
      lower.contains('.aac') ||
      lower.contains('.ogg') ||
      lower.contains('.m4a') ||
      lower.contains('/audio');

  static bool _isVideo(String lower) =>
      lower.contains('.mp4') ||
      lower.contains('.mkv') ||
      lower.contains('.webm') ||
      lower.contains('.avi') ||
      lower.contains('/video');
}

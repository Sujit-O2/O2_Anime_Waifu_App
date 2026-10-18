import 'dart:io';

import 'package:anime_waifu/core/widgets/optimized_image.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C51 / PERF-003, PERF-006, PERF-011 — Media Ingestion, Caching, Memory & Offline
// MediaCacheManager manages image pre-caching, bounded decodes, memory trimming,
// audio file downloads, and offline anime data access.
// ---------------------------------------------------------------------------

const _kTag = 'MediaCacheManager';
const _kOfflineAnimeKey = 'offline_anime_list';
const _kOfflineQueueKey = 'offline_anime_queue';

/// Represents a minimal cached anime entry.
class CachedAnimeEntry {
  final String id;
  final String title;
  final String? imageUrl;

  const CachedAnimeEntry({
    required this.id,
    required this.title,
    this.imageUrl,
  });

  factory CachedAnimeEntry.fromJson(Map<String, dynamic> json) =>
      CachedAnimeEntry(
        id: json['id'] as String,
        title: json['title'] as String,
        imageUrl: json['imageUrl'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };
}

/// Singleton managing media decoding, caching, memory trimming, and offline access.
class MediaCacheManager {
  MediaCacheManager._();
  static final MediaCacheManager instance = MediaCacheManager._();

  /// Default maximum concurrent image decodes during bulk caching (PERF-003).
  static const int maxConcurrentDecodes = 4;

  /// Default maximum preview decode dimension in physical pixels (PERF-003, PERF-011).
  static const int maxPreviewDimension = 720;

  // ── Image pre-caching ───────────────────────────────────────────────────────

  /// Bulk pre-caches [urls] using bounded concurrency and decode size hints (PERF-003, PERF-011).
  /// Silently skips invalid or empty URLs.
  Future<void> cacheImageList(
    List<String> urls, {
    int? maxDimension = maxPreviewDimension,
    int concurrency = maxConcurrentDecodes,
  }) async {
    final validUrls = urls
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty && (u.startsWith('http://') || u.startsWith('https://')))
        .toList();
    if (validUrls.isEmpty) return;

    int cached = 0;
    final clampedConcurrency = concurrency.clamp(1, 8);

    for (int i = 0; i < validUrls.length; i += clampedConcurrency) {
      final chunk = validUrls.skip(i).take(clampedConcurrency);
      await Future.wait(
        chunk.map((url) async {
          try {
            final provider = CachedNetworkImageProvider(url);
            final config = ImageConfiguration(
              size: maxDimension != null
                  ? Size(maxDimension.toDouble(), maxDimension.toDouble())
                  : null,
            );
            provider.resolve(config);
            cached++;
          } catch (e) {
            AppLogger.warn(_kTag, 'Failed to pre-cache image: $url — $e');
          }
        }),
      );
    }
    AppLogger.debug(_kTag, 'Pre-cached $cached/${urls.length} images (bounded)');
  }

  // ── Memory & Cache Management ──────────────────────────────────────────────

  /// Optimizes app memory use during media-heavy flows (PERF-006).
  ///
  /// Clears in-memory thumbnail previews and trims Flutter's global image cache.
  /// If [aggressive] is true, clears live decoded images as well.
  void trimMemory({bool aggressive = false}) {
    try {
      MediaPreviewCache.instance.clear();
      final imageCache = PaintingBinding.instance.imageCache;
      if (aggressive) {
        imageCache.clear();
        imageCache.clearLiveImages();
      } else {
        // Evict unreferenced cache entries while preserving currently active rendered frames
        imageCache.clear();
      }
      AppLogger.debug(_kTag, 'Trimmed media memory cache (aggressive: $aggressive)');
    } catch (e) {
      AppLogger.warn(_kTag, 'trimMemory failed: $e');
    }
  }

  /// Sets global image cache bounds suitable for device memory capacity (PERF-006, PERF-010).
  void tuneImageCacheBudget({int? maxSizeBytes, int? maxImageCount}) {
    try {
      final cache = PaintingBinding.instance.imageCache;
      if (maxSizeBytes != null) cache.maximumSizeBytes = maxSizeBytes;
      if (maxImageCount != null) cache.maximumSize = maxImageCount;
      AppLogger.debug(
        _kTag,
        'Tuned image cache: ${cache.maximumSize} items / ${cache.maximumSizeBytes ~/ (1024 * 1024)}MB',
      );
    } catch (e) {
      AppLogger.warn(_kTag, 'tuneImageCacheBudget failed: $e');
    }
  }

  /// Checks if an asset size in bytes is within acceptable memory budget (PERF-011).
  bool isAssetWithinBudget(int byteLength, {int maxByteBudget = 500 * 1024}) {
    return byteLength <= maxByteBudget;
  }

  // ── Audio caching ───────────────────────────────────────────────────────────

  /// Downloads the audio file at [url] to the app's cache directory.
  /// Returns the local file path on success, or `null` on failure.
  Future<String?> cacheAudioFile(String url) async {
    try {
      final dir = await _audioCacheDir();
      final fileName = Uri.parse(url).pathSegments.last;
      final file = File('${dir.path}/$fileName');
      if (await file.exists()) {
        AppLogger.debug(_kTag, 'Audio already cached: $fileName');
        return file.path;
      }
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        AppLogger.debug(_kTag, 'Audio cached: $fileName');
        return file.path;
      }
      AppLogger.warn(
        _kTag,
        'Audio download failed HTTP ${response.statusCode}: $url',
      );
      return null;
    } catch (e, st) {
      AppLogger.error(_kTag, 'cacheAudioFile error', e, st);
      return null;
    }
  }

  // ── Offline anime list ──────────────────────────────────────────────────────

  /// Returns the list of anime entries previously persisted for offline access.
  Future<List<CachedAnimeEntry>> getOfflineAnimeList() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_kOfflineAnimeKey) ?? [];
      return raw.map((e) {
        return CachedAnimeEntry.fromJson(
          Map<String, dynamic>.from(_decodeEntry(e)),
        );
      }).toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'getOfflineAnimeList error', e, st);
      return [];
    }
  }

  /// Queues [animeId] for offline download.
  Future<void> markForOffline(String animeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_kOfflineQueueKey) ?? [];
      if (!queue.contains(animeId)) {
        queue.add(animeId);
        await prefs.setStringList(_kOfflineQueueKey, queue);
        AppLogger.debug(_kTag, 'Queued anime $animeId for offline');
      }
    } catch (e, st) {
      AppLogger.error(_kTag, 'markForOffline error', e, st);
    }
  }

  /// Returns the total size in bytes of all files in the audio cache directory.
  Future<int> offlineCacheSize() async {
    try {
      final dir = await _audioCacheDir();
      if (!await dir.exists()) return 0;
      int total = 0;
      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (e, st) {
      AppLogger.error(_kTag, 'offlineCacheSize error', e, st);
      return 0;
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  Future<Directory> _audioCacheDir() async {
    final base = await getApplicationCacheDirectory();
    final dir = Directory('${base.path}/media_audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Map<String, dynamic> _decodeEntry(String raw) {
    // Stored as simple "id=X&title=Y&imageUrl=Z" query string.
    final parts = raw.split('&');
    final result = <String, dynamic>{};
    for (final part in parts) {
      final idx = part.indexOf('=');
      if (idx < 0) continue;
      result[part.substring(0, idx)] = Uri.decodeComponent(
        part.substring(idx + 1),
      );
    }
    return result;
  }
}

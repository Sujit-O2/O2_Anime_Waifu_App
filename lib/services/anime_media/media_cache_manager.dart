import 'dart:io';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C51 — Media Ingestion, Caching, Offline Access
// MediaCacheManager pre-caches images/audio and provides offline anime lists
// via SharedPreferences + local file storage.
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

/// C51 — Singleton that manages image pre-caching, audio file downloads, and
/// offline anime data access.
class MediaCacheManager {
  MediaCacheManager._();
  static final MediaCacheManager instance = MediaCacheManager._();

  // ── Image pre-caching ───────────────────────────────────────────────────────

  /// Bulk pre-caches [urls] using [CachedNetworkImage]'s image cache.
  /// Silently skips invalid or empty URLs.
  Future<void> cacheImageList(List<String> urls) async {
    int cached = 0;
    for (final url in urls) {
      if (url.isEmpty) continue;
      try {
        CachedNetworkImageProvider(url).resolve(const ImageConfiguration());
        cached++;
      } catch (e) {
        AppLogger.warn(_kTag, 'Failed to pre-cache image: $url — $e');
      }
    }
    AppLogger.debug(_kTag, 'Pre-cached $cached/${urls.length} images');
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
        final json = Map<String, dynamic>.from(
          (Uri.splitQueryString(e)..removeWhere((_, v) => v.isEmpty)),
        );
        // Re-use simple key=value encoding stored as JSON string.
        return CachedAnimeEntry.fromJson(
          Map<String, dynamic>.from(_decodeEntry(e)),
        );
      }).toList();
    } catch (e, st) {
      AppLogger.error(_kTag, 'getOfflineAnimeList error', e, st);
      return [];
    }
  }

  /// Queues [animeId] for offline download.  The actual download is triggered
  /// on the next [processOfflineQueue] call.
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

extension on Future<ImageStreamCompleter> {
  Future<T> as<T>() async => await this as T;
}

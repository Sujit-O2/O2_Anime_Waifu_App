// lib/services/ar/model_cache_service.dart
// AG2 — Local cache for downloaded 3D (.glb / .gltf) model files.
//
// Uses path_provider for storage and SHA-256 of the URL as the cache key so
// the same model is never re-downloaded.

import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'ModelCacheService';

/// Result returned by [ModelCacheService.getModel].
class ModelCacheResult {
  /// Local [File] pointing to the cached model.
  final File file;

  /// [true] if the file was already cached; [false] if it was freshly downloaded.
  final bool wasCached;

  const ModelCacheResult({required this.file, required this.wasCached});
}

/// Caches downloaded 3D model files locally.
///
/// The cache directory is `<app_cache>/3d_models/`.
/// Files are keyed by the SHA-256 hash of the remote URL to avoid collisions
/// and to support content-addressable invalidation.
class ModelCacheService {
  ModelCacheService._();
  static final ModelCacheService instance = ModelCacheService._();

  Directory? _cacheDir;

  Future<Directory> _getCacheDir() async {
    var dir = _cacheDir;
    if (dir == null) {
      final appCache = await getApplicationCacheDirectory();
      dir = Directory('${appCache.path}/3d_models');
      _cacheDir = dir;
    }
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Returns a SHA-256 hex digest of [url] (used as the cache filename).
  static String _hashUrl(String url) {
    final bytes = utf8.encode(url);
    return sha256.convert(bytes).toString();
  }

  /// Returns the local [File] for a given [url] if it exists in the cache.
  Future<File?> getCachedFile(String url) async {
    final dir = await _getCacheDir();
    final file = File('${dir.path}/${_hashUrl(url)}.glb');
    return file.existsSync() ? file : null;
  }

  /// Downloads the model at [url] if not cached, emitting download progress
  /// on [onProgress] (0.0 → 1.0).
  ///
  /// Returns a [ModelCacheResult] with the local [File] and a flag indicating
  /// whether the file was already cached.
  Future<ModelCacheResult> getModel(
    String url, {
    void Function(double progress)? onProgress,
  }) async {
    final cached = await getCachedFile(url);
    if (cached != null) {
      AppLogger.debug(_tag, 'Cache HIT: $url');
      return ModelCacheResult(file: cached, wasCached: true);
    }

    AppLogger.info(_tag, 'Cache MISS — downloading: $url');
    onProgress?.call(0.0);

    final dir = await _getCacheDir();
    final dest = File('${dir.path}/${_hashUrl(url)}.glb');

    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception(
        'ModelCacheService: failed to download $url (HTTP ${response.statusCode})',
      );
    }

    await dest.writeAsBytes(response.bodyBytes);
    onProgress?.call(1.0);

    AppLogger.info(_tag, 'Downloaded ${response.bodyBytes.length} bytes → ${dest.path}');
    return ModelCacheResult(file: dest, wasCached: false);
  }

  /// Deletes the cached model for [url], if any.
  Future<void> evict(String url) async {
    final cached = await getCachedFile(url);
    if (cached != null) {
      await cached.delete();
      AppLogger.debug(_tag, 'Evicted: $url');
    }
  }

  /// Clears all cached models.
  Future<void> clearAll() async {
    final dir = await _getCacheDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      AppLogger.info(_tag, 'Cache cleared');
    }
  }

  /// Returns the total size in bytes of all cached models.
  Future<int> cacheSize() async {
    final dir = await _getCacheDir();
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }
}

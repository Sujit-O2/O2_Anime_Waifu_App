import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/services/anime_media/cdn_cache_policy.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Image Cache Manager
/// Implements 3-layer caching: Memory → Disk → Network
class ImageCacheManager {
  static final ImageCacheManager _instance = ImageCacheManager._internal();

  factory ImageCacheManager() {
    return _instance;
  }

  ImageCacheManager._internal();

  // Memory cache (in-memory storage)
  final Map<String, CachedImage> _memoryCache = {};

  // Cache manager (disk cache)
  CacheManager? _cacheManager;
  bool _isInitialized = false;

  // Configuration
  static const int maxMemoryCacheSize = 25; // reduced from 60
  static const Duration memoryCacheDuration = Duration(hours: 6);
  static const Duration diskCacheDuration = Duration(days: 2);
  static const int maxDiskCacheObjects = 30; // reduced from 40

  /// Initialize cache manager
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      _cacheManager = CacheManager(
        Config(
          'anime_waifu_cache',
          stalePeriod: diskCacheDuration,
          maxNrOfCacheObjects: maxDiskCacheObjects,
          repo: JsonCacheInfoRepository(databaseName: 'anime_waifu_cache'),
        ),
      );
      _isInitialized = true;
      startAutoCleanup(interval: const Duration(hours: 2));

      AppLogger.info('ImageCache', 'Image Cache Manager initialized');
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.error(
          'ImageCache',
          'Error initializing Image Cache Manager',
          e,
          st,
        );
      }
    }
  }

  /// Get image from cache or network
  Future<Result<Uint8List>> getImage(String imageUrl) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      // 1. Check memory cache first (fastest)
      final memoryCached = _getFromMemoryCache(imageUrl);
      if (memoryCached != null) {
        AppLogger.debug('ImageCache', 'Image loaded from memory cache');
        return Result.success(memoryCached);
      }

      // 2. Check disk cache (fast), fallback to network fetch
      final diskResult = await _getFromDiskOrNetworkCache(imageUrl);
      if (diskResult.isSuccess) {
        final diskCached = diskResult.data;
        if (diskCached != null) {
          AppLogger.debug('ImageCache', 'Image loaded from disk cache');
          _addToMemoryCache(imageUrl, diskCached);
          return Result.success(diskCached);
        }
      } else {
        // Preserve distinction: log already done in _getFromDiskOrNetworkCache;
        // fall through to generic failure below (error vs miss handled via Result)
        if (kDebugMode)
          AppLogger.debug(
            'ImageCache',
            'Disk cache miss or error: ${diskResult.getErrorMessage()}',
          );
      }

      return Result.failure(
        AppException(message: 'Failed to load image: $imageUrl'),
      );
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Get from memory cache
  Uint8List? _getFromMemoryCache(String key) {
    final cached = _memoryCache[key];

    if (cached != null) {
      // Check if expired
      if (DateTime.now().isBefore(cached.expireAt)) {
        return cached.data;
      } else {
        _memoryCache.remove(key);
      }
    }

    return null;
  }

  /// Add to memory cache
  void _addToMemoryCache(String key, Uint8List data) {
    // Refresh insertion order so this behaves like a simple LRU.
    _memoryCache.remove(key);

    // Check cache size limit
    if (_memoryCache.length >= maxMemoryCacheSize) {
      // Clean expired entries first
      cleanupExpiredCache();
    }

    // If still at capacity after cleanup, evict oldest
    if (_memoryCache.length >= maxMemoryCacheSize) {
      final oldestKey = _memoryCache.keys.first;
      _memoryCache.remove(oldestKey);
    }

    _memoryCache[key] = CachedImage(
      data: data,
      expireAt: DateTime.now().add(memoryCacheDuration),
    );
  }

  /// Get from disk cache — returns [Result] to distinguish cache-miss /
  /// network error ([Failure]) from hit ([Success]). Previously returned
  /// nullable [Uint8List] which conflated "not cached" and "error" (fix #20).
  Future<Result<Uint8List>> _getFromDiskOrNetworkCache(String url) async {
    try {
      if (_cacheManager == null) {
        return Result.failure(
          AppException(message: 'Cache manager not initialized'),
        );
      }
      final file = await _cacheManager!.getSingleFile(
        url,
        // Key on the normalised, version-salted URL so tracking variants share
        // one entry and a re-encoded remote asset cannot serve stale bytes.
        key: CdnCachePolicy.instance.cacheKeyFor(url),
      );
      final data = await file.readAsBytes();
      return Result.success(data);
    } on SocketException catch (e, stackTrace) {
      AppLogger.error(
        'ImageCache',
        'Network error downloading image $url',
        e,
        stackTrace,
      );
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    } on TimeoutException catch (e, stackTrace) {
      AppLogger.error(
        'ImageCache',
        'Download timed out for $url',
        e,
        stackTrace,
      );
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    } catch (e, stackTrace) {
      AppLogger.error('ImageCache', 'Error downloading image', e, stackTrace);
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Clear memory cache
  void clearMemoryCache() {
    _memoryCache.clear();
    AppLogger.debug('ImageCache', 'Memory cache cleared');
  }

  /// Clear disk cache
  Future<void> clearDiskCache() async {
    if (!_isInitialized) return;
    try {
      await _cacheManager?.emptyCache();
      AppLogger.debug('ImageCache', 'Disk cache cleared');
    } catch (e, st) {
      AppLogger.error('ImageCache', 'Error clearing disk cache', e, st);
    }
  }

  /// Clear all caches
  Future<void> clearAllCaches() async {
    clearMemoryCache();
    await clearDiskCache();
    AppLogger.debug('ImageCache', 'All caches cleared');
  }

  /// Get cache size statistics
  Future<CacheStatistics> getCacheStatistics() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      final memoryCacheSize = _memoryCache.length;
      int diskCacheSize = 0;

      // flutter_cache_manager does not expose a stable public API for listing
      // disk entries across versions, so keep this to the known memory count.

      return CacheStatistics(
        memoryCacheSize: memoryCacheSize,
        diskCacheSize: diskCacheSize,
        totalSize: memoryCacheSize + diskCacheSize,
      );
    } catch (e, st) {
      AppLogger.error('ImageCache', 'Error getting cache statistics', e, st);
      return CacheStatistics(
        memoryCacheSize: 0,
        diskCacheSize: 0,
        totalSize: 0,
      );
    }
  }

  /// Preload image into cache
  Future<Result<void>> preloadImage(String imageUrl) async {
    try {
      await getImage(imageUrl);
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Preload multiple images
  Future<Result<void>> preloadImages(List<String> imageUrls) async {
    try {
      final futures = imageUrls.map((url) => getImage(url));
      await Future.wait(futures);
      AppLogger.debug('ImageCache', 'Preloaded ${imageUrls.length} images');
      return Result.success(null);
    } catch (e, stackTrace) {
      return Result.failure(ErrorHandler.handleException(e, stackTrace));
    }
  }

  /// Remove specific image from cache
  Future<void> removeImage(String imageUrl) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }
      _memoryCache.remove(imageUrl);
      await _cacheManager?.removeFile(imageUrl);
      AppLogger.debug('ImageCache', 'Image removed from cache: $imageUrl');
    } catch (e, st) {
      AppLogger.error('ImageCache', 'Error removing image', e, st);
    }
  }

  /// Get memory cache size
  int getMemoryCacheSize() {
    return _memoryCache.length;
  }

  /// Get memory cache usage percentage
  double getMemoryCacheUsagePercentage() {
    return (_memoryCache.length / maxMemoryCacheSize) * 100;
  }

  /// Get all cached image keys
  List<String> getCachedImageKeys() {
    return _memoryCache.keys.toList();
  }

  /// Cleanup expired memory cache entries
  void cleanupExpiredCache() {
    final now = DateTime.now();
    final expiredKeys = _memoryCache.entries
        .where((entry) => now.isAfter(entry.value.expireAt))
        .map((entry) => entry.key)
        .toList();

    for (final key in expiredKeys) {
      _memoryCache.remove(key);
    }

    if (expiredKeys.isNotEmpty) {
      AppLogger.debug(
        'ImageCache',
        'Cleaned up ${expiredKeys.length} expired cache entries',
      );
    }
  }

  /// Auto cleanup on a timer
  Timer? _cleanupTimer;

  void startAutoCleanup({Duration interval = const Duration(hours: 1)}) {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(interval, (_) {
      if (_isInitialized) cleanupExpiredCache();
    });
    AppLogger.debug(
      'ImageCache',
      'Auto cleanup started (interval: ${interval.inMinutes} min)',
    );
  }

  void stopAutoCleanup() {
    _cleanupTimer?.cancel();
    AppLogger.debug('ImageCache', 'Auto cleanup stopped');
  }

  /// Dispose resources
  Future<void> dispose() async {
    stopAutoCleanup();
    clearMemoryCache();
    _cacheManager = null;
    _isInitialized = false;
    AppLogger.debug('ImageCache', 'Image Cache Manager disposed');
  }
}

/// Cached image model
class CachedImage {
  final Uint8List data;
  final DateTime expireAt;

  CachedImage({required this.data, required this.expireAt});
}

/// Cache statistics
class CacheStatistics {
  final int memoryCacheSize;
  final int diskCacheSize;
  final int totalSize;

  CacheStatistics({
    required this.memoryCacheSize,
    required this.diskCacheSize,
    required this.totalSize,
  });

  @override
  String toString() {
    return 'CacheStatistics(memory: $memoryCacheSize, disk: $diskCacheSize, total: $totalSize)';
  }
}

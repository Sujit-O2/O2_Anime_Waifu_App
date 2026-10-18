import 'dart:collection';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// ASSET-014: Offline availability expectations for media features.
enum MediaOfflineTier {
  /// Must be bundled or cached offline immediately; app fails without it.
  critical,

  /// Can be cached on-demand, fallback to cached version or placeholder offline.
  cachedOffline,

  /// Optional media; degraded UI or disabled feature when offline.
  optional,
}

/// Feature media requirement declaration.
class FeatureMediaRequirement {
  final String featureKey;
  final String assetId;
  final MediaOfflineTier tier;
  final String fallbackStrategy;

  const FeatureMediaRequirement({
    required this.featureKey,
    required this.assetId,
    required this.tier,
    required this.fallbackStrategy,
  });
}

/// Download state for user-visible controls (ASSET-008).
enum MediaDownloadState {
  notStarted,
  downloading,
  completed,
  failed,
  paused,
}

/// Media download tracking item.
class MediaDownloadItem {
  final String assetId;
  final String url;
  final int totalBytes;
  int downloadedBytes;
  MediaDownloadState state;
  String? error;

  MediaDownloadItem({
    required this.assetId,
    required this.url,
    required this.totalBytes,
    this.downloadedBytes = 0,
    this.state = MediaDownloadState.notStarted,
    this.error,
  });

  double get progress => totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
}

/// ASSET-009: Target resize dimensions to avoid decoding oversized images on the UI thread.
class TargetResizeDimension {
  final int targetWidth;
  final int targetHeight;
  final bool shouldResize;

  const TargetResizeDimension({
    required this.targetWidth,
    required this.targetHeight,
    required this.shouldResize,
  });

  /// Computes the downsampled size based on view container dimensions and device pixel ratio.
  static TargetResizeDimension compute({
    required int sourceWidth,
    required int sourceHeight,
    required double displayWidth,
    required double displayHeight,
    double devicePixelRatio = 2.0,
    int maxTextureDimension = 2048,
  }) {
    final neededWidth = (displayWidth * devicePixelRatio).round().clamp(1, maxTextureDimension);
    final neededHeight = (displayHeight * devicePixelRatio).round().clamp(1, maxTextureDimension);

    if (sourceWidth <= neededWidth && sourceHeight <= neededHeight) {
      return TargetResizeDimension(
        targetWidth: sourceWidth,
        targetHeight: sourceHeight,
        shouldResize: false,
      );
    }

    // Scale maintaining aspect ratio
    final double scale = (neededWidth / sourceWidth).clamp(0.01, 1.0);
    final int rw = (sourceWidth * scale).round();
    final int rh = (sourceHeight * scale).round();

    return TargetResizeDimension(
      targetWidth: rw > 0 ? rw : 1,
      targetHeight: rh > 0 ? rh : 1,
      shouldResize: true,
    );
  }
}

/// ASSET-015: Eager vs lazy media access tracking during app startup / navigation.
class MediaLoadAudit {
  static final Set<String> _eagerLoadedAssets = {};
  static bool _isStartupComplete = false;

  static void markStartupComplete() {
    _isStartupComplete = true;
  }

  static void recordAccess(String assetId) {
    if (!_isStartupComplete) {
      _eagerLoadedAssets.add(assetId);
    }
  }

  static Set<String> get eagerLoadedAssetsDuringStartup => Set.unmodifiable(_eagerLoadedAssets);

  @visibleForTesting
  static void reset() {
    _eagerLoadedAssets.clear();
    _isStartupComplete = false;
  }
}

/// ASSET-008, ASSET-009, ASSET-014, ASSET-015: Media Asset Manager
/// Handles cache eviction, size bounds, download controls, downscaling, and offline tiers.
class MediaAssetManager {
  /// Default max cache size: 100 MB
  final int maxCacheBytes;
  int _currentCacheBytes = 0;

  final LinkedHashMap<String, int> _lruEntries = LinkedHashMap();
  final Map<String, MediaDownloadItem> _downloads = {};
  final Map<String, FeatureMediaRequirement> _requirements = {};

  MediaAssetManager({
    this.maxCacheBytes = 100 * 1024 * 1024,
  });

  int get currentCacheBytes => _currentCacheBytes;
  int get cachedItemCount => _lruEntries.length;

  /// Registers offline availability expectations (ASSET-014).
  void registerRequirement(FeatureMediaRequirement requirement) {
    _requirements[requirement.featureKey] = requirement;
  }

  FeatureMediaRequirement? getRequirement(String featureKey) => _requirements[featureKey];

  /// ASSET-008: Records asset cache entry, enforcing LRU eviction if budget is exceeded.
  void recordCached(String assetId, int bytes) {
    MediaLoadAudit.recordAccess(assetId);

    // If exists, subtract previous size
    if (_lruEntries.containsKey(assetId)) {
      _currentCacheBytes -= _lruEntries[assetId]!;
      _lruEntries.remove(assetId);
    }

    _lruEntries[assetId] = bytes;
    _currentCacheBytes += bytes;

    _evictToBudget();
  }

  void _evictToBudget() {
    while (_currentCacheBytes > maxCacheBytes && _lruEntries.isNotEmpty) {
      final oldestKey = _lruEntries.keys.first;
      final oldestBytes = _lruEntries.remove(oldestKey) ?? 0;
      _currentCacheBytes -= oldestBytes;
      AppLogger.info('MediaAssetManager', 'Evicted $oldestKey ($oldestBytes bytes) to meet cache budget.');
    }
  }

  /// Checks if an asset is cached. Touching it updates LRU recency.
  bool isCached(String assetId) {
    if (_lruEntries.containsKey(assetId)) {
      final bytes = _lruEntries.remove(assetId)!;
      _lruEntries[assetId] = bytes; // Move to end of LinkedHashMap (most recent)
      return true;
    }
    return false;
  }

  /// Clears cache.
  void clearCache() {
    _lruEntries.clear();
    _currentCacheBytes = 0;
  }

  // --- Download Controls (ASSET-008) ---

  void enqueueDownload(String assetId, String url, int totalBytes) {
    _downloads[assetId] = MediaDownloadItem(
      assetId: assetId,
      url: url,
      totalBytes: totalBytes,
      state: MediaDownloadState.notStarted,
    );
  }

  void updateDownloadProgress(String assetId, int downloadedBytes) {
    final item = _downloads[assetId];
    if (item != null) {
      item.downloadedBytes = downloadedBytes;
      item.state = MediaDownloadState.downloading;
      if (downloadedBytes >= item.totalBytes && item.totalBytes > 0) {
        item.state = MediaDownloadState.completed;
        recordCached(assetId, item.totalBytes);
      }
    }
  }

  void pauseDownload(String assetId) {
    final item = _downloads[assetId];
    if (item != null && item.state == MediaDownloadState.downloading) {
      item.state = MediaDownloadState.paused;
    }
  }

  void failDownload(String assetId, String error) {
    final item = _downloads[assetId];
    if (item != null) {
      item.state = MediaDownloadState.failed;
      item.error = error;
    }
  }

  MediaDownloadItem? getDownload(String assetId) => _downloads[assetId];

  List<MediaDownloadItem> get allDownloads => _downloads.values.toList();

  /// Preserved stub interface.
  void cacheMedia() {}
}

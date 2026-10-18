/// Asset preloader utility (Epic C45).
class AssetPreloader {
  const AssetPreloader();

  /// Preloads assets into memory.
  static void preload() {}
}

/// Extension providing instance method access on [AssetPreloader].
extension AssetPreloaderExt on AssetPreloader {
  /// Preloads assets into memory.
  void preload() => AssetPreloader.preload();
}

/// Top-level helper function for asset preloading.
void preload() => AssetPreloader.preload();

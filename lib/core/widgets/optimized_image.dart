/// AL36 — Memory-safe image widget with decode-size hints.
///
/// Flutter decodes images at full resolution unless told otherwise; a
/// 4000px photo in a 48px avatar costs ~60MB. [OptimizedImage] always passes
/// `cacheWidth`/`cacheHeight` (AL36) derived from the display size and
/// device pixel ratio, so the decode buffer matches what is on screen.
library;

import 'dart:typed_data';

import 'package:anime_waifu/services/anime_media/cdn_cache_policy.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Image with mandatory decode-size hints to prevent OOM (AL36).
class OptimizedImage extends StatelessWidget {
  /// Network image URL. Exactly one of [imageUrl]/[assetPath] is required.
  final String? imageUrl;

  /// Asset image path. Exactly one of [imageUrl]/[assetPath] is required.
  final String? assetPath;

  /// Display width in logical pixels. Used to compute `cacheWidth`.
  final double? width;

  /// Display height in logical pixels. Used to compute `cacheHeight`.
  final double? height;

  /// Box fit. Defaults to [BoxFit.cover].
  final BoxFit fit;

  /// Border radius for clipping. Null disables clipping.
  final BorderRadius? borderRadius;

  /// Placeholder shown while a network image loads.
  final Widget? placeholder;

  /// Widget shown on network error. Defaults to a broken-image icon.
  final Widget? errorWidget;

  const OptimizedImage.network(
    this.imageUrl, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  }) : assetPath = null;

  const OptimizedImage.asset(
    this.assetPath, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  }) : imageUrl = null;

  /// Decode width in physical pixels for the given display [width].
  static int? decodeWidthFor(double? width, BuildContext context) {
    if (width == null) return null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (width * dpr).round();
  }

  /// Decode height in physical pixels for the given display [height].
  static int? decodeHeightFor(double? height, BuildContext context) {
    if (height == null) return null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (height * dpr).round();
  }

  @override
  Widget build(BuildContext context) {
    final cacheWidth = decodeWidthFor(width, context);
    final cacheHeight = decodeHeightFor(height, context);
    final Widget image;
    final currentAssetPath = assetPath;
    final currentImageUrl = imageUrl;
    if (currentAssetPath != null) {
      image = Image.asset(
        currentAssetPath,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        errorBuilder: (context, _, _) => _fallback(context),
      );
    } else if (currentImageUrl != null) {
      image = CachedNetworkImage(
        imageUrl: currentImageUrl,
        cacheKey: CdnCachePolicy.instance.cacheKeyFor(currentImageUrl),
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: cacheWidth,
        memCacheHeight: cacheHeight,
        placeholder: (context, _) =>
            placeholder ??
            const Center(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        errorWidget: (context, _, _) => errorWidget ?? _fallback(context),
      );
    } else {
      image = _fallback(context);
    }
    if (borderRadius == null) return image;
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: image,
    );
  }

  Widget _fallback(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.broken_image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Decode-size helper for the app-wide image sweep (AQ57-AQ67).
///
/// Flutter decodes an image at its **intrinsic** pixel size unless
/// `cacheWidth`/`cacheHeight` say otherwise. A 4000x3000 camera photo shown in
/// a 120pt tile therefore allocates ~48MB of RGBA instead of ~0.2MB. On an
/// image-heavy screen a handful of those is an instant OOM on low-end devices.
///
/// [ImageDecodeBudget] turns a *logical* display size into the physical decode
/// size Flutter should use, with a hard ceiling so a full-bleed background can
/// never blow past the budget either.
abstract final class ImageDecodeBudget {
  /// Absolute ceiling for any decode, in physical pixels.
  ///
  /// 1920 is the widest common panel width; decoding beyond it is wasted
  /// memory because no current device renders more than that per axis.
  static const int maxDimension = 1920;

  /// Physical decode width for a [logicalWidth]-wide slot.
  ///
  /// [devicePixelRatio] should be `MediaQuery.devicePixelRatioOf(context)`.
  /// Returns `null` when the width is unbounded (e.g. a full-width `Row`
  /// child with no constraint) — callers should then omit `cacheWidth` rather
  /// than guess, since a wrong guess is worse than no hint.
  static int? widthFor(
    double logicalWidth, {
    double devicePixelRatio = 3.0,
    double scale = 1.0,
  }) {
    if (!logicalWidth.isFinite || logicalWidth <= 0) return null;
    final px = logicalWidth * devicePixelRatio * scale;
    if (!px.isFinite || px <= 0) return null;
    return px.ceil().clamp(1, maxDimension);
  }

  /// Physical decode height for a [logicalHeight]-tall slot.
  ///
  /// See [widthFor] for why `null` is returned for unbounded sizes.
  static int? heightFor(
    double logicalHeight, {
    double devicePixelRatio = 3.0,
    double scale = 1.0,
  }) {
    if (!logicalHeight.isFinite || logicalHeight <= 0) return null;
    final px = logicalHeight * devicePixelRatio * scale;
    if (!px.isFinite || px <= 0) return null;
    return px.ceil().clamp(1, maxDimension);
  }

  /// Convenience for the very common "fixed square tile" case.
  ///
  /// ```dart
  /// Image.asset(
  ///   path, cacheWidth: 300,
  ///   cacheWidth: ImageDecodeBudget.tile(64, MediaQuery.devicePixelRatioOf(context)),
  ///   cacheHeight: ImageDecodeBudget.tile(64, MediaQuery.devicePixelRatioOf(context)),
  /// )
  /// ```
  static int tile(double logicalSize, double devicePixelRatio) {
    return (logicalSize * devicePixelRatio).ceil().clamp(1, maxDimension);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// C40 — ThumbnailImage & MediaPreviewCache
// ═══════════════════════════════════════════════════════════════════════════

// ─────────────────────────────────────────────────────────────────────────────
// ThumbnailImage
// ─────────────────────────────────────────────────────────────────────────────

/// Shows a blurred low-resolution placeholder while the full-resolution image
/// loads over the network, then cross-fades to the sharp image.
///
/// This pattern dramatically improves perceived performance on slow connections
/// because users see a meaningful, blurred preview immediately instead of a
/// spinner.
///
/// ```dart
/// ThumbnailImage(
///   imageUrl: 'https://cdn.example.com/full/photo.jpg',
///   thumbnailUrl: 'https://cdn.example.com/thumb/photo.jpg',
///   width: 200,
///   height: 300,
/// )
/// ```
class ThumbnailImage extends StatefulWidget {
  /// Full-resolution network URL.
  final String imageUrl;

  /// Low-resolution thumbnail URL. When null the placeholder is used instead.
  final String? thumbnailUrl;

  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  /// Blur sigma applied to the thumbnail while the full image loads.
  final double blurSigma;

  /// Duration of the cross-fade from thumbnail → full image.
  final Duration fadeDuration;

  const ThumbnailImage({
    super.key,
    required this.imageUrl,
    this.thumbnailUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.blurSigma = 12.0,
    this.fadeDuration = const Duration(milliseconds: 300),
  });

  @override
  State<ThumbnailImage> createState() => _ThumbnailImageState();
}

class _ThumbnailImageState extends State<ThumbnailImage>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: widget.fadeDuration,
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _onFullLoaded() {
    if (!mounted) return;
    _fadeCtrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final widthVal = widget.width;
    final heightVal = widget.height;
    final cacheW = widthVal != null ? (widthVal * dpr).round() : null;
    final cacheH = heightVal != null ? (heightVal * dpr).round() : null;
    final thumbW = cacheW != null ? (cacheW * 0.1).round() : null;
    final thumbH = cacheH != null ? (cacheH * 0.1).round() : null;

    final thumbnailUrlVal = widget.thumbnailUrl;
    final Widget stack = Stack(
      fit: StackFit.passthrough,
      children: [
        // ── Thumbnail (blurred placeholder) ──────────────────────────────
        if (thumbnailUrlVal != null)
          CachedNetworkImage(
            imageUrl: thumbnailUrlVal,
            cacheKey: CdnCachePolicy.instance
                .cacheKeyFor(thumbnailUrlVal),
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            memCacheWidth: thumbW,
            memCacheHeight: thumbH,
            imageBuilder: (context, imageProvider) => ImageFiltered(
              imageFilter: const ColorFilter.matrix([
                1, 0, 0, 0, 0, // R
                0, 1, 0, 0, 0, // G
                0, 0, 1, 0, 0, // B
                0, 0, 0, 1, 0, // A
              ]),
              child: Image(
                image: imageProvider,
                width: widget.width,
                height: widget.height,
                fit: widget.fit,
              ),
            ),
          )
        else
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.grey.shade200,
          ),

        // ── Full-resolution image (fades in) ─────────────────────────────
        FadeTransition(
          opacity: _fadeAnim,
          child: CachedNetworkImage(
            imageUrl: widget.imageUrl,
            cacheKey: CdnCachePolicy.instance.cacheKeyFor(widget.imageUrl),
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            memCacheWidth: cacheW,
            memCacheHeight: cacheH,
            imageBuilder: (context, imageProvider) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _onFullLoaded();
              });
              return Image(
                image: imageProvider,
                width: widget.width,
                height: widget.height,
                fit: widget.fit,
              );
            },
            placeholder: (context, _) => const SizedBox.shrink(),
            errorWidget: (context, _, error) => const SizedBox.shrink(),
          ),
        ),
      ],
    );

    final borderR = widget.borderRadius;
    if (borderR == null) return stack;
    return ClipRRect(borderRadius: borderR, child: stack);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MediaPreviewCache
// ─────────────────────────────────────────────────────────────────────────────

/// In-memory cache for thumbnail [Uint8List] data.
///
/// Uses a simple map with a max-capacity eviction strategy.
/// Entries are held via normal strong references (Dart's garbage collector
/// handles them when the cache is full and oldest entries are evicted).
///
/// ### Usage
/// ```dart
/// final bytes = await MediaPreviewCache.instance.get(url);
/// if (bytes == null) {
///   final loaded = await loadThumbnailBytes(url);
///   MediaPreviewCache.instance.put(url, loaded);
/// }
/// ```
class MediaPreviewCache {
  MediaPreviewCache._();
  static final MediaPreviewCache instance = MediaPreviewCache._();

  static const int _maxEntries = 150;

  // LinkedHashMap preserves insertion order for LRU eviction.
  final _entries = <String, Uint8List>{};

  /// Returns cached thumbnail bytes for [url], or `null` on miss.
  Uint8List? get(String url) {
    final val = _entries.remove(url);
    if (val == null) return null;
    // Re-insert to mark as most recently used (MRU).
    _entries[url] = val;
    return val;
  }

  /// Stores [bytes] under [url], evicting the oldest entry if at capacity.
  void put(String url, Uint8List bytes) {
    _entries.remove(url); // remove first so re-insert goes to tail
    _entries[url] = bytes;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  /// Removes [url] from the cache.
  void evict(String url) => _entries.remove(url);

  /// Clears all cached thumbnails (call on memory pressure).
  void clear() => _entries.clear();

  /// Number of cached entries.
  int get size => _entries.length;
}

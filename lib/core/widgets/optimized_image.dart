/// AL36 — Memory-safe image widget with decode-size hints.
///
/// Flutter decodes images at full resolution unless told otherwise; a
/// 4000px photo in a 48px avatar costs ~60MB. [OptimizedImage] always passes
/// `cacheWidth`/`cacheHeight` (AL36) derived from the display size and
/// device pixel ratio, so the decode buffer matches what is on screen.
library;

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
    if (assetPath != null) {
      image = Image.asset(
        assetPath!,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        errorBuilder: (context, _, __) => _fallback(context),
      );
    } else {
      image = CachedNetworkImage(
        imageUrl: imageUrl!,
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
        errorWidget: (context, _, __) => errorWidget ?? _fallback(context),
      );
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

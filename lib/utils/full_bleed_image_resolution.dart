import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decode enough pixels for a cover-fitted image on the current display.
///
/// [sourceAspectRatio] should match the source image. The default is suitable
/// for the landscape character artwork used throughout the app.
int fullBleedImageCacheWidth(
  BuildContext context, {
  double sourceAspectRatio = 16 / 9,
  double heightFactor = 1,
}) {
  final size = MediaQuery.sizeOf(context);
  final pixelRatio = MediaQuery.devicePixelRatioOf(context);
  final requiredWidth = math.max(
    size.width * pixelRatio,
    size.height * heightFactor * pixelRatio * sourceAspectRatio,
  );
  return requiredWidth.round().clamp(720, 3840).toInt();
}

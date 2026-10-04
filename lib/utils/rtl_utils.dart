// lib/utils/rtl_utils.dart
// AH3 — RTL layout utilities for Arabic/Hebrew support.
//
// Provides helpers for directional padding, mirroring, and detecting RTL
// locale in the current build context.

import 'package:flutter/material.dart';

/// RTL layout utilities.
///
/// Usage:
///   if (RtlUtils.isRtl(context)) { … }
///   padding: RtlUtils.directionalPadding(context, start: 16, end: 8),
abstract class RtlUtils {
  RtlUtils._();

  /// Returns [true] if the current locale is RTL (e.g. Arabic, Hebrew, Farsi).
  static bool isRtl(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl;

  /// Returns a [TextDirection]-aware [EdgeInsetsDirectional].
  ///
  /// Use `start`/`end` instead of `left`/`right` so the padding automatically
  /// flips for RTL locales.
  static EdgeInsetsDirectional directionalPadding(
    BuildContext context, {
    double start = 0,
    double end = 0,
    double top = 0,
    double bottom = 0,
  }) {
    return EdgeInsetsDirectional.fromSTEB(start, top, end, bottom);
  }

  /// Returns a horizontally mirrored version of [transform] for RTL locales.
  ///
  /// Useful for flipping icons that have directional meaning (e.g. arrows,
  /// chevrons).
  static Matrix4 mirrorForRtl(BuildContext context) {
    if (!isRtl(context)) return Matrix4.identity();
    return Matrix4.diagonal3Values(-1, 1, 1)
      ..translate(-1.0, 0.0);
  }

  /// Wraps [child] in a [Directionality] widget forced to RTL.
  ///
  /// Useful for previewing RTL layout in debug builds or for individual
  /// widgets that must always render RTL regardless of locale.
  static Widget forceRtl(Widget child) =>
      Directionality(textDirection: TextDirection.rtl, child: child);

  /// Wraps [child] in a [Directionality] widget forced to LTR.
  static Widget forceLtr(Widget child) =>
      Directionality(textDirection: TextDirection.ltr, child: child);

  /// Returns the correct [CrossAxisAlignment] for the current text direction.
  ///
  /// RTL → [CrossAxisAlignment.end], LTR → [CrossAxisAlignment.start].
  static CrossAxisAlignment startAlignment(BuildContext context) =>
      isRtl(context) ? CrossAxisAlignment.end : CrossAxisAlignment.start;

  /// Returns [MainAxisAlignment.start] for LTR and [MainAxisAlignment.end]
  /// for RTL — useful for aligning row children to the "natural" start edge.
  static MainAxisAlignment mainAxisStart(BuildContext context) =>
      isRtl(context) ? MainAxisAlignment.end : MainAxisAlignment.start;

  /// Returns [TextAlign.left] for LTR and [TextAlign.right] for RTL.
  static TextAlign textAlignStart(BuildContext context) =>
      isRtl(context) ? TextAlign.right : TextAlign.left;

  /// Returns [TextAlign.right] for LTR and [TextAlign.left] for RTL.
  static TextAlign textAlignEnd(BuildContext context) =>
      isRtl(context) ? TextAlign.left : TextAlign.right;
}

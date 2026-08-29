import 'package:flutter/material.dart';

/// #300: responsive breakpoint helpers so screens can adapt to tablets/phones
/// instead of hardcoding pixel sizes. Pair with [ResponsiveBreakpoints] or use
/// [Responsive.of(context).isTablet] directly inside a [LayoutBuilder].
enum ScreenSize { mobile, tablet, desktop }

class Responsive {
  const Responsive._();

  static ScreenSize sizeOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1024) return ScreenSize.desktop;
    if (width >= 600) return ScreenSize.tablet;
    return ScreenSize.mobile;
  }

  static bool isTablet(BuildContext context) =>
      sizeOf(context) != ScreenSize.mobile;

  /// Horizontal page padding that grows on larger screens.
  static double pagePadding(BuildContext context) {
    switch (sizeOf(context)) {
      case ScreenSize.desktop:
        return 48;
      case ScreenSize.tablet:
        return 32;
      case ScreenSize.mobile:
        return 16;
    }
  }

  /// Constrain content width on large screens so it doesn't stretch.
  static double maxContentWidth(BuildContext context) {
    switch (sizeOf(context)) {
      case ScreenSize.desktop:
        return 920;
      case ScreenSize.tablet:
        return 720;
      case ScreenSize.mobile:
        return double.infinity;
    }
  }
}

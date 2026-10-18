/// AM13 — Central UI/behavior constants replacing hardcoded magic numbers.
///
/// Import this instead of scattering literals like `Duration(milliseconds: 300)`,
/// `BorderRadius.circular(18)`, `EdgeInsets.all(16)` across screens.
library;

import 'package:flutter/material.dart';

/// Debounce / throttle timings (AM1).
abstract final class AppDurations {
  static const searchDebounce = Duration(milliseconds: 350);
  static const searchMinQueryLength = 2;
  static const searchTimeout = Duration(seconds: 10);
  static const buttonBusyMin = Duration(milliseconds: 400);
  static const draftSaveDebounce = Duration(milliseconds: 500);
  static const snackShort = Duration(seconds: 2);
}

/// Spacing / padding scale (AM3, AM8).
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double scrollBottomExtra = 24;
  static const double keyboardPaddingExtra = 12;
  static const EdgeInsets screenH = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets listBottom = EdgeInsets.fromLTRB(
    md,
    0,
    md,
    scrollBottomExtra,
  );
}

/// Corner radii.
abstract final class AppRadii {
  static const double sm = 10;
  static const double md = 12;
  static const double lg = 18;
  static const double pill = 20;
}

/// Search / list limits.
abstract final class AppLimits {
  static const int lifeSearchLimit = 20;
  static const int recentLimit = 20;
  static const int maxShareLength = 2000;
  static const int draftMaxChars = 5000;
}

/// Shared animation / opacity values.
abstract final class AppOpacity {
  static const double faint = 0.04;
  static const double subtle = 0.08;
  static const double muted = 0.35;
  static const double half = 0.5;
}

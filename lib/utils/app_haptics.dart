import 'dart:async';

import 'package:flutter/services.dart';

// TODO(#296) Consolidate duplicate AppHaptics vs O2Haptics — consider
// merging into single O2Haptics (lib/utils/o2_haptics.dart) which is
// kIsWeb-aware and has richer patterns (warning, celebration, notification).
// This file re-exports O2Haptics for migration; prefer importing
// 'package:anime_waifu/utils/o2_haptics.dart' directly.
export 'package:anime_waifu/utils/o2_haptics.dart' show O2Haptics;

/// Haptic Feedback Utility
/// Provides consistent haptic patterns across the app
// TODO(#296) Consolidate duplicate — deprecated, prefer O2Haptics from o2_haptics.dart
@Deprecated('Use O2Haptics from package:anime_waifu/utils/o2_haptics.dart')
class AppHaptics {
  /// Light tap feedback - for buttons, chips
  static void light() {
    HapticFeedback.lightImpact();
  }

  /// Medium feedback - for confirmations
  static void medium() {
    HapticFeedback.mediumImpact();
  }

  /// Heavy feedback - for important actions
  static void heavy() {
    HapticFeedback.heavyImpact();
  }

  /// Selection feedback - for toggles, sliders
  static void selection() {
    HapticFeedback.selectionClick();
  }

  /// Success pattern - for completed actions
  static void success() {
    unawaited(HapticFeedback.lightImpact());
    Future.delayed(const Duration(milliseconds: 50), () {
      unawaited(HapticFeedback.mediumImpact());
    });
  }

  /// Error pattern - for failures
  static void error() {
    unawaited(HapticFeedback.heavyImpact());
    Future.delayed(const Duration(milliseconds: 100), () {
      unawaited(HapticFeedback.heavyImpact());
    });
  }

  /// Long press pattern
  static void longPress() {
    unawaited(HapticFeedback.mediumImpact());
    Future.delayed(const Duration(milliseconds: 200), () {
      unawaited(HapticFeedback.lightImpact());
    });
  }
}

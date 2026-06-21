import 'package:flutter/services.dart';

/// Haptic Feedback Utility
/// Provides consistent haptic patterns across the app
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
  static Future<void> success() async {
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 50));
    await HapticFeedback.mediumImpact();
  }

  /// Error pattern - for failures
  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 100));
    await HapticFeedback.heavyImpact();
  }

  /// Long press pattern
  static Future<void> longPress() async {
    await HapticFeedback.mediumImpact();
    await Future.delayed(const Duration(milliseconds: 200));
    await HapticFeedback.lightImpact();
  }
}

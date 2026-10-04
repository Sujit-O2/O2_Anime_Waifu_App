// TODO(#296) Consolidate duplicate AppHaptics vs O2Haptics — this file
// (O2Haptics) is the canonical, kIsWeb-aware implementation. AppHaptics
// (lib/utils/app_haptics.dart) re-exports this and is deprecated.
// Prefer importing O2Haptics directly.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Centralized haptic feedback patterns for O2-WAIFU.
/// Provides consistent, meaningful tactile feedback across the app.
///
/// AL23: every entry point is gated by [HapticGate] — when the user
/// disables haptics in Settings, all of these become no-ops.
///
/// Usage:
/// ```dart
/// O2Haptics.tap();       // Light tap for selections
/// O2Haptics.success();   // Medium impact for confirmations
/// O2Haptics.error();     // Heavy impact for errors
/// O2Haptics.warning();   // Double tap for warnings
/// ```
abstract final class O2Haptics {
  /// Light tap — use for item selections, toggles, tabs
  static void tap() {
    if (kIsWeb) return;
    HapticGate.run(HapticFeedback.selectionClick);
  }

  /// Light impact — use for button presses, menu opens
  static void light() {
    if (kIsWeb) return;
    HapticGate.run(HapticFeedback.lightImpact);
  }

  /// Medium impact — use for confirmations, saves, sends
  static void success() {
    if (kIsWeb) return;
    HapticGate.run(HapticFeedback.mediumImpact);
  }

  /// Heavy impact — use for errors, deletions, critical actions
  static void error() {
    if (kIsWeb) return;
    HapticGate.run(HapticFeedback.heavyImpact);
  }

  /// Double vibration pattern — use for warnings, alerts
  static Future<void> warning() async {
    if (kIsWeb || !HapticGate.enabled) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    await Future.delayed(const Duration(milliseconds: 100));
    HapticGate.run(HapticFeedback.lightImpact);
  }

  /// Triple vibration — use for achievements, milestones
  static Future<void> celebration() async {
    if (kIsWeb || !HapticGate.enabled) return;
    HapticGate.run(HapticFeedback.heavyImpact);
    await Future.delayed(const Duration(milliseconds: 80));
    HapticGate.run(HapticFeedback.mediumImpact);
    await Future.delayed(const Duration(milliseconds: 80));
    HapticGate.run(HapticFeedback.lightImpact);
  }

  /// Notification vibration — use for incoming messages
  static Future<void> notification() async {
    if (kIsWeb || !HapticGate.enabled) return;
    HapticGate.run(HapticFeedback.lightImpact);
    await Future.delayed(const Duration(milliseconds: 150));
    HapticGate.run(HapticFeedback.lightImpact);
  }
}

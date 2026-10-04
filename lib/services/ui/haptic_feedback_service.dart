import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:flutter/services.dart';

/// Legacy haptic entry point. AL23: all triggers honor [HapticGate] —
/// when the user disables haptics, [trigger] is a no-op.
class HapticFeedbackService {
  static final HapticFeedbackService _instance = HapticFeedbackService._();
  factory HapticFeedbackService() => _instance;
  HapticFeedbackService._();

  /// Explicit singleton accessor for #19 — use via locator or .instance
  static HapticFeedbackService get instance => _instance;

  static final Map<String, HapticImpact> _hapticPatterns = {
    'affection': HapticImpact.light,
    'excitement': HapticImpact.medium,
    'sad': HapticImpact.selection,
    'typing': HapticImpact.selection,
    'message': HapticImpact.light,
    'error': HapticImpact.heavy,
    'success': HapticImpact.medium,
  };

  Future<void> trigger(String type) async {
    if (!HapticGate.enabled) return;
    final haptic = _hapticPatterns[type];
    if (haptic == null) return;

    haptic.impact();
  }

  Future<void> affection() => trigger('affection');
  Future<void> excited() => trigger('excitement');
  Future<void> sad() => trigger('sad');
  Future<void> typing() => trigger('typing');
  Future<void> message() => trigger('message');
  Future<void> error() => trigger('error');
  Future<void> success() => trigger('success');
}

enum HapticImpact {
  light,
  medium,
  heavy,
  selection,
}

extension HapticExtensions on HapticImpact {
  void impact() {
    switch (this) {
      case HapticImpact.light:
        HapticFeedback.lightImpact();
      case HapticImpact.medium:
        HapticFeedback.mediumImpact();
      case HapticImpact.heavy:
        HapticFeedback.heavyImpact();
      case HapticImpact.selection:
        HapticFeedback.selectionClick();
    }
  }
}
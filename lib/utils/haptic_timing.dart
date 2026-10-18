/// Haptic timing utility (Epic C47).
class HapticTiming {
  const HapticTiming();

  /// Plays haptic feedback.
  static void playHaptic() {}
}

/// Extension providing instance method access on [HapticTiming].
extension HapticTimingExt on HapticTiming {
  /// Plays haptic feedback.
  void playHaptic() => HapticTiming.playHaptic();
}

/// Top-level helper function for playing haptic feedback.
void playHaptic() => HapticTiming.playHaptic();

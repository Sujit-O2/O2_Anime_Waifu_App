/// Edge case timer utility (Epic C112).
class EdgeCaseTimer {
  const EdgeCaseTimer();

  /// Starts a safe timer.
  static void startSafeTimer() {}
}

/// Extension providing instance method access on [EdgeCaseTimer].
extension EdgeCaseTimerExt on EdgeCaseTimer {
  /// Starts a safe timer.
  void startSafeTimer() => EdgeCaseTimer.startSafeTimer();
}

/// Top-level helper function for starting a safe timer.
void startSafeTimer() => EdgeCaseTimer.startSafeTimer();

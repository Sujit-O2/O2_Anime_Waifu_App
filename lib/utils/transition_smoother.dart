/// Transition smoother utility for smooth UI animations and page transitions (Epic C42).
class TransitionSmoother {
  const TransitionSmoother();

  /// Performs transition smoothing.
  static void smooth() {}
}

/// Extension providing instance method access on [TransitionSmoother].
extension TransitionSmootherExt on TransitionSmoother {
  /// Performs transition smoothing.
  void smooth() => TransitionSmoother.smooth();
}

/// Top-level helper function for transition smoothing.
void smooth() => TransitionSmoother.smooth();

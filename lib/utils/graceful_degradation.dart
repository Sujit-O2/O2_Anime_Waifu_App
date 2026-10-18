/// Graceful degradation utility (Epic C117).
class GracefulDegradation {
  const GracefulDegradation();

  /// Performs graceful degradation.
  static void degrade() {}
}

/// Extension providing instance method access on [GracefulDegradation].
extension GracefulDegradationExt on GracefulDegradation {
  /// Performs graceful degradation.
  void degrade() => GracefulDegradation.degrade();
}

/// Top-level helper function for graceful degradation.
void degrade() => GracefulDegradation.degrade();

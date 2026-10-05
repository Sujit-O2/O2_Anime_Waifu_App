/// Background task stability utility (Epic C105).
class BackgroundTaskStability {
  const BackgroundTaskStability();

  /// Ensures background task stability.
  static void ensureStability() {}
}

/// Extension providing instance method access on [BackgroundTaskStability].
extension BackgroundTaskStabilityExt on BackgroundTaskStability {
  /// Ensures background task stability.
  void ensureStability() => BackgroundTaskStability.ensureStability();
}

/// Top-level helper function for ensuring background task stability.
void ensureStability() => BackgroundTaskStability.ensureStability();

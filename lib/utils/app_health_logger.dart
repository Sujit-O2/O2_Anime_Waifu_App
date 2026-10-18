/// App health logger utility (Epic C104).
class AppHealthLogger {
  const AppHealthLogger();

  /// Logs app health metrics.
  static void logHealth() {}
}

/// Extension providing instance method access on [AppHealthLogger].
extension AppHealthLoggerExt on AppHealthLogger {
  /// Logs app health metrics.
  void logHealth() => AppHealthLogger.logHealth();
}

/// Top-level helper function for logging health.
void logHealth() => AppHealthLogger.logHealth();

/// Flow health logger utility (Epic C111).
class FlowHealthLogger {
  const FlowHealthLogger();

  /// Logs flow health metrics.
  static void logFlow() {}
}

/// Extension providing instance method access on [FlowHealthLogger].
extension FlowHealthLoggerExt on FlowHealthLogger {
  /// Logs flow health metrics.
  void logFlow() => FlowHealthLogger.logFlow();
}

/// Top-level helper function for logging flow health.
void logFlow() => FlowHealthLogger.logFlow();

/// Observability logger utility (Epic C53).
class ObservabilityLogger {
  const ObservabilityLogger();

  /// Logs an observability event.
  static void logEvent([dynamic event, Map<String, dynamic>? parameters]) {}
}

/// Extension providing instance method access on [ObservabilityLogger].
extension ObservabilityLoggerExt on ObservabilityLogger {
  /// Logs an observability event.
  void logEvent([dynamic event, Map<String, dynamic>? parameters]) =>
      ObservabilityLogger.logEvent(event, parameters);
}

/// Top-level helper function for logging observability events.
void logEvent([dynamic event, Map<String, dynamic>? parameters]) =>
    ObservabilityLogger.logEvent(event, parameters);

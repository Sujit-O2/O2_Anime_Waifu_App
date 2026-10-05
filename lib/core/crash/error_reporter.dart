/// Error reporter for crash handling and diagnostics.
class ErrorReporter {
  const ErrorReporter();

  static const ErrorReporter instance = ErrorReporter();

  /// Basic empty error reporting method.
  void reportError([
    Object? error,
    StackTrace? stackTrace,
  ]) {
    // Basic empty error reporting method
  }
}

/// Top-level helper function for reporting errors.
void reportError([
  Object? error,
  StackTrace? stackTrace,
]) {
  ErrorReporter.instance.reportError(error, stackTrace);
}

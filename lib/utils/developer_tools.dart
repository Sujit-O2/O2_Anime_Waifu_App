/// Developer tools utility (Epic C95).
class DeveloperTools {
  const DeveloperTools();

  /// Enables developer tracing.
  static void enableTracing() {}
}

/// Extension providing instance method access on [DeveloperTools].
extension DeveloperToolsExt on DeveloperTools {
  /// Enables developer tracing.
  void enableTracing() => DeveloperTools.enableTracing();
}

/// Top-level helper function for enabling tracing.
void enableTracing() => DeveloperTools.enableTracing();

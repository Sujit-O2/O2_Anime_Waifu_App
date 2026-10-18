/// Resource cleanup utility (Epic C44).
class ResourceCleanup {
  const ResourceCleanup();

  /// Performs cleanup of allocated resources.
  static void cleanup() {}
}

/// Extension providing instance method access on [ResourceCleanup].
extension ResourceCleanupExt on ResourceCleanup {
  /// Performs cleanup of allocated resources.
  void cleanup() => ResourceCleanup.cleanup();
}

/// Top-level helper function for resource cleanup.
void cleanup() => ResourceCleanup.cleanup();

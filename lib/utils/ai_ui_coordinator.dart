/// AI UI coordinator utility (Epic C57).
class AiUiCoordinator {
  const AiUiCoordinator();

  /// Synchronizes AI and UI state.
  static void syncState() {}
}

/// Extension providing instance method access on [AiUiCoordinator].
extension AiUiCoordinatorExt on AiUiCoordinator {
  /// Synchronizes AI and UI state.
  void syncState() => AiUiCoordinator.syncState();
}

/// Top-level helper function for syncing state.
void syncState() => AiUiCoordinator.syncState();

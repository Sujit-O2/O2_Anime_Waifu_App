/// Service handling launcher quick actions and dynamic app shortcuts.
/// Groundwork for Epic P18.
class QuickActionsService {
  QuickActionsService._();
  static final QuickActionsService instance = QuickActionsService._();

  factory QuickActionsService() => instance;

  /// Registers launcher shortcuts / quick actions for the app.
  Future<void> registerShortcuts() async {}
}

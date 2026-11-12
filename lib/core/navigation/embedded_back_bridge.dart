/// Coordinates back handling when [ChatHomePage] is embedded as a launcher
/// tab (IndexedStack) instead of being its own route.
///
/// [LauncherShell] registers nothing here; the shell *asks* the embedded chat
/// whether it consumed the back press (internal drawer/tab navigation) before
/// the shell switches tabs or arms the exit gate. The chat page registers its
/// handler while embedded so its own [PopScope] can skip
/// `SystemNavigator.pop()` and leave app-level back to the shell.
class EmbeddedBackBridge {
  EmbeddedBackBridge._();

  static bool Function()? _handler;

  static void register(bool Function() handler) {
    _handler = handler;
  }

  static void unregister(bool Function() handler) {
    if (_handler == handler) {
      _handler = null;
    }
  }

  /// Returns `true` when the embedded chat consumed the back press.
  static bool handleBack() {
    final handler = _handler;
    if (handler == null) return false;
    return handler();
  }
}

import 'dart:async';

/// Serializes permission requests across the whole app.
///
/// `permission_handler` throws
/// `PlatformException(PermissionHandler.PermissionManager, "A request for
/// permissions is already running…")` when two requests overlap. Several
/// launcher widgets (activity rings, calendar, notifications) plus the chat
/// page ask for permissions during startup, which reliably collided.
class PermissionRequestQueue {
  PermissionRequestQueue._();

  static Future<void> _tail = Future<void>.value();

  /// Runs [request] after every previously queued request finished.
  /// A failing request never blocks the queue.
  static Future<T> run<T>(Future<T> Function() request) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await request());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }
}

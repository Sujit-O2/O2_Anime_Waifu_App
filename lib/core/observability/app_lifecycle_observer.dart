import 'package:flutter/widgets.dart';

/// Observes application lifecycle state changes for observability.
class AppLifecycleObserver extends WidgetsBindingObserver {
  /// Basic empty method for logging lifecycle events.
  void logLifecycle() {}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    logLifecycle();
  }
}

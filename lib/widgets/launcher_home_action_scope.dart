import 'package:flutter/widgets.dart';

/// Exposes the launcher's Home tab action to the chat header.
class LauncherHomeActionScope extends InheritedWidget {
  final VoidCallback onHome;

  const LauncherHomeActionScope({
    super.key,
    required this.onHome,
    required super.child,
  });

  static LauncherHomeActionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LauncherHomeActionScope>();

  @override
  bool updateShouldNotify(LauncherHomeActionScope oldWidget) =>
      onHome != oldWidget.onHome;
}

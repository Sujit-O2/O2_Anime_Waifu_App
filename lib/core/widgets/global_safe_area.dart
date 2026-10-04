/// AL8 — Global SafeArea wrapper.
///
/// [GlobalSafeArea] is applied in `MaterialApp.builder` (see `main.dart`)
/// so no route can render behind notches / status bars / display cutouts.
/// Screens that manage their own insets (immersive readers, splash) opt out
/// with [GlobalSafeAreaScope.bypass].
library;

import 'package:flutter/material.dart';

/// Global notch/cutout guard applied above the Navigator (AL8).
class GlobalSafeArea extends StatelessWidget {
  /// The app content below the safe-area padding.
  final Widget child;

  /// Whether to inset the top (status bar / notch). Always true by default.
  final bool top;

  /// Whether to inset the bottom (gesture bar). False by default because
  /// bottom navs / sheets manage their own insets; set true for plain pages.
  final bool bottom;

  const GlobalSafeArea({
    super.key,
    required this.child,
    this.top = true,
    this.bottom = false,
  });

  @override
  Widget build(BuildContext context) {
    if (GlobalSafeAreaScope.bypassOf(context)) return child;
    return SafeArea(
      top: top,
      bottom: bottom,
      left: true,
      right: true,
      minimum: const EdgeInsets.symmetric(horizontal: 0),
      child: child,
    );
  }
}

/// Opt-out flag for immersive routes that handle insets themselves (AL8).
///
/// Wrap an immersive page to bypass the global [GlobalSafeArea]:
/// ```dart
/// GlobalSafeAreaScope(bypass: true, child: MyImmersivePage())
/// ```
class GlobalSafeAreaScope extends InheritedWidget {
  /// Whether the subtree skips the global safe area.
  final bool bypass;

  const GlobalSafeAreaScope({
    super.key,
    this.bypass = true,
    required super.child,
  });

  /// Returns true when an ancestor opts out of the global safe area.
  static bool bypassOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<GlobalSafeAreaScope>()
            ?.bypass ??
        false;
  }

  @override
  bool updateShouldNotify(GlobalSafeAreaScope oldWidget) =>
      oldWidget.bypass != bypass;
}

library;

import 'package:flutter/foundation.dart';

import 'package:anime_waifu/utils/app_logger.dart';

/// AL21 — Consistent state-management policy + safe base classes.
///
/// Policy: `Provider` + `ChangeNotifier` for app state; `setState` only for
/// purely local ephemeral UI (text-field focus, animations, hover). Screens
/// read with `context.watch`/`Selector` and never mix a second pattern
/// (no ad-hoc `ValueNotifier` + `setState` hybrids for the same data).
///
/// * [SafeChangeNotifier]: [ChangeNotifier] that ignores [notifyListeners]
///   after dispose (kills the #1 setState-after-dispose crash class).
/// * Prefer `Selector<A, B>` over `Consumer<A>` when a widget needs one
///   slice of a model (AL9) — rebuilds drop from O(subtree) to O(widget).

/// [ChangeNotifier] that tolerates post-dispose notification (AL21).
///
/// Providers owned by routes are often notified during async teardown;
/// instead of throwing, the notification is dropped and logged in debug.
abstract class SafeChangeNotifier extends ChangeNotifier {
  bool _disposed = false;

  /// Whether [dispose] has run.
  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (_disposed) {
      assert(() {
        AppLogger.debug(
          'Console',
          'SafeChangeNotifier: notify after dispose ignored',
        );
        return true;
      }());
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

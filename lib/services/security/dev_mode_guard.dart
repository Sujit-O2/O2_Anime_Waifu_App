import 'package:flutter/foundation.dart';

/// AO32/AO33 — Dev-mode / arbitrary-eval guards.
///
/// * AO32: the "Dev Mode" text editor must NEVER be evaluated
///   (`dart:mirrors`, JS eval bridges, dynamic `Function(...)` compile).
///   [DevModeGuard.allowEval] is the single choke-point and always false.
/// * AO33: dev menus/pages are stripped in release via [isDevEnabled]
///   (`kReleaseMode` guard). Representative wiring: `app_router.dart`
///   returns a "not available" page for `/waifu-dev-mode` in release.
abstract final class DevModeGuard {
  /// AO32 — arbitrary code evaluation is never permitted on-device.
  static bool get allowEval => false;

  static void ensureNoEval() {
    if (allowEval) {
      throw StateError('AO32: runtime code evaluation is disabled');
    }
  }

  /// AO33 — dev UI only in debug/profile builds, never release.
  static bool get isDevEnabled => !kReleaseMode;

  /// Route guard: returns true when [routeName] may be served.
  static bool canServeRoute(String routeName) {
    const devRoutes = <String>{'/waifu-dev-mode', '/dev-config', '/dev-panel'};
    if (devRoutes.contains(routeName) && !isDevEnabled) return false;
    return true;
  }
}

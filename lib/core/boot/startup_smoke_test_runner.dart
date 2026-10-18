import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// BOOT-008: Startup smoke test simulation conditions.
enum StartupSmokeCondition {
  missingPermissions,
  offlineMode,
  expiredAuth,
}

/// Result of evaluating a startup condition.
class StartupSmokeResult {
  final StartupSmokeCondition condition;
  final bool passed;
  final String message;
  final Duration elapsed;

  const StartupSmokeResult({
    required this.condition,
    required this.passed,
    required this.message,
    required this.elapsed,
  });
}

/// Smoke test runner validating graceful degradation across difficult startup conditions.
class StartupSmokeTestRunner {
  /// Simulates startup when permissions (microphone, storage, notifications) are denied.
  static Future<StartupSmokeResult> checkMissingPermissions({
    required Future<void> Function() initAction,
  }) async {
    final sw = Stopwatch()..start();
    try {
      await initAction();
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.missingPermissions,
        passed: true,
        message: 'Startup succeeded gracefully with permissions denied.',
        elapsed: sw.elapsed,
      );
    } catch (e) {
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.missingPermissions,
        passed: false,
        message: 'Startup crashed on missing permissions: $e',
        elapsed: sw.elapsed,
      );
    }
  }

  /// Simulates startup in strict offline mode (no network connectivity).
  static Future<StartupSmokeResult> checkOfflineStartup({
    required Future<void> Function() initAction,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final sw = Stopwatch()..start();
    try {
      await initAction().timeout(timeout);
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.offlineMode,
        passed: true,
        message: 'Startup resolved offline from local cache within budget.',
        elapsed: sw.elapsed,
      );
    } on TimeoutException {
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.offlineMode,
        passed: false,
        message: 'Startup hung offline, exceeding timeout of ${timeout.inSeconds}s.',
        elapsed: sw.elapsed,
      );
    } catch (e) {
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.offlineMode,
        passed: false,
        message: 'Startup failed offline: $e',
        elapsed: sw.elapsed,
      );
    }
  }

  /// Simulates startup when authentication token is expired.
  static Future<StartupSmokeResult> checkExpiredAuth({
    required Future<void> Function() initAction,
    required bool Function() isGuestOrLoggedOut,
  }) async {
    final sw = Stopwatch()..start();
    try {
      await initAction();
      sw.stop();
      final redirectedSafely = isGuestOrLoggedOut();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.expiredAuth,
        passed: redirectedSafely,
        message: redirectedSafely
            ? 'Expired auth token handled cleanly; transitioned to guest/login.'
            : 'Expired auth token not cleared; left in invalid auth state.',
        elapsed: sw.elapsed,
      );
    } catch (e) {
      sw.stop();
      return StartupSmokeResult(
        condition: StartupSmokeCondition.expiredAuth,
        passed: false,
        message: 'Startup crashed on expired auth: $e',
        elapsed: sw.elapsed,
      );
    }
  }
}

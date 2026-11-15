// C70 — Android platform hardening.
//
// Detects rooted devices, debuggable builds, and emulators so the app can
// degrade gracefully (log + warn) rather than silently running on a
// compromised environment.

library;

import 'dart:io' show File, Platform;

import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'AndroidHardening';
const MethodChannel _channel = MethodChannel('anime_waifu/platform_info');

// ---------------------------------------------------------------------------
// AndroidThreatLevel
// ---------------------------------------------------------------------------

/// Ordered threat tiers — higher ordinal = greater risk.
enum AndroidThreatLevel {
  none,
  debugBuild,
  emulator,
  rooted,
}

// ---------------------------------------------------------------------------
// AndroidHardening
// ---------------------------------------------------------------------------

/// C70 — Static helpers to assess the Android runtime environment.
///
/// All methods are safe to call on non-Android platforms; they return
/// conservative false / [AndroidThreatLevel.none] when not on Android.
class AndroidHardening {
  AndroidHardening._();

  // ─── Individual checks ───────────────────────────────────────────────────

  /// Returns `true` when the device shows root indicators.
  ///
  /// Checks:
  ///  • The `su` binary in common locations.
  ///  • The `test-keys` tag in the build fingerprint (via platform channel).
  static Future<bool> isRooted() async {
    if (kIsWeb || !_isAndroid()) return false;

    // 1. su binary in common root paths.
    const suPaths = <String>[
      '/system/bin/su',
      '/system/xbin/su',
      '/sbin/su',
      '/su/bin/su',
      '/data/local/xbin/su',
      '/data/local/bin/su',
      '/data/local/su',
    ];
    for (final path in suPaths) {
      try {
        if (File(path).existsSync()) {
          AppLogger.warn(_tag, 'Root indicator: su binary found at $path');
          return true;
        }
      } catch (e) {
        // Denied access means path is protected — not necessarily rooted.
      }
    }

    // 2. test-keys build fingerprint (platform channel).
    try {
      final fingerprint =
          await _channel.invokeMethod<String>('getBuildFingerprint');
      if (fingerprint != null && fingerprint.contains('test-keys')) {
        AppLogger.warn(_tag, 'Root indicator: test-keys build fingerprint');
        return true;
      }
    } on Exception catch (e) {
      AppLogger.debug(_tag, 'getBuildFingerprint unavailable: $e');
    }

    return false;
  }

  /// Returns `true` when the build is debuggable.
  ///
  /// [kDebugMode] in Flutter directly reflects the Dart / Android debug
  /// build mode.
  static bool isDebuggable() => kDebugMode;

  /// Returns `true` when the app is running on an emulator.
  ///
  /// Checks the hardware build fingerprint for known emulator identifiers.
  static Future<bool> isEmulator() async {
    if (kIsWeb || !_isAndroid()) return false;

    try {
      final fingerprint =
          await _channel.invokeMethod<String>('getBuildFingerprint');
      if (fingerprint != null) {
        final lower = fingerprint.toLowerCase();
        if (lower.contains('generic') ||
            lower.contains('unknown') ||
            lower.contains('emulator') ||
            lower.contains('sdk_gphone') ||
            lower.contains('vbox') ||
            lower.contains('ranchu')) {
          AppLogger.debug(_tag, 'Emulator fingerprint: $fingerprint');
          return true;
        }
      }
    } on Exception catch (e) {
      AppLogger.debug(_tag, 'getBuildFingerprint unavailable: $e');
    }

    return false;
  }

  /// Returns `true` when the given [level] indicates a sensitive feature
  /// should be blocked.
  ///
  /// Policy:
  ///  • [AndroidThreatLevel.rooted]     → always block.
  ///  • [AndroidThreatLevel.emulator]   → block in release only.
  ///  • [AndroidThreatLevel.debugBuild] → allow (normal dev workflow).
  ///  • [AndroidThreatLevel.none]       → always allow.
  static bool shouldBlockFeature(AndroidThreatLevel level) {
    switch (level) {
      case AndroidThreatLevel.rooted:
        return true;
      case AndroidThreatLevel.emulator:
        return !kDebugMode; // block only in release
      case AndroidThreatLevel.debugBuild:
      case AndroidThreatLevel.none:
        return false;
    }
  }

  // ─── Composite assessment ────────────────────────────────────────────────

  /// Assesses the environment and returns the highest [AndroidThreatLevel].
  ///
  /// Logs via [AppLogger] and records a Crashlytics non-fatal event in
  /// release builds so the security team has observability.
  static Future<AndroidThreatLevel> assessThreat() async {
    var level = AndroidThreatLevel.none;

    if (isDebuggable()) {
      level = AndroidThreatLevel.debugBuild;
    }

    if (await isEmulator()) {
      if (level.index < AndroidThreatLevel.emulator.index) {
        level = AndroidThreatLevel.emulator;
      }
    }

    if (await isRooted()) {
      level = AndroidThreatLevel.rooted;
    }

    AppLogger.info(_tag, 'Threat assessment: ${level.name}');

    if (!kDebugMode && level != AndroidThreatLevel.none) {
      try {
        await CrashlyticsReporter.recordError(
          'AndroidHardening: threat level = ${level.name}',
          null,
          reason: 'Security threat assessment',
          fatal: false,
        );
      } catch (e) {
        AppLogger.debug(_tag, 'Crashlytics recordError skipped: $e');
      }
    }

    return level;
  }

  // ─── Helper ──────────────────────────────────────────────────────────────

  static bool _isAndroid() {
    try {
      return Platform.isAndroid;
    } catch (e) {
      return false;
    }
  }
}

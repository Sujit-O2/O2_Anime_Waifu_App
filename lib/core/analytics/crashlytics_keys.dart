/// AL39 — Crashlytics custom keys for debugging (`current_persona`,
/// `offline_mode_active`, …).
///
/// Set once at boot and updated on persona/offline changes so every crash
/// report carries the context needed to reproduce it. All calls are
/// best-effort: Crashlytics failures never crash the app (AL20).
library;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// Crashlytics context keys (AL39).
abstract final class CrashlyticsKeys {
  /// Persona id active when the crash happened (e.g. `zero_two`).
  static const String currentPersona = 'current_persona';

  /// Whether the app was in offline mode (`true`/`false` string).
  static const String offlineModeActive = 'offline_mode_active';

  /// App theme mode name at crash time.
  static const String themeMode = 'theme_mode';

  /// Sets the core debugging keys in one best-effort call (AL39).
  static Future<void> setAppContext({
    required String personaId,
    required bool offlineMode,
    String? themeModeName,
  }) async {
    try {
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCustomKey(currentPersona, personaId);
      await crashlytics.setCustomKey(
          offlineModeActive, offlineMode.toString());
      if (themeModeName != null) {
        await crashlytics.setCustomKey(themeMode, themeModeName);
      }
      if (kDebugMode) {
        AppLogger.debug('CrashlyticsKeys',
            'context set: $personaId offline=$offlineMode');
      }
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('CrashlyticsKeys', 'setAppContext failed: $e\n$st');
      }
    }
  }

  /// Updates a single key without touching the others (AL39).
  static Future<void> setKey(String key, String value) async {
    try {
      await // TODO(Architecture): Migrate FirebaseCrashlytics.instance to DI
FirebaseCrashlytics.instance.setCustomKey(key, value);
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('CrashlyticsKeys', 'setKey($key) failed: $e\n$st');
      }
    }
  }
}

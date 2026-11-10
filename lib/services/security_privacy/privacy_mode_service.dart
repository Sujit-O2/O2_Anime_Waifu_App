import 'package:flutter/foundation.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/security/privacy_guard.dart';

/// FEAT-SEC-002 — Zero-Telemetry Local Privacy Mode.
///
/// One persisted switch that, while enabled, puts the app in local-only
/// mode: Crashlytics collection is forced off and Firestore/cloud sync
/// entry points (`FirestoreService`) are gated behind
/// [PrivacyModeService.shouldUseNetwork].
///
/// Scope / documented limits:
/// * Firebase SDK initialisation (`Firebase.initializeApp` in `main.dart`)
///   still runs — some SDKs throw if used uninitialised — but no telemetry
///   is *collected* while the mode is on.
/// * Direct `FirebaseFirestore.instance` / `FirebaseAuth` call sites outside
///   `FirestoreService` (e.g. one query in `chat_home_page.dart`) are NOT
///   gated; they are not telemetry/sync entry points owned by this service.
///   Grep for `FirebaseFirestore.instance` to find them.
/// * User-initiated network actions (AI chat, image generation) are not
///   blocked — the mode stops *telemetry and background cloud sync*, not
///   features the user explicitly invokes.
abstract final class PrivacyModePolicy {
  /// Network-backed sync/telemetry may run only when the mode is off.
  static bool shouldUseNetwork({required bool enabled}) => !enabled;

  /// Crashlytics may collect only when the mode is off AND consent holds.
  static bool shouldCollectCrashlytics({
    required bool enabled,
    required bool consentGiven,
  }) =>
      !enabled && consentGiven;
}

class PrivacyModeService extends ChangeNotifier {
  PrivacyModeService._();
  static final PrivacyModeService instance = PrivacyModeService._();

  /// A test seam mirroring `AppLockService.authenticatorOverride`: when set,
  /// [setEnabled] skips the Crashlytics side-effect so unit tests never
  /// touch Firebase.
  Future<void> Function(bool enabled)? crashlyticsOverride;

  bool get isEnabled => PrefsCache.getBool(PrefsKeys.zeroTelemetryMode) ?? false;

  /// The single gate other services check before network/cloud work.
  bool shouldUseNetwork() => PrivacyModePolicy.shouldUseNetwork(enabled: isEnabled);

  /// Load persisted state at boot and apply the Crashlytics side-effect.
  /// Safe to call before `PrefsCache` is ready (defaults to off).
  Future<void> init() async {
    if (isEnabled) await _applyCrashlytics();
  }

  Future<void> setEnabled(bool enabled) async {
    await PrefsCache.setBool(PrefsKeys.zeroTelemetryMode, enabled);
    await _applyCrashlytics();
    notifyListeners();
  }

  Future<void> _applyCrashlytics() async {
    final allowed = PrivacyModePolicy.shouldCollectCrashlytics(
      enabled: isEnabled,
      consentGiven: PrivacyGuard.instance.isConsentGiven(
        PrivacyFeature.crashReporting,
      ),
    );
    final override = crashlyticsOverride;
    if (override != null) {
      await override(allowed);
      return;
    }
    // CrashlyticsReporter also ANDs with PrivacyGuard consent, so passing
    // false here unconditionally disables collection in zero-telemetry mode.
    await CrashlyticsReporter.setCollectionEnabled(allowed);
  }
}

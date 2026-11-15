import 'dart:collection';

import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Consent-aware boundary for all Crashlytics writes.
abstract final class CrashlyticsReporter {
  static final Set<String> _activeFingerprints = <String>{};
  static final LinkedHashSet<String> _reportedFatalFingerprints =
      LinkedHashSet<String>();

  static Future<void> setCollectionEnabled(bool enabled) async {
    // FEAT-SEC-002: zero-telemetry mode wins over any caller/consent.
    final allowed =
        enabled &&
        !PrivacyModeService.instance.isEnabled &&
        PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting);
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        allowed,
      );
    } catch (e) {
      // Diagnostics must never create a second error-reporting failure.
    }
  }

  static Future<void> recordError(
    Object error,
    StackTrace? stack, {
    required String reason,
    required bool fatal,
  }) async {
    // FEAT-SEC-002: never emit telemetry records in zero-telemetry mode.
    if (PrivacyModeService.instance.isEnabled) return;
    if (!PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting)) {
      return;
    }

    final safeReason = error.runtimeType.toString();
    final safeStack = stack == null
        ? null
        : StackTrace.fromString(SecureLog.redact(stack.toString()));
    final fingerprint = <String>[
      error.runtimeType.toString(),
      safeReason,
      ...?safeStack?.toString().split('\n').take(3),
    ].join('|');
    if (_activeFingerprints.contains(fingerprint)) return;
    if (fatal && _reportedFatalFingerprints.contains(fingerprint)) return;
    _activeFingerprints.add(fingerprint);
    if (fatal) {
      _reportedFatalFingerprints.add(fingerprint);
      if (_reportedFatalFingerprints.length > 200) {
        _reportedFatalFingerprints.remove(_reportedFatalFingerprints.first);
      }
    }
    try {
      await FirebaseCrashlytics.instance.recordError(
        StateError('Redacted diagnostic: ${error.runtimeType}'),
        safeStack,
        reason: safeReason,
        fatal: fatal,
      );
    } catch (e) {
      // Do not report a telemetry failure through the same telemetry channel.
    } finally {
      _activeFingerprints.remove(fingerprint);
    }
  }

  static Future<void> setCustomKey(String key, Object value) async {
    const allowedKeys = <String>{
      'current_persona',
      'offline_mode_active',
      'theme_mode',
      'app_version',
    };
    if (!allowedKeys.contains(key) ||
        PrivacyModeService.instance.isEnabled ||
        !PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting)) {
      return;
    }
    try {
      await FirebaseCrashlytics.instance.setCustomKey(
        key,
        SecureLog.redact(value.toString()),
      );
    } catch (e) {
      // Custom context is best-effort and must not recurse into diagnostics.
    }
  }
}
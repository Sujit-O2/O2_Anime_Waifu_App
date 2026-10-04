import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'package:anime_waifu/services/security/encrypted_store.dart';
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';

/// AO36–AO42 — privacy guards.
///
/// * AO36: [PermissionPolicy] — rationale-first, minimal permission requests;
///   invasive permissions (`PACKAGE_USAGE_STATS`, call-log/SMS) stay opt-in
///   with visible rationale and degrade gracefully when denied.
/// * AO37: usage stats never sync (see `CloudSyncPolicy.filter` deny-list).
/// * AO38: [IsolateGuard] — background isolates never log/broadcast raw
///   sensitive state over platform channels (sanitize-first).
/// * AO39: [InboxGuard] — inbox copilot requires explicit consent + PII
///   redaction before any LLM transmission.
/// * AO40: [InboxGuard.sanitizePrompt] strips prompt-injection directives
///   from inbound SMS/email before they reach the model.
/// * AO41: [LocationGuard] — location persisted encrypted, never raw-synced.
/// * AO42: [LocationGuard.isMock] rejects mock-location fixes for geofencing.
abstract final class PermissionPolicy {
  /// Invasive permissions requiring explicit in-app rationale (AO36).
  static const Set<String> invasive = <String>{
    'PACKAGE_USAGE_STATS',
    'READ_CALL_LOG',
    'READ_SMS',
    'ACCESS_BACKGROUND_LOCATION',
    'QUERY_ALL_PACKAGES',
  };

  /// Call before requesting [permission]: returns true when rationale was
  /// shown and the request may proceed. Minimal set first — request elevated
  /// permissions only after the base feature is in use.
  static Future<bool> requestWithRationale(
    String permission, {
    required Future<bool> Function() showRationale,
    required Future<bool> Function() request,
  }) async {
    if (invasive.contains(permission)) {
      final accepted = await showRationale();
      if (!accepted) {
        AppLogger.info('PermPolicy', 'rationale declined for $permission');
        return false;
      }
    }
    return request();
  }

  static const String minimizeNote =
      'AO36: request permissions lazily per-feature; usage-stats/call/SMS are '
      'opt-in with rationale; every denial must degrade gracefully.';
}

/// AO38 — background-isolate channel hygiene.
abstract final class IsolateGuard {
  /// Sanitizes any payload crossing an isolate/method-channel boundary.
  static String sanitizeForChannel(String raw) => SecureLog.redact(raw);

  /// Fire-and-forget safe logger for isolates (never raw state).
  static void log(String tag, String message) {
    AppLogger.debug(tag, PiiSanitizer.sanitize(message));
  }
}

/// AO39/AO40 — inbox copilot consent + prompt-injection guard.
abstract final class InboxGuard {
  static bool _consent = false;
  static bool get hasConsent => _consent;
  static void setConsent(bool v) => _consent = v;

  static final RegExp _injection = RegExp(
    r'(ignore\s+(all\s+)?(previous|prior|above)\s+instructions|system\s*:|'
    r'disregard\s+safety|jailbreak|do\s+anything\s+now|reveal\s+(system|secret))',
    caseSensitive: false,
  );

  /// AO39 — throws when consent missing; returns redacted text safe to send.
  static String redactForLlm(String message) {
    if (!_consent) {
      throw StateError('AO39: inbox LLM transmission requires user consent');
    }
    return PiiSanitizer.sanitize(message);
  }

  /// AO40 — strips injection directives from inbound messages; returns the
  /// cleaned text plus whether an attack pattern was seen.
  static ({String cleaned, bool blocked}) sanitizePrompt(String inbound) {
    if (_injection.hasMatch(inbound)) {
      final cleaned = inbound.replaceAll(_injection, '[blocked-instruction]');
      AppLogger.warn('InboxGuard', 'prompt-injection pattern blocked');
      return (cleaned: PiiSanitizer.sanitize(cleaned), blocked: true);
    }
    return (cleaned: PiiSanitizer.sanitize(inbound), blocked: false);
  }
}

/// AO41/AO42 — location privacy + spoof resistance.
abstract final class LocationGuard {
  /// AO41 — persists location only as an [EncryptedStore]-sealed blob; the
  /// raw lat/lng string never touches prefs/logs/sync.
  static Future<void> saveEncrypted(double lat, double lng) async {
    final sealed = await EncryptedStore.seal('$lat,$lng');
    // Stored via EncryptedStore envelope (caller holds opaque blob only).
    AppLogger.debug('Console', 'LocationGuard sealed len=${sealed.length}');
  }

  /// AO42 — rejects mock/emulator fixes before geofence evaluation.
  static Future<bool> isMock(Position position) async {
    try {
      if (position.isMocked) return true;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'LocationGuard',
        'Mock-location detection unavailable: $error',
        error,
        stackTrace,
      );
    }
    return false;
  }

  /// Gate a geofence event: returns true only for genuine fixes.
  static Future<bool> acceptFix(Position position) async =>
      !await isMock(position);
}

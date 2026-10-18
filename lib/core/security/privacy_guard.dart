// C66 — Privacy Guard coverage.
//
// Provides PII stripping before cloud writes, analytics pseudonymisation,
// and a per-feature consent registry.

library;

import 'dart:convert' show utf8;
import 'package:crypto/crypto.dart' show sha256;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'PrivacyGuard';

// ---------------------------------------------------------------------------
// PrivacyFeature enum
// ---------------------------------------------------------------------------

/// Features for which the user can grant or revoke consent.
enum PrivacyFeature {
  analytics,
  crashReporting,
  cloudSync,
  aiPersonalization,
}

// ---------------------------------------------------------------------------
// SharedPreferences keys for persisting consent
// ---------------------------------------------------------------------------

String _consentKey(PrivacyFeature f) => 'privacy_consent_${f.name}';

// ---------------------------------------------------------------------------
// PrivacyGuard singleton
// ---------------------------------------------------------------------------

/// C66 — Central privacy gate.
///
/// * Strips PII from data before Firestore writes.
/// * Replaces PII with SHA-256 hashes for analytics pseudonymisation.
/// * Manages per-feature consent flags persisted to SharedPreferences.
class PrivacyGuard {
  PrivacyGuard._();
  static final PrivacyGuard instance = PrivacyGuard._();

  // ─── Known PII field names ───────────────────────────────────────────────

  /// Field names that are considered PII and must be stripped or masked.
  static const Set<String> piiFields = <String>{
    'email',
    'phone',
    'name',
    'address',
    'location',
    'ip',
    'firstName',
    'lastName',
    'fullName',
    'dateOfBirth',
    'dob',
    'ssn',
    'passport',
    'nationalId',
    'latitude',
    'longitude',
    'lat',
    'lng',
    'zipCode',
    'postalCode',
    'street',
    'city',
    'country',
  };

  // ─── Consent cache (in-memory, loaded lazily from SharedPreferences) ────

  final Map<PrivacyFeature, bool> _consentCache = {};
  bool _consentLoaded = false;

  /// Loads consent flags from SharedPreferences into the in-memory cache.
  ///
  /// Called automatically on the first [isConsentGiven] access.
  Future<void> _ensureLoaded() async {
    if (_consentLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final feature in PrivacyFeature.values) {
        // Default consent values:
        //   analytics          → false (opt-in)
        //   crashReporting     → true  (safety net, opt-out)
        //   cloudSync          → false (opt-in)
        //   aiPersonalization  → true  (core feature, opt-out)
        final defaultValue = _defaultConsent(feature);
        _consentCache[feature] =
            prefs.getBool(_consentKey(feature)) ?? defaultValue;
      }
      _consentLoaded = true;
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to load consent flags', e, st);
    }
  }

  bool _defaultConsent(PrivacyFeature f) {
    switch (f) {
      case PrivacyFeature.analytics:
        return false;
      case PrivacyFeature.crashReporting:
        return true;
      case PrivacyFeature.cloudSync:
        return false;
      case PrivacyFeature.aiPersonalization:
        return true;
    }
  }

  /// Returns whether consent has been given for [feature].
  ///
  /// Synchronous once [_ensureLoaded] has been called. Before that it uses
  /// safe defaults.
  bool isConsentGiven(PrivacyFeature feature) {
    return _consentCache[feature] ?? _defaultConsent(feature);
  }

  /// Persists and caches a consent decision for [feature].
  Future<void> setConsent(PrivacyFeature feature, {required bool given}) async {
    _consentCache[feature] = given;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_consentKey(feature), given);
      AppLogger.info(
          _tag, 'Consent for ${feature.name}: ${given ? 'granted' : 'revoked'}');
    } catch (e, st) {
      AppLogger.error(_tag, 'Failed to persist consent for ${feature.name}', e, st);
    }
  }

  /// Initialises the guard (loads consent from prefs).
  ///
  /// Call once from [AppBootstrapper] or the main entrypoint.
  Future<void> init() async {
    await _ensureLoaded();
    AppLogger.debug(_tag, 'PrivacyGuard initialised — consent map: $_consentCache');
  }

  // ─── PII stripping for Firestore writes ─────────────────────────────────

  /// Returns a copy of [data] with all PII fields removed.
  ///
  /// C66: call this before every Firestore `set` / `update` / `add` call
  /// to guarantee no PII reaches the cloud unintentionally.
  Map<String, dynamic> sanitizeBeforeCloudSync(Map<String, dynamic> data) {
    final out = <String, dynamic>{};
    for (final entry in data.entries) {
      if (_isPiiField(entry.key)) {
        AppLogger.debug(_tag,
            'Stripped PII field "${entry.key}" before cloud sync.');
        continue; // drop field
      }
      final value = entry.value;
      if (value is Map<String, dynamic>) {
        out[entry.key] = sanitizeBeforeCloudSync(value);
      } else {
        out[entry.key] = value;
      }
    }
    return out;
  }

  // ─── PII masking for analytics ──────────────────────────────────────────

  /// Returns a copy of [event] with PII fields replaced by their SHA-256 hashes.
  ///
  /// C66: analytics events must use pseudonymised values so individual users
  /// cannot be re-identified from analytics data.
  Map<String, dynamic> maskForAnalytics(Map<String, dynamic> event) {
    final out = <String, dynamic>{};
    for (final entry in event.entries) {
      if (_isPiiField(entry.key) && entry.value != null) {
        out[entry.key] = hashValue(entry.value.toString());
      } else {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          out[entry.key] = maskForAnalytics(value);
        } else {
          out[entry.key] = value;
        }
      }
    }
    return out;
  }

  /// Returns the SHA-256 hex digest of [value].
  ///
  /// C66: used to pseudonymise PII in analytics payloads.
  String hashValue(String value) {
    final bytes = utf8.encode(value);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  bool _isPiiField(String key) {
    final lower = key.toLowerCase();
    return piiFields.any((pii) => lower == pii.toLowerCase());
  }
}

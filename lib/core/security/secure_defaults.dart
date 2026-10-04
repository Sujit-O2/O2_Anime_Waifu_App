// C68 — Secure defaults for storage, sync, and local caches.
//
// All default values that affect security and privacy are declared here as
// static constants. The apply() method writes them to SharedPreferences /
// SecureStorage on first launch so every service reads a known-safe baseline.

library;

import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'SecureDefaults';

// ---------------------------------------------------------------------------
// SharedPreferences keys for secure defaults
// ---------------------------------------------------------------------------

abstract final class _DefaultKeys {
  static const String maxLocalCacheAgeDays = 'sec_default_cache_age_days';
  static const String maxCloudSyncRetries = 'sec_default_cloud_sync_retries';
  static const String sessionTimeoutMinutes =
      'sec_default_session_timeout_min';
  static const String requireBiometricForSecretNotes =
      'sec_default_biometric_notes';
  static const String encryptLocalDb = 'sec_default_encrypt_local_db';
  static const String autoDeleteOldMessages =
      'sec_default_auto_delete_messages';
  static const String logRetentionDays = 'sec_default_log_retention_days';
  static const String syncOnlyOnWifi = 'sec_default_sync_wifi_only';
}

// ---------------------------------------------------------------------------
// SecureDefaults
// ---------------------------------------------------------------------------

/// C68 — Security-oriented defaults for the app.
///
/// All values are `static const` — callers read them directly without
/// instantiation. [apply] must be called once at startup to persist them.
abstract final class SecureDefaults {
  // ─── Cache & storage ──────────────────────────────────────────────────

  /// Maximum age of local cache entries in days before they are eligible
  /// for eviction.
  static const int maxLocalCacheAgeDays = 7;

  /// Maximum number of times a cloud sync will be retried before giving up.
  static const int maxCloudSyncRetries = 3;

  // ─── Session ──────────────────────────────────────────────────────────

  /// Idle session timeout in minutes. After this period without interaction
  /// the app should require re-authentication.
  static const int sessionTimeoutMinutes = 30;

  // ─── Secret notes ─────────────────────────────────────────────────────

  /// Whether biometric authentication is required before decrypting
  /// Secret Notes. Set to `false` only in test environments.
  static const bool requireBiometricForSecretNotes = true;

  // ─── Database ─────────────────────────────────────────────────────────

  /// SQLite encryption flag. Currently `false` because full SQLCipher support
  /// requires a separate native dependency not yet integrated.
  ///
  /// TODO: set to `true` once `sqflite_sqlcipher` is added to pubspec.yaml.
  static const bool encryptLocalDb = false;

  // ─── Message retention ────────────────────────────────────────────────

  /// Whether chat messages older than the retention window are automatically
  /// deleted.  Disabled by default; users can opt in.
  static const bool autoDeleteOldMessages = false;

  // ─── Log retention ────────────────────────────────────────────────────

  /// Number of days to retain local log entries before purging.
  static const int logRetentionDays = 7;

  // ─── Sync ─────────────────────────────────────────────────────────────

  /// When `true` cloud sync is restricted to Wi-Fi connections to avoid
  /// leaking data over metered mobile networks.
  static const bool syncOnlyOnWifi = false;

  // ─── apply() ──────────────────────────────────────────────────────────

  /// Writes all default values to SharedPreferences if not already set.
  ///
  /// C68: call once during app bootstrap. Does NOT overwrite values that
  /// the user has already configured.
  static Future<void> apply() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await _setIntIfAbsent(
          prefs, _DefaultKeys.maxLocalCacheAgeDays, maxLocalCacheAgeDays);
      await _setIntIfAbsent(
          prefs, _DefaultKeys.maxCloudSyncRetries, maxCloudSyncRetries);
      await _setIntIfAbsent(
          prefs, _DefaultKeys.sessionTimeoutMinutes, sessionTimeoutMinutes);
      await _setBoolIfAbsent(prefs, _DefaultKeys.requireBiometricForSecretNotes,
          requireBiometricForSecretNotes);
      await _setBoolIfAbsent(
          prefs, _DefaultKeys.encryptLocalDb, encryptLocalDb);
      await _setBoolIfAbsent(
          prefs, _DefaultKeys.autoDeleteOldMessages, autoDeleteOldMessages);
      await _setIntIfAbsent(
          prefs, _DefaultKeys.logRetentionDays, logRetentionDays);
      await _setBoolIfAbsent(
          prefs, _DefaultKeys.syncOnlyOnWifi, syncOnlyOnWifi);

      AppLogger.info(_tag, 'Secure defaults applied.');
    } catch (e, st) {
      AppLogger.error(_tag, 'apply() failed', e, st);
    }
  }

  // ─── Runtime readers ──────────────────────────────────────────────────
  // These read the persisted (possibly user-overridden) value.

  static Future<int> getMaxLocalCacheAgeDays() async =>
      _readInt(_DefaultKeys.maxLocalCacheAgeDays, maxLocalCacheAgeDays);

  static Future<int> getMaxCloudSyncRetries() async =>
      _readInt(_DefaultKeys.maxCloudSyncRetries, maxCloudSyncRetries);

  static Future<int> getSessionTimeoutMinutes() async =>
      _readInt(_DefaultKeys.sessionTimeoutMinutes, sessionTimeoutMinutes);

  static Future<bool> getRequireBiometricForSecretNotes() async =>
      _readBool(_DefaultKeys.requireBiometricForSecretNotes,
          requireBiometricForSecretNotes);

  static Future<bool> getEncryptLocalDb() async =>
      _readBool(_DefaultKeys.encryptLocalDb, encryptLocalDb);

  static Future<bool> getAutoDeleteOldMessages() async =>
      _readBool(_DefaultKeys.autoDeleteOldMessages, autoDeleteOldMessages);

  static Future<int> getLogRetentionDays() async =>
      _readInt(_DefaultKeys.logRetentionDays, logRetentionDays);

  static Future<bool> getSyncOnlyOnWifi() async =>
      _readBool(_DefaultKeys.syncOnlyOnWifi, syncOnlyOnWifi);

  // ─── Helpers ──────────────────────────────────────────────────────────

  static Future<void> _setIntIfAbsent(
      SharedPreferences p, String key, int value) async {
    if (!p.containsKey(key)) await p.setInt(key, value);
  }

  static Future<void> _setBoolIfAbsent(
      SharedPreferences p, String key, bool value) async {
    if (!p.containsKey(key)) await p.setBool(key, value);
  }

  static Future<int> _readInt(String key, int fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<bool> _readBool(String key, bool fallback) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }
}

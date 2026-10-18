import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Centralized service for storing and retrieving sensitive keys (AL1).
///
/// Uses flutter_secure_storage (encrypted storage backed by Android Keystore
/// / iOS Keychain). No secret material is ever held in SharedPreferences or
/// plain `.env` reads at call sites — all overrides route through here.
/// Every failure captures its [StackTrace] (AL41) and degrades to null
/// rather than crashing the caller.
class SecureKeyService {
  SecureKeyService._();
  static final SecureKeyService instance = SecureKeyService._();

  // AO29: Android AES-GCM Keystore storage is the default in v11 (no opt-in
  // needed); iOS Keychain requires device unlock on first use.
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  /// Writes [value] for [key] to encrypted storage.
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'SecureKeyService write error: $e\n$st');
    }
  }

  /// Reads the value for [key], or null when absent/unreadable.
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'SecureKeyService read error: $e\n$st');
      return null;
    }
  }

  /// Deletes [key] from encrypted storage.
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'SecureKeyService delete error: $e\n$st');
    }
  }

  Future<void> writeAll(Map<String, String> entries) async {
    for (final entry in entries.entries) {
      await write(entry.key, entry.value);
    }
  }

  /// Migrate all keys currently in SharedPreferences (via dotenv) to secure storage.
  /// Call once at app startup.
  Future<void> migrateFromDotenv(Map<String, String> envKeys) async {
    for (final entry in envKeys.entries) {
      if (entry.value.isNotEmpty) {
        final existing = await read(entry.key);
        if (existing == null) {
          await write(entry.key, entry.value);
        }
      }
    }
  }
}

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Centralized service for storing and retrieving sensitive keys.
/// Uses flutter_secure_storage (encrypted storage backed by Android Keystore / iOS Keychain).
class SecureKeyService {
  SecureKeyService._();
  static final SecureKeyService instance = SecureKeyService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'SecureKeyService write error: $e');
    }
  }

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'SecureKeyService read error: $e');
      return null;
    }
  }

  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'SecureKeyService delete error: $e');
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

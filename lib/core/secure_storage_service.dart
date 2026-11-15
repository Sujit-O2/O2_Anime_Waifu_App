// lib/core/secure_storage_service.dart
// AL1 — flutter_secure_storage wrapper for sensitive API keys and secrets.
//
// All sensitive runtime values (API keys, tokens, pins) should go through
// this service instead of SharedPreferences.

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'SecureStorageService';

/// Service for storing sensitive data using platform keychain/keystore.
///
/// Uses [FlutterSecureStorage] under the hood, which encrypts data at rest
/// using AES on Android (EncryptedSharedPreferences) and Keychain on iOS.
///
/// Usage:
/// ```dart
/// await SecureStorageService.instance.write('groq_api_key', key);
/// final key = await SecureStorageService.instance.read('groq_api_key');
/// ```
class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  static FlutterSecureStorage? _storageInstance;

  static FlutterSecureStorage _storageFactory() {
    return _storageInstance ??= const FlutterSecureStorage(
      aOptions: AndroidOptions(resetOnError: true),
    );
  }

  /// Writes [value] for [key] into secure storage.
  ///
  /// Overwrites any existing value for the same key.
  Future<void> write(String key, String value) async {
    try {
      final storage = _storageFactory();
      await storage.write(key: key, value: value);
      AppLogger.debug(_tag, 'Wrote key: $key');
    } catch (e, st) {
      AppLogger.error(_tag, 'write() failed for key=$key', e, st);
      rethrow;
    }
  }

  /// Reads the value for [key], returning [null] if absent.
  Future<String?> read(String key) async {
    try {
      final storage = _storageFactory();
      return await storage.read(key: key);
    } catch (e, st) {
      AppLogger.error(_tag, 'read() failed for key=$key', e, st);
      return null;
    }
  }

  /// Deletes the entry for [key].
  Future<void> delete(String key) async {
    try {
      final storage = _storageFactory();
      await storage.delete(key: key);
      AppLogger.debug(_tag, 'Deleted key: $key');
    } catch (e, st) {
      AppLogger.error(_tag, 'delete() failed for key=$key', e, st);
    }
  }

  /// Returns [true] if a value exists for [key].
  Future<bool> containsKey(String key) async {
    try {
      final storage = _storageFactory();
      return await storage.containsKey(key: key);
    } catch (e, st) {
      AppLogger.error(_tag, 'containsKey() failed for key=$key', e, st);
      return false;
    }
  }

  /// Reads all stored key-value pairs.
  Future<Map<String, String>> readAll() async {
    try {
      final storage = _storageFactory();
      return await storage.readAll();
    } catch (e, st) {
      AppLogger.error(_tag, 'readAll() failed', e, st);
      return {};
    }
  }

  /// Deletes all entries in secure storage.
  ///
  /// ⚠️ Destructive — use only for logout/reset flows.
  Future<void> deleteAll() async {
    try {
      final storage = _storageFactory();
      await storage.deleteAll();
      AppLogger.warn(_tag, 'All secure storage entries deleted');
    } catch (e, st) {
      AppLogger.error(_tag, 'deleteAll() failed', e, st);
    }
  }
}

/// Well-known secure storage keys.
///
/// Centralised here to avoid typos and make auditing easier.
abstract class SecureKeys {
  static const String groqApiKey = 'groq_api_key';
  static const String brevoApiKey = 'brevo_api_key';
  static const String openWeatherApiKey = 'openweather_api_key';
  static const String appLockPin = 'app_lock_pin_secure';
  static const String biometricSalt = 'biometric_salt';
  static const String encryptionKey = 'encryption_key_v1';
}

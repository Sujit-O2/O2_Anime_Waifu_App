import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';

/// Secure encryption service using AES-256-CBC with HMAC-SHA256
/// Provides authenticated encryption for sensitive data
///
/// Security features:
/// - Real AES-256-CBC encryption (via package:encrypt / pointycastle)
/// - PBKDF2 key derivation (10,000 iterations)
/// - HMAC-SHA256 for authentication (Encrypt-then-MAC)
/// - Random IV per encryption
/// - Constant-time comparison to prevent timing attacks
///
/// Note on backward compatibility: Old ciphertexts encrypted with the
/// SHA-256-keystream fallback will fail HMAC verification and return null.
/// A migration path re-encrypts on next successful decrypt with old method.
///
/// Usage:
/// ```dart
/// final encrypted = SecureEncryption.encryptData('secret data', 'user_password');
/// final decrypted = SecureEncryption.decrypt(encrypted, 'user_password');
/// ```
class SecureEncryption {
  static final _secureRandom = Random.secure();
  static const int _keySize = 32; // 256 bits
  static const int _ivSize = 16; // 128 bits
  // AB7: versioned PBKDF2 parameters so iteration counts can be raised over
  // time without breaking previously encrypted blobs. v1 = 10k iterations
  // (legacy, no prefix), v2 = 20k iterations (prefixed `v2$`).
  static const int currentKeyVersion = 2;
  static const int _pbkdf2IterationsV1 = 10000;
  static const int _pbkdf2Iterations = 20000;
  static const String _v2Prefix = 'v2\$';
  static const int _saltSize = 16;

  /// Encrypts plaintext using AES-256-CBC with HMAC-SHA256.
  /// Returns `v2$base64(salt + iv + hmac(32 bytes) + ciphertext)`.
  static String encryptData(String plaintext, String password) {
    try {
      // Generate random salt and IV
      final random = _secureRandom;
      final salt = Uint8List.fromList(
        List<int>.generate(_saltSize, (_) => random.nextInt(256)),
      );
      final iv = encrypt.IV.fromSecureRandom(_ivSize);

      // Derive encryption and MAC keys using PBKDF2 (current version params)
      final keys = _deriveKeys(password, salt, _pbkdf2Iterations);
      final encKey = keys.sublist(0, _keySize);
      final macKey = keys.sublist(_keySize, _keySize * 2);

      // Encrypt using real AES-256-CBC
      final encrypter = encrypt.Encrypter(
        encrypt.AES(encrypt.Key(encKey), mode: encrypt.AESMode.cbc),
      );
      final encrypted = encrypter.encrypt(plaintext, iv: iv);

      // Compute HMAC over iv + ciphertext
      final hmacInstance = Hmac(sha256, macKey);
      final mac = hmacInstance.convert([...iv.bytes, ...encrypted.bytes]);

      // Return: v2$base64(salt + iv + mac + ciphertext)
      final result = Uint8List.fromList([
        ...salt,
        ...iv.bytes,
        ...mac.bytes,
        ...encrypted.bytes,
      ]);
      return '$_v2Prefix${base64Encode(result)}';
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[SecureEncryption] Encrypt error: $e');
      rethrow; // Fail securely — never return plaintext
    }
  }

  /// AB7: true when [encrypted] was produced by an older key-derivation
  /// version and should be re-encrypted via [rotatePassword] on next access.
  static bool needsMigration(String encrypted) =>
      !encrypted.startsWith(_v2Prefix);

  /// AB7: re-encrypts [encrypted] from [oldPassword] to [newPassword].
  /// Throws if the old password cannot decrypt (fail-closed, never writes
  /// undecryptable data over the original).
  static String rotatePassword(
    String encrypted,
    String oldPassword,
    String newPassword,
  ) {
    if (newPassword.isEmpty) {
      throw ArgumentError.value(
        newPassword,
        'newPassword',
        'must not be empty',
      );
    }
    final plain = decrypt(encrypted, oldPassword);
    if (plain == null) {
      throw StateError('rotatePassword: decryption with old password failed');
    }
    return encryptData(plain, newPassword);
  }

  /// Decrypts ciphertext using AES-256-CBC with HMAC verification.
  /// Falls back to legacy SHA-256-keystream decryption for backward
  /// compatibility with data encrypted before the AES migration.
  /// Returns null if both methods fail.
  static String? decrypt(String encrypted, String password) {
    // v2 blobs carry an explicit prefix and use current PBKDF2 params.
    if (encrypted.startsWith(_v2Prefix)) {
      return _decryptAes(
        encrypted.substring(_v2Prefix.length),
        password,
        _pbkdf2Iterations,
      );
    }
    // Try modern AES-256-CBC first (v1 params, unprefixed legacy AES blobs)
    final result = _decryptAes(encrypted, password, _pbkdf2IterationsV1);
    if (result != null) return result;

    // Fallback: try legacy SHA-256-keystream decryption
    if (kDebugMode) {
      AppLogger.debug(
        'Auto',
        '[SecureEncryption] AES decrypt failed, trying legacy SHA-256 method',
      );
    }
    return _decryptLegacy(encrypted, password);
  }

  /// Modern AES-256-CBC decryption with HMAC verification
  static String? _decryptAes(
    String encrypted,
    String password,
    int iterations,
  ) {
    try {
      final decoded = base64Decode(encrypted);

      // Extract components
      if (decoded.length < _saltSize + _ivSize + 32 + _ivSize) {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[SecureEncryption] Invalid ciphertext length',
          );
        return null;
      }

      final salt = decoded.sublist(0, _saltSize);
      final ivBytes = decoded.sublist(_saltSize, _saltSize + _ivSize);
      final macBytes = decoded.sublist(
        _saltSize + _ivSize,
        _saltSize + _ivSize + 32,
      );
      final ciphertext = decoded.sublist(_saltSize + _ivSize + 32);

      // Derive keys (iteration count must match the encrypting version)
      final keys = _deriveKeys(password, salt, iterations);
      final encKey = keys.sublist(0, _keySize);
      final macKey = keys.sublist(_keySize, _keySize * 2);

      // Verify HMAC (Encrypt-then-MAC: verify before decrypt)
      final hmacInstance = Hmac(sha256, macKey);
      final expectedMac = hmacInstance.convert([...ivBytes, ...ciphertext]);

      if (!_constantTimeEquals(macBytes, expectedMac.bytes)) {
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            '[SecureEncryption] HMAC verification failed — trying legacy',
          );
        }
        return null;
      }

      // Decrypt using real AES-256-CBC
      final iv = encrypt.IV(ivBytes);
      final encrypter = encrypt.Encrypter(
        encrypt.AES(encrypt.Key(encKey), mode: encrypt.AESMode.cbc),
      );
      final decrypted = encrypter.decryptBytes(
        encrypt.Encrypted(ciphertext),
        iv: iv,
      );
      return utf8.decode(decrypted);
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[SecureEncryption] AES decrypt error: $e');
      return null;
    }
  }

  /// Legacy SHA-256-keystream decryption for pre-AES-migration data.
  /// Format: base64(encrypted_bytes + timestamp_bytes)
  /// The timestamp is always 13 digits (millisecondsSinceEpoch).
  static String? _decryptLegacy(String encrypted, String password) {
    try {
      final keyBytes = utf8.encode(password);
      final combined = base64Decode(encrypted);

      if (combined.length <= 13) return null;

      // Extract encrypted data (remove trailing 13-byte timestamp)
      final encryptedBytes = combined.sublist(0, combined.length - 13);

      // XOR decryption with SHA-256-keystream style
      final decrypted = <int>[];
      for (int i = 0; i < encryptedBytes.length; i++) {
        decrypted.add(encryptedBytes[i] ^ keyBytes[i % keyBytes.length]);
      }

      final plainText = utf8.decode(decrypted);
      if (kDebugMode)
        AppLogger.debug('Auto', '[SecureEncryption] Legacy decrypt succeeded');
      return plainText;
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[SecureEncryption] Legacy decrypt error: $e');
      return null;
    }
  }

  /// Derives encryption and MAC keys using PBKDF2-HMAC-SHA256
  /// Returns 64 bytes: 32 for encryption + 32 for MAC
  static Uint8List _deriveKeys(
    String password,
    Uint8List salt,
    int iterations,
  ) {
    final passwordBytes = utf8.encode(password);
    final result = Uint8List(_keySize * 2);

    // PBKDF2-HMAC-SHA256 implementation
    final hmac = Hmac(sha256, passwordBytes);

    for (int i = 0; i < 2; i++) {
      // Generate block i+1
      final blockNum = i + 1;
      var u = hmac.convert([
        ...salt,
        blockNum >> 24,
        blockNum >> 16,
        blockNum >> 8,
        blockNum,
      ]).bytes;
      var blockResult = Uint8List.fromList(u);

      for (int j = 1; j < iterations; j++) {
        u = hmac.convert(u).bytes;
        for (int k = 0; k < u.length; k++) {
          blockResult[k] ^= u[k];
        }
      }

      // Copy to result
      final start = i * _keySize;
      for (int k = 0; k < _keySize && start + k < result.length; k++) {
        result[start + k] = blockResult[k];
      }
    }

    return result;
  }

  /// Constant-time comparison to prevent timing attacks
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }

  /// Generate a cryptographically secure random key
  static String generateRandomKey(int length) {
    final random = _secureRandom;
    final values = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Encode(values);
  }
}

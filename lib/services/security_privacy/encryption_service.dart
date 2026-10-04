import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:anime_waifu/services/security_privacy/secure_encryption_service.dart';

/// DEPRECATED — This service used XOR encryption which is NOT secure.
/// All callers should migrate to [SecureEncryption] instead.
///
/// This file is kept only as a reference for any legacy code that may
/// still reference it. Do NOT add new usages.
///
/// Migration guide:
/// - encryptData/decryptData → SecureEncryption.encryptData/decrypt
/// - hashData → keep using sha256 directly (same logic)
/// - generateSecureToken → SecureEncryption.generateRandomKey
@Deprecated('Use SecureEncryption instead — XOR is not secure')
class EncryptionService {
  static final EncryptionService _instance = EncryptionService._internal();
  factory EncryptionService() => _instance;
  EncryptionService._internal();

  static String _getKey() {
    final deviceInfo = 'o2-waifu-${Platform.operatingSystem}-vault-sec-v2';
    return deviceInfo;
  }

  String encryptData(String plainText, {String? customKey}) {
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[DEPRECATED] EncryptionService.encryptData called — '
            'migrate to SecureEncryption',
      );
    // Delegate to SecureEncryption for security
    try {
      return SecureEncryption.encryptData(plainText, customKey ?? _getKey());
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error delegating encryption: $e');
      return plainText;
    }
  }

  String decryptData(String encryptedText, {String? customKey}) {
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[DEPRECATED] EncryptionService.decryptData called — '
            'migrate to SecureEncryption',
      );
    // Delegate to SecureEncryption for security
    try {
      return SecureEncryption.decrypt(encryptedText, customKey ?? _getKey()) ??
          '';
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error delegating decryption: $e');
      return '';
    }
  }

  String hashData(String data) {
    try {
      final hash = sha256.convert(utf8.encode(data + _getKey()));
      if (kDebugMode) AppLogger.debug('Auto', 'Data hashed');
      return hash.toString();
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', 'Error hashing data: $e');
      return '';
    }
  }

  bool verifyHashedData(String plainText, String hash) {
    return hashData(plainText) == hash;
  }

  @Deprecated('Use SecureEncryption.encryptData instead')
  String encryptApiKey(String apiKey) =>
      encryptData(apiKey, customKey: 'api_key_${_getKey()}');

  @Deprecated('Use SecureEncryption.decrypt instead')
  String decryptApiKey(String encryptedKey) =>
      decryptData(encryptedKey, customKey: 'api_key_${_getKey()}');

  @Deprecated('Use SecureEncryption.encryptData instead')
  String encryptEmail(String email) =>
      encryptData(email, customKey: 'email_${_getKey()}');

  @Deprecated('Use SecureEncryption.decrypt instead')
  String decryptEmail(String encryptedEmail) =>
      decryptData(encryptedEmail, customKey: 'email_${_getKey()}');

  @Deprecated('Use SecureEncryption.encryptData instead')
  String encryptPassword(String password) =>
      encryptData(password, customKey: 'pwd_${_getKey()}');

  String createPasswordHash(String password) => hashData(password);
  bool verifyPassword(String plainPassword, String hashedPassword) =>
      verifyHashedData(plainPassword, hashedPassword);

  String generateSecureToken({int length = 32}) {
    try {
      return SecureEncryption.generateRandomKey(length);
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Auto', 'Error generating token: $e');
      return '';
    }
  }
}

/// DEPRECATED — use SecureEncryption instead
@Deprecated('Use SecureEncryption instead')
final encryptionService = EncryptionService();

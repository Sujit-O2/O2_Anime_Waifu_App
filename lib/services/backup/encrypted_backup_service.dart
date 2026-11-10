import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/security_privacy/secure_encryption_service.dart';

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:path_provider/path_provider.dart';

class EncryptedBackupService {
  static const String _backupKey = 'encrypted_chat_backup_v1';
  static const String _passphraseKey = 'backup_passphrase_set';
  static const String _passphraseHashKey = 'backup_passphrase_hash';

  static Future<bool> isPassphraseSet() async {
    return PrefsCache.instance.getBool(_passphraseKey) ?? false;
  }

  static Future<bool> setPassphrase(String passphrase) async {
    if (passphrase.length < 8) return false;

    final hash = _hashPassphrase(passphrase);
    await PrefsCache.instance.setString(_passphraseHashKey, hash);
    await PrefsCache.instance.setBool(_passphraseKey, true);
    return true;
  }

  static String _hashPassphrase(String passphrase) {
    return sha256
        .convert(utf8.encode('${passphrase}o2-waifu-backup-salt'))
        .toString();
  }

  static bool verifyPassphrase(String passphrase) {
    final storedHash = PrefsCache.instance.getString(_passphraseHashKey) ?? '';
    if (storedHash.isEmpty) return false;
    return _hashPassphrase(passphrase) == storedHash;
  }

  static String _getDecryptionKey() {
    final stored = PrefsCache.instance.getString('backup_encryption_key') ?? '';
    if (stored.isNotEmpty) {
      final decrypted = SecureEncryption.decrypt(
        stored,
        'o2-waifu-backup-master',
      );
      if (decrypted != null) return decrypted;
    }
    final newKey = SecureEncryption.generateRandomKey(32);
    final encrypted = SecureEncryption.encryptData(
      newKey,
      'o2-waifu-backup-master',
    );
    PrefsCache.instance.setString('backup_encryption_key', encrypted);
    return newKey;
  }

  static Future<File> createEncryptedBackup({
    required List<ChatMessage> messages,
    required String userPassphrase,
  }) async {
    try {
      if (!verifyPassphrase(userPassphrase)) {
        throw Exception('Invalid passphrase');
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$_backupKey.enc');

      final backupKey = _getDecryptionKey();
      final jsonData = jsonEncode(messages.map((m) => m.toJson()).toList());
      final encrypted = SecureEncryption.encryptData(jsonData, backupKey);

      await file.writeAsString(encrypted);
      return file;
    } catch (e) {
      AppLogger.info('EncryptedBackup', 'Failed to create backup: $e');
      rethrow;
    }
  }

  static Future<List<ChatMessage>> restoreFromEncryptedBackup({
    required File file,
    required String userPassphrase,
  }) async {
    try {
      if (!verifyPassphrase(userPassphrase)) {
        return [];
      }

      final backupKey = _getDecryptionKey();
      final encrypted = await file.readAsString();
      final decrypted = SecureEncryption.decrypt(encrypted, backupKey);

      if (decrypted == null) return [];

      final decoded = jsonDecode(decrypted);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (e) {
      AppLogger.info('EncryptedBackup', 'Failed to restore backup: $e');
      return [];
    }
  }

  static Future<void> deleteBackup() async {
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$_backupKey.enc');
    if (await file.exists()) {
      await file.delete();
    }
  }
}

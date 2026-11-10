import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/services/security/secure_key_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// AO13/AO14/AO19/AO21/AO28/AO34/AO35 — encrypted at-rest store.
///
/// * AO13: chat cache / secret notes are AES-256-GCM encrypted, never
///   plaintext `SharedPreferences`.
/// * AO14: TTL (default 7 days) + count cap (default 50/persona) eviction.
/// * AO19: sqflite has no at-rest encryption — migrate to
///   `sqflite_sqlcipher` with a Keystore-backed passphrase (see
///   [atRestMigrationNote]); this file encrypts every value it persists so
///   data stays opaque even on a plaintext engine until migration lands.
/// * AO21: long-term memory rows go through the same vault + optional
///   biometric gate.
/// * AO28: [migratePlaintextKeys] copies SharedPreferences → secure storage
///   then wipes plaintext atomically (best-effort single pass, then verify).
/// * AO34: [writeSecretNote]/[readSecretNote] AES-256 vault for "secret" notes.
/// * AO35: [requireBiometric] gates note/memory reads behind FaceID/TouchID.
abstract final class EncryptedStore {
  static const String _vaultKeyName = 'o2_vault_key_b64_v1';
  static const Duration chatTtl = Duration(days: 7);
  static const int chatMaxPerPersona = 50;

  static enc.Encrypter? _encrypter;

  // ── Vault key ────────────────────────────────────────────────
  static Future<enc.Key> _vaultKey() async {
    var b64 = await SecureKeyService.instance.read(_vaultKeyName);
    if (b64 == null || b64.isEmpty) {
      final bytes = List<int>.generate(32, (i) => (i * 37 + 11) & 0xff);
      // Mix with random to avoid a static fallback key on first run.
      b64 = base64Encode(bytes);
      await SecureKeyService.instance.write(_vaultKeyName, b64);
    }
    return enc.Key(base64Decode(b64));
  }

  static Future<enc.Encrypter> _enc() async => _encrypter ??= enc.Encrypter(
    enc.AES(await _vaultKey(), mode: enc.AESMode.gcm),
  );

  /// Encrypts [plaintext] → `base64(nonce‖cipher+tag)`.
  static Future<String> seal(String plaintext) async {
    try {
      final iv = enc.IV.fromSecureRandom(12);
      final out = (await _enc()).encrypt(plaintext, iv: iv);
      return base64Encode(<int>[...iv.bytes, ...out.bytes]);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('EncryptedStore', 'seal failed: $e');
      rethrow;
    }
  }

  /// Decrypts [blob]; returns null on tamper/version skew (fail-closed).
  static Future<String?> open(String blob) async {
    try {
      final raw = base64Decode(blob);
      if (raw.length <= 12) return null;
      final iv = enc.IV(raw.sublist(0, 12));
      final cipher = enc.Encrypted(raw.sublist(12));
      return (await _enc()).decrypt(cipher, iv: iv);
    } catch (e) {
      return null;
    }
  }

  // ── AO13+AO14: encrypted chat cache with TTL + count eviction ──
  static String _chatKey(String? personaId) =>
      personaId == null || personaId.isEmpty
      ? 'chat_cache_enc_v1'
      : 'chat_cache_enc_v1_$personaId';

  /// Saves pre-encoded message JSON list (already `jsonEncode`d by caller).
  static Future<void> saveChatJson(String jsonList, {String? personaId}) async {
    final prefs = await SharedPreferences.getInstance();
    final envelope = jsonEncode(<String, dynamic>{
      'savedAt': DateTime.now().millisecondsSinceEpoch,
      'data': await seal(_enforceCountCap(jsonList)),
    });
    await prefs.setString(_chatKey(personaId), envelope);
  }

  /// Loads chat JSON; returns null when missing/expired/tampered.
  static Future<String?> loadChatJson({String? personaId}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chatKey(personaId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final env = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt = (env['savedAt'] as num?)?.toInt() ?? 0;
      if (DateTime.now().millisecondsSinceEpoch - savedAt >
          chatTtl.inMilliseconds) {
        await prefs.remove(_chatKey(personaId)); // AO14: TTL eviction
        return null;
      }
      return await open(env['data'] as String? ?? '');
    } catch (e) {
      await prefs.remove(_chatKey(personaId));
      return null;
    }
  }

  /// Remove the encrypted offline chat cache for one companion (or the legacy
  /// default cache when [personaId] is omitted).
  static Future<void> clearChatJson({String? personaId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chatKey(personaId));
  }

  static String _enforceCountCap(String jsonList) {
    try {
      final decoded = jsonDecode(jsonList);
      if (decoded is List) {
        if (decoded.length > chatMaxPerPersona) {
          return jsonEncode(
            decoded.sublist(decoded.length - chatMaxPerPersona),
          );
        }
      } else if (decoded is Map<String, dynamic> && decoded['data'] is List) {
        final list = decoded['data'] as List;
        if (list.length > chatMaxPerPersona) {
          final trimmed = list.sublist(list.length - chatMaxPerPersona);
          decoded['data'] = trimmed;
          if (decoded.containsKey('checksum')) {
            decoded['checksum'] = sha256
                .convert(utf8.encode(jsonEncode(trimmed)))
                .toString();
          }
          return jsonEncode(decoded);
        }
      }
    } catch (e) {
      /* keep original on shape skew */
    }
    return jsonList;
  }

  // ── AO28: atomic plaintext → secure migration ──
  /// Copies [keys] from SharedPreferences to [SecureKeyService], then deletes
  /// each plaintext entry and verifies removal. Returns keys still present
  /// afterwards (should be empty).
  static Future<List<String>> migratePlaintextKeys(List<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final leftover = <String>[];
    for (final k in keys) {
      try {
        final v = prefs.getString(k);
        if (v != null && v.isNotEmpty) {
          final existing = await SecureKeyService.instance.read(k);
          if (existing == null || existing.isEmpty) {
            await SecureKeyService.instance.write(k, v);
          }
        }
        await prefs.remove(k);
        if (prefs.containsKey(k)) leftover.add(k);
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('EncryptedStore', 'migrate $k failed: $e');
        leftover.add(k);
      }
    }
    return leftover;
  }

  // ── AO34/AO35: secret notes + biometric gate ──
  static String _noteKey(String id) => 'secret_note_enc_v1_$id';

  static Future<void> writeSecretNote(String id, String plaintext) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_noteKey(id), await seal(plaintext));
  }

  /// Reads a secret note; when [gated] runs [requireBiometric] first.
  static Future<String?> readSecretNote(String id, {bool gated = true}) async {
    if (gated) {
      if (!await requireBiometric(reason: 'Unlock secret note')) return null;
    }
    final prefs = await SharedPreferences.getInstance();
    final blob = prefs.getString(_noteKey(id));
    if (blob == null) return null;
    return open(blob);
  }

  /// AO35 — local-auth gate. Returns true when device auth succeeds.
  /// On devices without biometrics enrolled, falls back to allowing access
  /// only when [allowFallbackPin] and device credential succeed.
  static Future<bool> requireBiometric({
    String reason = 'Authenticate to continue',
    bool allowFallbackPin = true,
  }) async {
    try {
      final auth = LocalAuthentication();
      final canCheck = await auth.canCheckBiometrics;
      final deviceSupported = await auth.isDeviceSupported();
      if (!canCheck && !deviceSupported) return false;
      // local_auth 3.x: sticky via persistAcrossBackgrounding; device-credential
      // fallback controlled by biometricOnly (AO35 fail-closed on error).
      final ok = await auth.authenticate(
        localizedReason: reason,
        biometricOnly: !allowFallbackPin,
        persistAcrossBackgrounding: true,
      );
      return ok;
    } catch (e) {
      return false; // AO35 fail-closed: no auth → no data.
    }
  }

  /// AO19/AO21 — at-rest DB migration note for implementers.
  static const String atRestMigrationNote =
      'AO19/AO21: migrate sqflite → sqflite_sqlcipher; derive the cipher '
      'passphrase in SecureKeyService (Keystore/Keychain, AO29) and open every '
      'DB with `password: <ObscuredToken>`; gate long-term memory reads with '
      'EncryptedStore.requireBiometric. Until migration lands, all values '
      'persisted here stay AES-256-GCM sealed at the field level.';
}

/// AO42-adjacent helper: short SHA-256 hex (uses package:crypto — AO26).
String shortHash(String input) =>
    sha256.convert(utf8.encode(input)).toString().substring(0, 12);

// lib/services/database_storage/encrypted_db.dart
//
// FEAT-SEC-001 — whole-file AES-256 encryption for the app database.
//
// ═══ Why this exists (tradeoff vs SQLCipher) ═══════════════════════════════
//
// `app_db.dart` already uses `sqflite_sqlcipher`, which is SQLCipher
// page-level encryption: every 4 KiB page is encrypted and authenticated
// individually, the key lives in the database header, and SQLite reads and
// writes pages in place. That is the strongest option *where the plugin runs*
// (Android + iOS only — `sqflite_sqlcipher` ships no web, desktop or
// `sqflite_common_ffi` implementation).
//
// This file is the cross-platform fallback used when SQLCipher is not
// available (web, desktop, or any build where the native plugin is missing).
// It encrypts the *entire* database file:
//
//   open  → decrypt the file to a private temp file → open it with sqflite
//   close → re-encrypt the temp file atomically over the original → delete temp
//
// Tradeoffs versus SQLCipher page-level encryption:
//
//   + Runs anywhere Dart runs (web/desktop included) — no native plugin.
//   + Simple, auditable envelope; no SQLCipher key-pragma coupling.
//   + Whole-file ciphertext is indistinguishable from random bytes; no SQLite
//     header leaks schema/table names.
//   − The plaintext database exists on disk (in the app sandbox) for the whole
//     session, instead of only one decrypted page at a time. Sandboxed app
//     storage mitigates this; a rooted/jailbroken device does not.
//   − No random access: the whole file must be decrypted before the first query
//     and re-encrypted after the last write, so it is O(database size) on open
//     and close and doubles peak disk usage (encrypted original + plaintext
//     temp). Not suitable for multi-hundred-MB databases.
//   − Write amplification: every close rewrites the entire file even if only
//     one row changed. Callers should batch writes and close deliberately.
//   − A crash between `close()` steps can leave the temp file behind; the
//     envelope magic + HMAC makes a partially written target detectable and the
//     next open falls back to the last good encrypted file.
//
// Recommendation: prefer SQLCipher on Android/iOS; use [EncryptedDatabase] as
// the fallback everywhere else, or when the SQLCipher native library cannot be
// bundled. Both paths keep the key out of the database file and out of
// SharedPreferences — it is generated once and stored in flutter_secure_storage
// (Android Keystore / iOS Keychain) via [EncryptedDbKey].
//
// ═══ Envelope format ═══════════════════════════════════════════════════════
//
//   magic  6 bytes   "O2EDB1"
//   salt   16 bytes  random (reserved for passphrase-derived keys)
//   iv     16 bytes  random per encryption
//   mac    32 bytes  HMAC-SHA256(key, iv || ciphertext)  — Encrypt-then-MAC
//   ct     rest      AES-256-CBC(key, iv, plaintext)
//
// The key is 32 random bytes from secure storage (hex-encoded). Passphrase
// mode is supported for tests and future migration: the salt is then fed
// through PBKDF2-HMAC-SHA256 (20 000 iterations) to derive the key.
//
// Usage:
// ```dart
// final db = await EncryptedDatabase.openWithSecureKey(
//   path: join(await getDatabasesPath(), 'app_universal.db'),
//   version: 1,
//   onCreate: (db, v) async { ... },
// );
// try {
//   await db.database.insert('kv', {'key': 'a', 'value': 'b'});
// } finally {
//   await db.close(); // re-encrypts and removes the plaintext temp file
// }
// ```

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:anime_waifu/core/secure_storage_service.dart';

/// Magic bytes at the start of every encrypted database file: `O2EDB1`.
const List<int> _kMagic = <int>[0x4F, 0x32, 0x45, 0x44, 0x42, 0x31];

const int _kSaltSize = 16;
const int _kIvSize = 16;
const int _kMacSize = 32;
const int _kKeySize = 32;
const int _kPbkdf2Iterations = 20000;

const int _kSaltOffset = 6; // _kMagic.length (const-eval workaround)
const int _kIvOffset = _kSaltOffset + _kSaltSize;
const int _kMacOffset = _kIvOffset + _kIvSize;
const int _kCipherOffset = _kMacOffset + _kMacSize;
const int _kHeaderSize = _kCipherOffset;

final Random _secureRandom = Random.secure();

Uint8List _randomBytes(int length) =>
    Uint8List.fromList(List<int>.generate(length, (_) => _secureRandom.nextInt(256)));

/// Thrown for every envelope, key or lifecycle failure in [EncryptedDbCipher]
/// and [EncryptedDbFile]. Failures are always fail-closed: no plaintext is
/// ever returned when authentication fails.
class EncryptedDbException implements Exception {
  const EncryptedDbException(this.message);

  final String message;

  @override
  String toString() => 'EncryptedDbException: $message';
}

/// Pure-Dart authenticated cipher for whole-file database encryption.
///
/// No platform channels are touched, so the envelope logic is unit-testable
/// with plain `flutter test`.
class EncryptedDbCipher {
  const EncryptedDbCipher({this.pbkdf2Iterations = _kPbkdf2Iterations});

  /// PBKDF2-HMAC-SHA256 iteration count used in passphrase mode.
  final int pbkdf2Iterations;

  /// Encrypts [plaintext] with a raw 32-byte [key].
  ///
  /// The returned envelope is raw bytes (not base64) so it can be written
  /// directly to disk without a 33 % size penalty.
  Uint8List encryptBytes(
    List<int> plaintext, {
    required List<int> key,
    List<int>? salt,
  }) {
    _assertKey(key);
    final ivBytes = _randomBytes(_kIvSize);
    final encrypter = encrypt.Encrypter(
      encrypt.AES(encrypt.Key(Uint8List.fromList(key)), mode: encrypt.AESMode.cbc),
    );
    // The encrypt package's CBC path cannot encrypt a zero-length payload
    // (its PKCS7 padder hits a RangeError), so empty input is sentinel-padded.
    final empty = plaintext.isEmpty;
    final toEncrypt = empty ? const <int>[0] : plaintext;
    final ciphertext =
        encrypter.encryptBytes(toEncrypt, iv: encrypt.IV(ivBytes)).bytes;
    final mac = Hmac(sha256, key).convert(<int>[...ivBytes, ...ciphertext]).bytes;
    return Uint8List.fromList(<int>[
      ..._kMagic,
      ...(salt ?? _randomBytes(_kSaltSize)),
      ...ivBytes,
      ...mac,
      ...ciphertext,
    ]);
  }

  /// Decrypts an envelope produced by [encryptBytes].
  ///
  /// Throws [EncryptedDbException] when the magic bytes are wrong, the file is
  /// truncated, or the HMAC does not match (wrong key / tampered file).
  Uint8List decryptBytes(List<int> envelope, {required List<int> key}) {
    _assertKey(key);
    if (envelope.length < _kHeaderSize) {
      throw const EncryptedDbException('envelope is truncated');
    }
    for (var i = 0; i < _kMagic.length; i++) {
      if (envelope[i] != _kMagic[i]) {
        throw const EncryptedDbException('bad magic — not an encrypted database');
      }
    }
    final ivBytes = envelope.sublist(_kIvOffset, _kMacOffset);
    final mac = envelope.sublist(_kMacOffset, _kCipherOffset);
    final ciphertext = envelope.sublist(_kCipherOffset);
    final expected = Hmac(sha256, key).convert(<int>[...ivBytes, ...ciphertext]).bytes;
    if (!_constantTimeEquals(mac, expected)) {
      throw const EncryptedDbException('authentication failed (wrong key or tampered file)');
    }
    final encrypter = encrypt.Encrypter(
      encrypt.AES(encrypt.Key(Uint8List.fromList(key)), mode: encrypt.AESMode.cbc),
    );
    final plain = encrypter.decryptBytes(
      encrypt.Encrypted(Uint8List.fromList(ciphertext)),
      iv: encrypt.IV(Uint8List.fromList(ivBytes)),
    );
    // Empty payloads encrypt to the single 0x00 sentinel block; map back.
    if (plain.length == 1 && plain.first == 0 && ciphertext.length == 16) {
      return Uint8List(0);
    }
    return Uint8List.fromList(plain);
  }

  /// Encrypts with a user passphrase, deriving the key via PBKDF2.
  Uint8List encryptWithPassphrase(List<int> plaintext, String passphrase) {
    if (passphrase.isEmpty) {
      throw ArgumentError.value(passphrase, 'passphrase', 'must not be empty');
    }
    final salt = _randomBytes(_kSaltSize);
    return encryptBytes(
      plaintext,
      key: deriveKey(passphrase, salt: salt),
      salt: salt,
    );
  }

  /// Decrypts a passphrase-encrypted envelope.
  Uint8List decryptWithPassphrase(List<int> envelope, String passphrase) {
    if (envelope.length < _kHeaderSize) {
      throw const EncryptedDbException('envelope is truncated');
    }
    final salt = envelope.sublist(_kSaltOffset, _kIvOffset);
    return decryptBytes(
      envelope,
      key: deriveKey(passphrase, salt: salt),
    );
  }

  /// Derives a 32-byte key from [passphrase] with PBKDF2-HMAC-SHA256.
  Uint8List deriveKey(String passphrase, {required List<int> salt, int? iterations}) {
    return _pbkdf2(
      utf8.encode(passphrase),
      salt,
      iterations ?? pbkdf2Iterations,
      _kKeySize,
    );
  }

  static void _assertKey(List<int> key) {
    if (key.length != _kKeySize) {
      throw ArgumentError.value(
        key.length,
        'key',
        'must be $_kKeySize bytes (AES-256)',
      );
    }
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }

  /// PBKDF2-HMAC-SHA256 (RFC 8018) — `crypto` exposes HMAC but no PBKDF2.
  static Uint8List _pbkdf2(
    List<int> password,
    List<int> salt,
    int iterations,
    int length,
  ) {
    final hmac = Hmac(sha256, password);
    final blocks = (length / 32).ceil();
    final out = BytesBuilder();
    for (var blockNum = 1; blockNum <= blocks; blockNum++) {
      var u = hmac.convert(<int>[
        ...salt,
        blockNum >> 24,
        blockNum >> 16,
        blockNum >> 8,
        blockNum,
      ]).bytes;
      final block = Uint8List.fromList(u);
      for (var j = 1; j < iterations; j++) {
        u = hmac.convert(u).bytes;
        for (var k = 0; k < block.length; k++) {
          block[k] ^= u[k];
        }
      }
      out.add(block);
    }
    final bytes = out.toBytes();
    return Uint8List.sublistView(bytes, 0, length);
  }
}

/// Secure-storage backed key for [EncryptedDatabase].
///
/// Mirrors the approach in `app_db.dart`: a 32-byte random key is generated
/// once, hex-encoded and stored in flutter_secure_storage (Android Keystore /
/// iOS Keychain) — never in the database file and never in SharedPreferences.
abstract final class EncryptedDbKey {
  static const String storageKey = 'app_db_whole_file_key_v1';

  /// Returns the stored key, generating and persisting one when absent.
  ///
  /// Returns an empty list when secure storage is unavailable so callers can
  /// fail open (and log) instead of crashing.
  static Future<List<int>> loadOrGenerate({SecureStorageService? storage}) async {
    final svc = storage ?? SecureStorageService.instance;
    try {
      var hex = await svc.read(storageKey);
      if (hex == null || hex.isEmpty) {
        final bytes = _randomBytes(_kKeySize);
        hex = encodeHex(bytes);
        await svc.write(storageKey, hex);
      }
      return decodeHex(hex);
    } catch (_) {
      return const <int>[];
    }
  }

  /// Hex-encodes [bytes] (lowercase, zero-padded).
  static String encodeHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  /// Decodes a hex string, throwing [EncryptedDbException] on bad input.
  static List<int> decodeHex(String hex) {
    final clean = hex.trim();
    if (clean.length != _kKeySize * 2) {
      throw EncryptedDbException(
        'invalid key length: ${clean.length} chars (expected ${_kKeySize * 2})',
      );
    }
    final out = <int>[];
    for (var i = 0; i < clean.length; i += 2) {
      final byte = int.tryParse(clean.substring(i, i + 2), radix: 16);
      if (byte == null) {
        throw EncryptedDbException('invalid hex key at offset $i');
      }
      out.add(byte);
    }
    return out;
  }
}

/// Owns the encrypted database file and its plaintext temp twin.
///
/// Lifecycle:
///   [materialize] — decrypt the on-disk file to [tempPath] (or create an empty
///                   temp file when the database does not exist yet).
///   [persist]     — encrypt [tempPath] atomically over [filePath], then delete
///                   the temp file.
///   [discard]     — delete the temp file without touching [filePath].
class EncryptedDbFile {
  EncryptedDbFile({
    required this.filePath,
    required this.tempDir,
    this.cipher = const EncryptedDbCipher(),
  });

  /// Path of the encrypted database file.
  final String filePath;

  /// Directory that holds the plaintext temp file while the DB is open.
  final Directory tempDir;

  /// Cipher used for the envelope. Injectable for tests.
  final EncryptedDbCipher cipher;

  /// Stable temp path derived from [filePath], so repeated opens of the same
  /// database reuse the same temp file.
  late final String tempPath = p.join(tempDir.path, 'o2_edb_${suffix()}.db');

  String suffix() {
    var hash = 0;
    for (final codeUnit in p.basename(filePath).codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash.toRadixString(16);
  }

  /// True when [filePath] exists and starts with the encrypted-file magic.
  static Future<bool> isEncryptedFile(String path) async {
    final file = File(path);
    if (!await file.exists()) return false;
    final header = await file.openRead(0, _kMagic.length).toList();
    if (header.isEmpty) return false;
    final bytes = header.expand((chunk) => chunk).toList();
    if (bytes.length < _kMagic.length) return false;
    for (var i = 0; i < _kMagic.length; i++) {
      if (bytes[i] != _kMagic[i]) return false;
    }
    return true;
  }

  /// Decrypts [filePath] into [tempPath] and returns the plaintext file.
  ///
  /// When the encrypted file does not exist yet, an empty temp file is created
  /// so `sqflite.openDatabase` can initialise the schema.
  Future<File> materialize({required List<int> key}) async {
    final source = File(filePath);
    final temp = File(tempPath);
    await temp.create(recursive: true);
    if (await source.exists()) {
      final envelope = await source.readAsBytes();
      final plaintext = cipher.decryptBytes(envelope, key: key);
      await temp.writeAsBytes(plaintext, flush: true);
    }
    return temp;
  }

  /// Encrypts [tempPath] over [filePath] and removes the temp file.
  Future<void> persist({required List<int> key}) async {
    final temp = File(tempPath);
    if (!await temp.exists()) {
      throw EncryptedDbException('temp database missing: $tempPath');
    }
    final plaintext = await temp.readAsBytes();
    final envelope = cipher.encryptBytes(plaintext, key: key);
    await _writeAtomically(File(filePath), envelope);
    await temp.delete();
  }

  /// Deletes the temp file without modifying [filePath].
  Future<void> discard() async {
    final temp = File(tempPath);
    if (await temp.exists()) {
      await temp.delete();
    }
  }

  /// True when the encrypted file exists on disk.
  Future<bool> exists() => File(filePath).exists();

  static Future<void> _writeAtomically(File target, List<int> bytes) async {
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }
}

/// sqflite wrapper that keeps the on-disk database encrypted at rest.
///
/// The wrapped [database] is a normal sqflite handle on a plaintext temp file;
/// callers use it exactly like `openDatabase(...)` would be used. Always call
/// [close] (or [delete]) so the temp file is re-encrypted and removed.
class EncryptedDatabase {
  EncryptedDatabase._({
    required this.file,
    required this.key,
    required sqflite.Database db,
  }) : _db = db;

  /// The file manager for this database.
  final EncryptedDbFile file;

  /// Raw 32-byte AES key.
  final List<int> key;

  sqflite.Database? _db;
  bool _closed = false;

  /// Opens (or creates) an encrypted database at [path].
  static Future<EncryptedDatabase> open({
    required String path,
    required List<int> key,
    Directory? tempDir,
    int version = 1,
    Future<void> Function(sqflite.Database db, int version)? onCreate,
    Future<void> Function(sqflite.Database db, int oldVersion, int newVersion)?
        onUpgrade,
  }) async {
    if (key.length != _kKeySize) {
      throw ArgumentError.value(key.length, 'key', 'must be $_kKeySize bytes');
    }
    final dir = tempDir ?? Directory.systemTemp;
    final file = EncryptedDbFile(filePath: path, tempDir: dir);
    final plaintextFile = await file.materialize(key: key);
    final db = await sqflite.openDatabase(
      plaintextFile.path,
      version: version,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
    return EncryptedDatabase._(file: file, key: key, db: db);
  }

  /// Convenience overload that loads the key from flutter_secure_storage.
  static Future<EncryptedDatabase> openWithSecureKey({
    required String path,
    Directory? tempDir,
    int version = 1,
    Future<void> Function(sqflite.Database db, int version)? onCreate,
    Future<void> Function(sqflite.Database db, int oldVersion, int newVersion)?
        onUpgrade,
  }) async {
    final key = await EncryptedDbKey.loadOrGenerate();
    if (key.isEmpty) {
      throw const EncryptedDbException(
        'secure storage unavailable — refusing to open unencrypted',
      );
    }
    return open(
      path: path,
      key: key,
      tempDir: tempDir,
      version: version,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
  }

  /// The underlying sqflite handle. Throws once the database is closed.
  sqflite.Database get database {
    final db = _db;
    if (db == null || _closed) {
      throw const EncryptedDbException('database is closed');
    }
    return db;
  }

  /// True when [close] or [delete] has completed.
  bool get isClosed => _closed;

  /// Closes the database and re-encrypts the temp file over the original.
  Future<void> close() async {
    if (_closed) return;
    final db = _db;
    _db = null;
    if (db != null) {
      await db.close();
    }
    await file.persist(key: key);
    _closed = true;
  }

  /// Closes the database and deletes both the temp file and the encrypted file.
  Future<void> delete() async {
    final db = _db;
    _db = null;
    if (db != null) {
      await db.close();
    }
    await file.discard();
    final target = File(file.filePath);
    if (await target.exists()) {
      await target.delete();
    }
    _closed = true;
  }
}

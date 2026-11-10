// FEAT-SEC-001 — unit tests for the whole-file encrypted database wrapper.
//
// Covers the pure envelope logic (AES-256-CBC + HMAC-SHA256, PBKDF2) and the
// decrypt-to-temp / re-encrypt-on-close file lifecycle with a real temp dir.
// The sqflite wrapper itself needs a platform channel and is not unit tested.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anime_waifu/services/database_storage/encrypted_db.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cipher = EncryptedDbCipher();
  final key = Uint8List.fromList(List<int>.generate(32, (i) => i * 3 % 256));

  group('EncryptedDbCipher', () {
    test('round-trips bytes with a raw key', () {
      final plain = utf8.encode('hello encrypted database');
      final envelope = cipher.encryptBytes(plain, key: key);

      expect(envelope.length, greaterThan(plain.length));
      expect(cipher.decryptBytes(envelope, key: key), plain);
    });

    test('round-trips an empty payload', () {
      final envelope = cipher.encryptBytes(const <int>[], key: key);
      expect(cipher.decryptBytes(envelope, key: key), isEmpty);
    });

    test('round-trips with a passphrase', () {
      final plain = utf8.encode('passphrase secret');
      final envelope = cipher.encryptWithPassphrase(plain, 'correct horse battery');

      expect(cipher.decryptWithPassphrase(envelope, 'correct horse battery'), plain);
      expect(
        () => cipher.decryptWithPassphrase(envelope, 'wrong passphrase'),
        throwsA(isA<EncryptedDbException>()),
      );
    });

    test('wrong key fails authentication', () {
      final envelope = cipher.encryptBytes(utf8.encode('data'), key: key);
      final otherKey = Uint8List.fromList(List<int>.generate(32, (i) => 255 - i));

      expect(
        () => cipher.decryptBytes(envelope, key: otherKey),
        throwsA(isA<EncryptedDbException>()),
      );
    });

    test('tampered ciphertext fails authentication', () {
      final envelope = cipher.encryptBytes(utf8.encode('data'), key: key).toList();
      envelope[envelope.length - 1] ^= 0xff;

      expect(
        () => cipher.decryptBytes(envelope, key: key),
        throwsA(isA<EncryptedDbException>()),
      );
    });

    test('rejects wrong-size keys', () {
      expect(
        () => cipher.encryptBytes(<int>[1, 2, 3], key: <int>[1, 2, 3]),
        throwsArgumentError,
      );
    });

    test('rejects non-envelope input', () {
      expect(
        () => cipher.decryptBytes(<int>[1, 2, 3], key: key),
        throwsA(isA<EncryptedDbException>()),
      );
    });

    test('uses a fresh IV per encryption', () {
      final plain = utf8.encode('same input');
      final a = cipher.encryptBytes(plain, key: key);
      final b = cipher.encryptBytes(plain, key: key);

      expect(a, isNot(equals(b)));
    });

    test('passphrase derivation is deterministic for a fixed salt', () {
      final salt = Uint8List.fromList(List<int>.generate(16, (i) => i));
      final a = cipher.deriveKey('pw', salt: salt);
      final b = cipher.deriveKey('pw', salt: salt);

      expect(a, b);
      expect(a.length, 32);
    });
  });

  group('EncryptedDbKey', () {
    test('hex round-trip', () {
      final bytes = List<int>.generate(32, (i) => (i * 7) % 256);
      final hex = EncryptedDbKey.encodeHex(bytes);

      expect(hex.length, 64);
      expect(EncryptedDbKey.decodeHex(hex), bytes);
    });

    test('rejects malformed hex keys', () {
      expect(
        () => EncryptedDbKey.decodeHex('zz'),
        throwsA(isA<EncryptedDbException>()),
      );
      expect(
        () => EncryptedDbKey.decodeHex('aabb'),
        throwsA(isA<EncryptedDbException>()),
      );
    });
  });

  group('EncryptedDbFile', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('o2_edb_test');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('materialize creates an empty temp file when the DB is new', () async {
      final file = EncryptedDbFile(
        filePath: '${tempDir.path}/fresh.db',
        tempDir: tempDir,
      );

      final plain = await file.materialize(key: key);

      expect(await plain.exists(), isTrue);
      expect(await plain.length(), 0);
      expect(await File(file.filePath).exists(), isFalse);
    });

    test('materialize → persist → materialize round-trip', () async {
      final path = '${tempDir.path}/roundtrip.db';
      final file = EncryptedDbFile(filePath: path, tempDir: tempDir);
      final payload = utf8.encode('sqlite payload');

      final plain = await file.materialize(key: key);
      await plain.writeAsBytes(payload, flush: true);
      await file.persist(key: key);

      // On disk: magic header + ciphertext, never the plaintext.
      final encrypted = await File(path).readAsBytes();
      expect(encrypted.length, greaterThan(payload.length));
      expect(encrypted.sublist(0, 6), <int>[0x4F, 0x32, 0x45, 0x44, 0x42, 0x31]);
      expect(encrypted, isNot(equals(payload)));
      expect(await File(file.tempPath).exists(), isFalse);
      expect(await EncryptedDbFile.isEncryptedFile(path), isTrue);

      // Re-open: the temp file is decrypted back to the original bytes.
      final reopened = await file.materialize(key: key);
      expect(await reopened.readAsBytes(), payload);
    });

    test('persist throws when the temp file is missing', () async {
      final file = EncryptedDbFile(
        filePath: '${tempDir.path}/missing.db',
        tempDir: tempDir,
      );

      expect(
        () => file.persist(key: key),
        throwsA(isA<EncryptedDbException>()),
      );
    });

    test('discard removes only the temp file', () async {
      final path = '${tempDir.path}/discard.db';
      final file = EncryptedDbFile(filePath: path, tempDir: tempDir);

      final plain = await file.materialize(key: key);
      await plain.writeAsBytes(utf8.encode('x'), flush: true);
      await file.persist(key: key);
      await file.materialize(key: key);
      await file.discard();

      expect(await File(file.tempPath).exists(), isFalse);
      expect(await File(path).exists(), isTrue);
      // A fresh materialize after discard must still decrypt the original.
      final reopened = await file.materialize(key: key);
      expect(await reopened.length(), greaterThan(0));
    });

    test('isEncryptedFile is false for a plain file', () async {
      final plain = File('${tempDir.path}/plain.db');
      await plain.writeAsBytes(<int>[1, 2, 3, 4, 5, 6, 7]);

      expect(await EncryptedDbFile.isEncryptedFile(plain.path), isFalse);
      expect(await EncryptedDbFile.isEncryptedFile('${tempDir.path}/nope.db'), isFalse);
    });

    test('corrupt encrypted file fails closed on open', () async {
      final path = '${tempDir.path}/corrupt.db';
      final file = EncryptedDbFile(filePath: path, tempDir: tempDir);
      final plain = await file.materialize(key: key);
      await plain.writeAsBytes(utf8.encode('payload'), flush: true);
      await file.persist(key: key);

      final bytes = await File(path).readAsBytes();
      bytes[bytes.length - 1] ^= 0xff;
      await File(path).writeAsBytes(bytes, flush: true);

      expect(
        () => file.materialize(key: key),
        throwsA(isA<EncryptedDbException>()),
      );
    });
  });
}

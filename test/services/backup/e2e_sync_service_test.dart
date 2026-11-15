// FEAT-SEC-003 — unit tests for the E2E encrypted sync service.
//
// Covers the AES-256-CBC + HMAC envelope, QR chunking/reassembly, capacity
// limits, merge semantics and the local-store application. The camera and
// share sheet are UI concerns and are exercised in the page widget test.

import 'dart:convert';
import 'dart:io';

import 'package:anime_waifu/services/backup/e2e_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const passphrase = 'correct horse battery staple';

  group('E2eSyncService crypto', () {
    test('encrypt/decrypt round-trip', () {
      final payload = E2eSyncService.encryptArchive(utf8.encode('{"a":1}'), passphrase);

      expect(payload.startsWith('O2E2E1:'), isTrue);
      expect(utf8.decode(E2eSyncService.decryptArchive(payload, passphrase)), '{"a":1}');
    });

    test('wrong passphrase throws', () {
      final payload = E2eSyncService.encryptArchive(utf8.encode('secret'), passphrase);

      expect(
        () => E2eSyncService.decryptArchive(payload, 'wrong passphrase'),
        throwsA(isA<E2eSyncException>()),
      );
    });

    test('tampered payload throws', () {
      final payload = E2eSyncService.encryptArchive(utf8.encode('secret'), passphrase);
      final body = payload.substring('O2E2E1:'.length);
      final bytes = base64Decode(body);
      bytes[bytes.length - 1] ^= 0xff;
      final tampered = 'O2E2E1:${base64Encode(bytes)}';

      expect(
        () => E2eSyncService.decryptArchive(tampered, passphrase),
        throwsA(isA<E2eSyncException>()),
      );
    });

    test('malformed payload throws', () {
      expect(
        () => E2eSyncService.decryptArchive('not-a-sync-payload', passphrase),
        throwsA(isA<E2eSyncException>()),
      );
      expect(
        () => E2eSyncService.decryptArchive('O2E2E1:!!!not-base64!!!', passphrase),
        throwsA(isA<E2eSyncException>()),
      );
    });

    test('empty passphrase is rejected', () {
      expect(
        () => E2eSyncService.encryptArchive(<int>[1], ''),
        throwsArgumentError,
      );
    });

    test('importArchive decodes a JSON archive', () {
      final archive = E2eSyncService.buildSyncArchive(
        profile: <String, dynamic>{'name': 'A'},
        chat: const <Map<String, dynamic>>[],
        affection: const <String, dynamic>{},
        settings: const <String, dynamic>{},
      );
      final payload = E2eSyncService.encryptArchive(
        utf8.encode(jsonEncode(archive)),
        passphrase,
      );

      final imported = E2eSyncService.importArchive(
        payload: payload,
        passphrase: passphrase,
      );

      expect(imported['profile'], <String, dynamic>{'name': 'A'});
      expect(imported['syncType'], 'e2e_device_transfer');
    });
  });

  group('E2eSyncService transfer code', () {
    test('generates 6-character codes from the unambiguous alphabet', () {
      final code = E2eSyncService.generateTransferCode();

      expect(code.length, 6);
      expect(RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]+$').hasMatch(code), isTrue);
    });
  });

  group('E2eSyncService QR chunking', () {
    test('small payload fits a single QR code', () {
      final payload = E2eSyncService.encryptArchive(utf8.encode('small'), passphrase);
      final chunks = E2eSyncService.chunkForQr(payload, transferCode: 'ABC123');

      expect(chunks.length, 1);
      expect(chunks.first.length, lessThanOrEqualTo(kE2eMaxQrPayloadBytes));
      expect(E2eSyncService.fitsSingleQr(payload), isTrue);

      final parsed = E2eSyncService.parseScannedChunk(chunks.first);
      expect(parsed.transferCode, 'ABC123');
      expect(parsed.index, 1);
      expect(parsed.total, 1);

      expect(
        E2eSyncService.reassembleQrChunks(chunks, transferCode: 'ABC123'),
        payload,
      );
    });

    test('large payload splits into chunks within capacity and reassembles', () {
      final big = List<int>.generate(20000, (i) => i % 251);
      final payload = E2eSyncService.encryptArchive(big, passphrase);
      final chunks = E2eSyncService.chunkForQr(payload, transferCode: 'XYZ789');

      expect(chunks.length, greaterThan(1));
      expect(E2eSyncService.fitsSingleQr(payload), isFalse);
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(kE2eMaxQrPayloadBytes));
        final parsed = E2eSyncService.parseScannedChunk(chunk);
        expect(parsed.transferCode, 'XYZ789');
        expect(parsed.index, greaterThanOrEqualTo(1));
        expect(parsed.total, chunks.length);
      }

      // Order-independent and duplicate-tolerant.
      final shuffled = <String>[...chunks]..shuffle();
      expect(
        E2eSyncService.reassembleQrChunks(
          <String>[...shuffled, chunks.first],
          transferCode: 'XYZ789',
        ),
        payload,
      );
      expect(
        E2eSyncService.decryptArchive(payload, passphrase),
        big,
      );
    });

    test('ignores chunks from another transfer code', () {
      final payload = E2eSyncService.encryptArchive(utf8.encode('x'), passphrase);
      final chunks = E2eSyncService.chunkForQr(payload, transferCode: 'ABC123');

      expect(
        () => E2eSyncService.reassembleQrChunks(chunks, transferCode: 'OTHER99'),
        throwsA(isA<E2eSyncException>()),
      );
    });

    test('missing chunks throw', () {
      final payload = E2eSyncService.encryptArchive(
        List<int>.generate(5000, (i) => i),
        passphrase,
      );
      final chunks = E2eSyncService.chunkForQr(payload, transferCode: 'ABC123');
      expect(chunks.length, greaterThan(2));

      expect(
        () => E2eSyncService.reassembleQrChunks(
          chunks.sublist(0, chunks.length - 1),
          transferCode: 'ABC123',
        ),
        throwsA(isA<E2eSyncException>()),
      );
    });

    test('parse rejects malformed scans', () {
      expect(
        () => E2eSyncService.parseScannedChunk('hello'),
        throwsA(isA<E2eSyncException>()),
      );
      expect(
        () => E2eSyncService.parseScannedChunk('O2E2E1:ABC123:1/2'),
        throwsA(isA<E2eSyncException>()),
      );
      expect(
        () => E2eSyncService.parseScannedChunk('O2E2E1:ABC123:x/y:aaa'),
        throwsA(isA<E2eSyncException>()),
      );
      expect(
        () => E2eSyncService.parseScannedChunk('O2E2E1:ABC123:2/1:aaa'),
        throwsA(isA<E2eSyncException>()),
      );
      expect(
        () => E2eSyncService.parseScannedChunk('O2E2E1:ABC123:1/2:'),
        throwsA(isA<E2eSyncException>()),
      );
    });
  });

  group('E2eSyncService merge', () {
    Map<String, dynamic> current() => E2eSyncService.buildLocalArchive(
          profile: <String, dynamic>{'name': 'old', 'theme': 'dark'},
          chat: <Map<String, dynamic>>[
            <String, dynamic>{'id': 'm1', 'text': 'hi', 'timestamp': 100},
            <String, dynamic>{'id': 'm2', 'text': 'old', 'timestamp': 200},
          ],
          affection: <String, dynamic>{'points': 10},
          settings: <String, dynamic>{'lang': 'en'},
        );

    Map<String, dynamic> incoming() => E2eSyncService.buildSyncArchive(
          profile: <String, dynamic>{'name': 'new', 'age': '3'},
          chat: <Map<String, dynamic>>[
            <String, dynamic>{'id': 'm2', 'text': 'newer', 'timestamp': 300},
            <String, dynamic>{'id': 'm3', 'text': 'added', 'timestamp': 400},
          ],
          affection: <String, dynamic>{'points': 20},
          settings: <String, dynamic>{'lang': 'ja', 'units': 'metric'},
        );

    test('incoming wins merges maps and replaces same-id chat', () {
      final result = E2eSyncService.mergeArchive(
        incoming: incoming(),
        current: current(),
      );

      expect(
        result.merged['profile'],
        <String, dynamic>{'name': 'new', 'theme': 'dark', 'age': '3'},
      );
      expect(
        result.merged['settings'],
        <String, dynamic>{'lang': 'ja', 'units': 'metric'},
      );
      expect(result.merged['affection'], <String, dynamic>{'points': 20});

      final chat = result.merged['chat'] as List<dynamic>;
      expect(chat.length, 3);
      // Sorted by timestamp: m1(100), m2(300), m3(400).
      expect((chat[1] as Map<String, dynamic>)['text'], 'newer');

      expect(result.chatMessagesMerged, 2);
      expect(result.chatMessagesSkipped, 0);
      expect(result.profileKeysMerged, 2);
      expect(result.settingsKeysMerged, 2);
      expect(result.affectionFieldsMerged, 1);
    });

    test('local wins keeps local values and skips duplicates', () {
      final result = E2eSyncService.mergeArchive(
        incoming: incoming(),
        current: current(),
        strategy: E2eMergeStrategy.localWins,
      );

      // localWins: local values win, incoming-only keys are still added.
      expect(
        result.merged['profile'],
        <String, dynamic>{'name': 'old', 'theme': 'dark', 'age': '3'},
      );
      expect(result.chatMessagesMerged, 1); // m3 added
      expect(result.chatMessagesSkipped, 1); // m2 kept local
      expect((result.merged['chat'] as List<dynamic>).length, 3);
    });

    test('keep newest replaces only when the incoming message is newer', () {
      final result = E2eSyncService.mergeArchive(
        incoming: incoming(),
        current: current(),
        strategy: E2eMergeStrategy.keepNewest,
      );

      expect(result.chatMessagesMerged, 2); // m2 newer + m3 added
      expect((result.merged['chat'] as List<dynamic>).length, 3);
    });

    test('handles empty and missing sections', () {
      final result = E2eSyncService.mergeArchive(
        incoming: incoming(),
        current: E2eSyncService.buildLocalArchive(
          profile: const <String, dynamic>{},
          chat: const <Map<String, dynamic>>[],
          affection: const <String, dynamic>{},
          settings: const <String, dynamic>{},
        ),
      );

      expect(result.chatMessagesMerged, 2);
      expect((result.merged['chat'] as List<dynamic>).length, 2);
    });
  });

  group('E2eSyncService file round-trip', () {
    test('exportEncrypted writes a .sync file that importFromFile decrypts', () async {
      final dir = await Directory.systemTemp.createTemp('o2_e2e_test');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final archive = E2eSyncService.buildSyncArchive(
        profile: <String, dynamic>{'name': 'Alice'},
        chat: <Map<String, dynamic>>[
          <String, dynamic>{'id': 'm1', 'text': 'hello', 'timestamp': 1},
        ],
        affection: const <String, dynamic>{},
        settings: const <String, dynamic>{},
      );
      final result = await E2eSyncService.exportEncrypted(
        archive: archive,
        passphrase: passphrase,
        transferCode: 'ABC123',
        directory: dir.path,
      );

      expect(result.file.path.endsWith('.sync'), isTrue);
      expect(await result.file.exists(), isTrue);
      expect(result.chunks, isNotEmpty);

      final imported = await E2eSyncService.importFromFile(result.file, passphrase);
      expect(imported['profile'], <String, dynamic>{'name': 'Alice'});
    });
  });

  group('E2eSyncService local store application', () {
    test('applyMergeToLocalStores writes profile, settings and chat cache', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.reset();

      final current = E2eSyncService.buildLocalArchive(
        profile: const <String, dynamic>{},
        chat: const <Map<String, dynamic>>[],
        affection: const <String, dynamic>{},
        settings: const <String, dynamic>{},
      );
      final incoming = E2eSyncService.buildSyncArchive(
        profile: <String, dynamic>{'user_profile_name': 'Alice'},
        chat: <Map<String, dynamic>>[
          <String, dynamic>{'id': 'm1', 'text': 'hello', 'timestamp': 1},
        ],
        affection: <String, dynamic>{'points': 42},
        settings: <String, dynamic>{'theme': 'dark'},
      );
      final result = E2eSyncService.mergeArchive(
        incoming: incoming,
        current: current,
      );

      await E2eSyncService.applyMergeToLocalStores(result);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_profile_name'), 'Alice');
      expect(prefs.getString('theme'), 'dark');

      final cache = prefs.getString('local_chat_cache_v1');
      expect(cache, isNotNull);
      final decoded = jsonDecode(cache!) as List<dynamic>;
      expect(decoded.length, 1);

      expect(PrefsCache.getInt('e2e_affection_points'), 42);

      PrefsCache.reset();
    });
  });
}

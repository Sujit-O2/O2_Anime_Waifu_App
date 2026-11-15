/// FEAT-SEC-001/03 + AUDIT TASK-03020 — Offline-First Database Integration Tests.
///
/// Covers: local CRUD, offline queue persistence (survives dispose/re-init),
/// vector-clock conflict resolution, online↔offline sync flow, dead-letter
/// recovery, and tombstone clearance on confirmed delete.
///
/// Dependencies (Connectivity, InternetDoctor, SQLite via AppDB, PrefsCache)
/// are exercised as the service would see them at runtime. A permanent-failure
/// drill is triggered through the in-service `_simulateCloudSync` validation
/// hook (payload `triggerSyncError: 'permanent'` → 400 → dead-letter).
library;

import 'package:anime_waifu/services/database_storage/offline_first_database_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Initialize the FFI SQLite factory before any AppDB usage in this test run.
/// AppDB (and OfflineFirstDatabaseService) call `sqflite_plain.getDatabasesPath()`,
/// which needs a global SQLite factory; without it the queries fail with
/// `databaseFactory not initialized`.
void _initFFI() {
  databaseFactory = databaseFactoryFfi;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferences.setMockInitialValues({});
  _initFFI();

  late OfflineFirstDatabaseService svc;

  setUp(() async {
    // Fresh state per test: dispose the shared singleton, reset the persisted
    // queue/state, and then re-init the service so test cases never leak queued
    // sync records into one another.
    svc = OfflineFirstDatabaseService();
    await svc.dispose();
    await svc.reset();
    await svc.initialize();
  });

  // BUILD helpers.
  const _userA = 'node_a';
  const _userB = 'node_b';

  // ── Local CRUD ───────────────────────────────────────────────────────────
  group('Local CRUD', () {
    test('can set, get and query a record', () async {
      await svc.setLocal(
        collection: 'chat',
        docId: 'msg_1',
        data: {'text': 'hello', 'channel': 'danbooru'},
      );

      final fetched = await svc.getLocal(collection: 'chat', docId: 'msg_1');
      expect(fetched!['text'], 'hello');
      expect(fetched['channel'], 'danbooru');
      expect(fetched['isSynced'], false);

      // Index-backed query with where filter.
      final all = await svc.queryLocal(collection: 'chat');
      expect(all.length, 1);
      expect(all.first['text'], 'hello');

      final filtered = await svc.queryLocal(
        collection: 'chat',
        where: {'channel': 'danbooru'},
      );
      expect(filtered.length, 1);
    });

    test('queryLocal returns empty when collection is empty', () async {
      final out = await svc.queryLocal(collection: 'nope');
      expect(out, isEmpty);
      expect(await svc.getLocal(collection: 'nope', docId: 'x'), isNull);
    });

    test('deleteLocal leaves a tombstone until sync confirms', () async {
      await svc.setLocal(
        collection: 'vault',
        docId: 'sec',
        data: {'key': 'val'},
      );
      await svc.deleteLocal(collection: 'vault', docId: 'sec');
      expect(await svc.getLocal(collection: 'vault', docId: 'sec'), isNull);
      // Tombstone still present (ghost-data guard until server confirms).
      final stats = await svc.getStatistics();
      expect(stats['tombstones'], 1);
      expect((stats['collections'] as List).contains('vault'), true);
    });
  });

  // ── Sync when offline ────────────────────────────────────────────────────
  group('Offline sync queue', () {
    test('queues a record when the device is offline', () async {
      await svc.setOnlineStatus(false);
      await svc.setLocal(
        collection: 'chat',
        docId: 'offline_1',
        data: {'text': 'offline msg'},
      );
      // Queued, NOT synced yet.
      final stats = await svc.getStatistics();
      expect(stats['pending_syncs'], 1);
      expect(stats['is_online'], false);
      final _offFetched = await svc.getLocal(
        collection: 'chat',
        docId: 'offline_1',
      );
      expect(_offFetched!['isSynced'], false);
    });

    test('syncPendingData fails cleanly when offline', () async {
      await svc.setOnlineStatus(false);
      await svc.setLocal(collection: 'chat', docId: 'x', data: {'a': 1});
      final result = await svc.syncPendingData();
      expect(result.success, false);
      expect(result.synced, 0);
      expect(result.failed, 1);
      expect(result.errors, contains('Device is offline'));
    });

    test('replays queued sync after re-init (survives boot)', () async {
      // Queue a record while offline.
      await svc.setOnlineStatus(false);
      await svc.setLocal(
        collection: 'chat',
        docId: 'replay_1',
        data: {'text': 'replay me'},
      );
      expect((await svc.getStatistics())['pending_syncs'], 1);

      // Dispose + re-init must restore the pending queue from disk.
      await svc.dispose();
      await svc.initialize();

      // Offline still → queue must be restored, not lost.
      await svc.setOnlineStatus(false);
      expect((await svc.getStatistics())['pending_syncs'], 1);
      expect(
        (await svc.getLocal(
          collection: 'chat',
          docId: 'replay_1',
        ))!['data']['text'],
        'replay me',
      );
      expect((await svc.getStatistics())['pending_syncs'], 1);
    });

    test('syncs pending records when online and clears queue', () async {
      // Queue while offline.
      await svc.setOnlineStatus(false);
      await svc.setLocal(
        collection: 'chat',
        docId: 'sync_1',
        data: {'text': 'sync me'},
      );
      expect((await svc.getStatistics())['pending_syncs'], 1);

      // Now online → syncPendingData processes it.
      await svc.setOnlineStatus(true);
      final result = await svc.syncPendingData();
      expect(result.success, true);
      expect(result.synced, 1);
      expect(result.failed, 0);
      expect(
        (await svc.getLocal(collection: 'chat', docId: 'sync_1'))!['isSynced'],
        true,
      );
      expect((await svc.getStatistics())['pending_syncs'], 0);
    });
  });

  // ── Conflict resolution (vector clock) ───────────────────────────────────
  group('Vector-clock conflict resolution', () {
    test(
      'resolveConflict picks remote when remote happened-after local',
      () async {
        final local = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'local version'},
          timestamp: DateTime.now(),
          vectorClock: {'node_a': 1},
          serverTimestamp: DateTime(2026, 11, 10),
          lastWriter: _userA,
        );
        final remote = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'remote version'},
          timestamp: DateTime.now(),
          vectorClock: {'node_b': 1, 'node_a': 1},
          serverTimestamp: DateTime(2026, 11, 10),
          lastWriter: _userB,
        );
        // remote has node_b:1 AND node_a:1 → happened-after node_a:1 alone.
        final winner = svc.resolveConflict(local, remote);
        expect(winner.data['text'], 'remote version');
      },
    );

    test(
      'resolveConflict keeps local when local happened-after remote',
      () async {
        final local = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'local newer'},
          timestamp: DateTime.now(),
          vectorClock: {'node_a': 1, 'node_b': 1},
          serverTimestamp: DateTime(2026, 11, 10),
          lastWriter: _userA,
        );
        final remote = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'remote older'},
          timestamp: DateTime.now(),
          vectorClock: {'node_b': 1},
          serverTimestamp: DateTime(2026, 11, 10),
          lastWriter: _userB,
        );
        // local clock has node_b:1 in addition to node_a:1 → local wins.
        final winner = svc.resolveConflict(local, remote);
        expect(winner.data['text'], 'local newer');
      },
    );

    test(
      'resolveConflict falls back to serverTimestamp when clocks concurrent',
      () async {
        final local = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'local'},
          timestamp: DateTime.now(),
          vectorClock: {'node_a': 1},
          serverTimestamp: DateTime(2026, 11, 9),
          lastWriter: _userA,
        );
        final remote = LocalRecord(
          collection: 'chat',
          docId: 'conf',
          data: {'text': 'remote'},
          timestamp: DateTime.now(),
          vectorClock: {'node_b': 1},
          serverTimestamp: DateTime(2026, 11, 10),
          lastWriter: _userB,
        );
        // Concurrent clocks → serverTimestamp decides (remote newer).
        final winner = svc.resolveConflict(local, remote);
        expect(winner.data['text'], 'remote');
      },
    );
  });

  // ── Dead-letter + error handling ─────────────────────────────────────────
  group('Dead-letter + error handling', () {
    test('permanent sync error moves record to dead letters', () async {
      // Queue a record while offline.
      await svc.setOnlineStatus(false);
      await svc.setLocal(
        collection: 'chat',
        docId: 'dead_1',
        data: {'triggerSyncError': 'permanent', 'text': 'will die'},
      );
      await svc.setOnlineStatus(true);

      final result = await svc.syncPendingData();
      // Permanent error → dead-lettered, not retried.
      expect(result.success, false);
      expect(result.failed, 1);
      final stats = await svc.getStatistics();
      expect(stats['local_records'], 1);
      expect(stats['dead_letters'], 1);
    });

    test('tombstone cleared for confirmed delete on sync', () async {
      await svc.setLocal(collection: 'chat', docId: 'del_me', data: {'x': 1});
      await svc.setOnlineStatus(false);
      await svc.deleteLocal(collection: 'chat', docId: 'del_me');
      await svc.setOnlineStatus(true);

      final result = await svc.syncPendingData();
      expect(result.success, true);

      // Tombstone cleared after confirm delete.
      final stats = await svc.getStatistics();
      expect(stats['tombstones'], 0);
    });
  });

  // ── Collection watch stream ─────────────────────────────────────────────
  group('Collection watch stream', () {
    test('watchCollection emits initial snapshot to listeners', () async {
      final snapshots = <List<Map<String, dynamic>>>[];
      final stream = svc.watchCollection('chat');
      final sub = stream.listen(snapshots.add);
      // Create a record to trigger a snapshot.
      await svc.setLocal(collection: 'chat', docId: 'w1', data: {'v': 1});
      expect(snapshots.length, 1);
      expect(snapshots.first.length, 1);
      await sub.cancel();
    });

    test('watchCollection reflects setLocal after listen starts', () async {
      final snapshots = <List<Map<String, dynamic>>>[];
      final stream = svc.watchCollection('chat');
      // Listen first.
      final sub = stream.listen(snapshots.add);
      await svc.setLocal(collection: 'chat', docId: 'w2', data: {'v': 2});
      await Future.delayed(const Duration(milliseconds: 100));
      expect(snapshots.length, 1);
      expect(snapshots.first.length, 1);
      await sub.cancel();
    });
  });

  // ── Statistics ──────────────────────────────────────────────────────────
  group('Statistics', () {
    test('getStatistics reflects current store shape', () async {
      expect((await svc.getStatistics())['local_records'], 0);
      await svc.setLocal(collection: 'stats', docId: 't1', data: {'v': 1});
      final stats = await svc.getStatistics();
      expect(stats['local_records'], 1);
      expect(stats['pending_syncs'], 0);
      expect(stats['collections'], contains('stats'));
    });
  });
}

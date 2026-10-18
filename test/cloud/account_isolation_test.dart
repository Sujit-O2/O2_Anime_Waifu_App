import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/cloud/offline_conflict_resolver.dart';

void main() {
  setUp(() {
    OfflineConflictResolver.instance.reset();
  });

  group('Firebase Cloud Data Integration (FIREBASE-015)', () {
    group('Account Isolation', () {
      test('Allows authorized access when active user matches resource owner', () {
        final resolver = OfflineConflictResolver.instance;

        expect(
          () => resolver.enforceAccountIsolation(
            activeUserId: 'user_alice_123',
            resourceOwnerId: 'user_alice_123',
            resourceDescription: 'chat_history/msg_001',
          ),
          returnsNormally,
        );
      });

      test('Blocks unauthorized access and throws AccountIsolationException on cross-user breach', () {
        final resolver = OfflineConflictResolver.instance;

        expect(
          () => resolver.enforceAccountIsolation(
            activeUserId: 'user_bob_456',
            resourceOwnerId: 'user_alice_123',
            resourceDescription: 'preferences/sensitive_tokens',
          ),
          throwsA(isA<AccountIsolationException>().having(
            (e) => e.activeUserId,
            'activeUserId',
            'user_bob_456',
          ).having(
            (e) => e.targetUserId,
            'targetUserId',
            'user_alice_123',
          )),
        );
      });

      test('Refuses to reconcile sync conflicts across disparate account owners', () {
        final resolver = OfflineConflictResolver.instance;

        final aliceRecord = SyncRecord<String>(
          id: 'doc_1',
          ownerUserId: 'user_alice',
          data: 'Alice Data',
          updatedAt: DateTime(2026, 10, 18, 10, 0),
          version: 1,
        );

        final bobRecord = SyncRecord<String>(
          id: 'doc_1',
          ownerUserId: 'user_bob',
          data: 'Bob Data',
          updatedAt: DateTime(2026, 10, 18, 11, 0),
          version: 2,
        );

        expect(
          () => resolver.resolve(localRecord: aliceRecord, remoteRecord: bobRecord),
          throwsA(isA<AccountIsolationException>()),
        );
      });
    });

    group('Sync Conflict Resolution', () {
      test('Last-Write-Wins selects local record when local timestamp is newer', () {
        final resolver = OfflineConflictResolver.instance;

        final local = SyncRecord<Map<String, dynamic>>(
          id: 'profile_settings',
          ownerUserId: 'user_alice',
          data: {'theme': 'dark', 'fontScale': 1.2},
          updatedAt: DateTime(2026, 10, 18, 14, 30),
          version: 3,
        );

        final remote = SyncRecord<Map<String, dynamic>>(
          id: 'profile_settings',
          ownerUserId: 'user_alice',
          data: {'theme': 'light', 'fontScale': 1.0},
          updatedAt: DateTime(2026, 10, 18, 14, 0),
          version: 2,
        );

        final result = resolver.resolve(
          localRecord: local,
          remoteRecord: remote,
          strategy: SyncConflictStrategy.lastWriteWins,
        );

        expect(result.data['theme'], 'dark');
        expect(result.version, 3);
      });

      test('Last-Write-Wins selects remote record when remote timestamp is newer', () {
        final resolver = OfflineConflictResolver.instance;

        final local = SyncRecord<String>(
          id: 'note_1',
          ownerUserId: 'user_alice',
          data: 'Local text',
          updatedAt: DateTime(2026, 10, 18, 10, 0),
          version: 1,
        );

        final remote = SyncRecord<String>(
          id: 'note_1',
          ownerUserId: 'user_alice',
          data: 'Remote text edited on second device',
          updatedAt: DateTime(2026, 10, 18, 11, 0),
          version: 2,
        );

        final result = resolver.resolve(
          localRecord: local,
          remoteRecord: remote,
          strategy: SyncConflictStrategy.lastWriteWins,
        );

        expect(result.data, 'Remote text edited on second device');
        expect(result.version, 2);
      });

      test('Explicit remoteWins and localWins strategies are respected', () {
        final resolver = OfflineConflictResolver.instance;

        final local = SyncRecord<int>(
          id: 'counter',
          ownerUserId: 'user_alice',
          data: 10,
          updatedAt: DateTime(2026, 10, 18, 12, 0),
          version: 2,
        );

        final remote = SyncRecord<int>(
          id: 'counter',
          ownerUserId: 'user_alice',
          data: 20,
          updatedAt: DateTime(2026, 10, 18, 10, 0),
          version: 1,
        );

        final forceRemote = resolver.resolve(
          localRecord: local,
          remoteRecord: remote,
          strategy: SyncConflictStrategy.remoteWins,
        );
        expect(forceRemote.data, 20);

        final forceLocal = resolver.resolve(
          localRecord: local,
          remoteRecord: remote,
          strategy: SyncConflictStrategy.localWins,
        );
        expect(forceLocal.data, 10);
      });

      test('Tombstone deletion always takes precedence over outdated edits', () {
        final resolver = OfflineConflictResolver.instance;

        final localTombstone = SyncRecord<String>(
          id: 'routine_99',
          ownerUserId: 'user_alice',
          data: '',
          updatedAt: DateTime(2026, 10, 18, 15, 0),
          version: 5,
          isDeleted: true,
        );

        final remoteStaleEdit = SyncRecord<String>(
          id: 'routine_99',
          ownerUserId: 'user_alice',
          data: 'Active routine title',
          updatedAt: DateTime(2026, 10, 18, 14, 0),
          version: 4,
          isDeleted: false,
        );

        final result = resolver.resolve(
          localRecord: localTombstone,
          remoteRecord: remoteStaleEdit,
        );

        expect(result.isDeleted, isTrue);
      });
    });

    group('Deletion Propagation', () {
      test('Propagates account deletion cascade, cleans local resources, and marks tombstones', () {
        final resolver = OfflineConflictResolver.instance;
        final deletedKeys = <String>[];

        final resourcesToPurge = [
          'profile',
          'chat_messages',
          'routines_v1',
          'game_scores',
        ];

        final purged = resolver.propagateAccountDeletion(
          activeUserId: 'user_alice',
          targetUserId: 'user_alice',
          resourceKeys: resourcesToPurge,
          onPurgeLocalResource: (key) => deletedKeys.add(key),
        );

        expect(purged.length, 4);
        expect(deletedKeys, equals(resourcesToPurge));

        // Verify tombstones registered to prevent resurrection
        expect(resolver.isTombstoned('user_alice', 'profile'), isTrue);
        expect(resolver.isTombstoned('user_alice', 'routines_v1'), isTrue);
        expect(resolver.isTombstoned('user_alice', 'unrelated_key'), isFalse);
      });

      test('Blocks unauthorized account deletion attempt targeting different user', () {
        final resolver = OfflineConflictResolver.instance;

        expect(
          () => resolver.propagateAccountDeletion(
            activeUserId: 'attacker_user',
            targetUserId: 'victim_user',
            resourceKeys: ['private_vault'],
            onPurgeLocalResource: (_) {},
          ),
          throwsA(isA<AccountIsolationException>()),
        );
      });
    });
  });
}

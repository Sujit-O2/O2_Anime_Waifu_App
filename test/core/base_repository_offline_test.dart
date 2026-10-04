import 'dart:convert';

import 'package:anime_waifu/core/base_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

class _FakeItem {
  final String name;
  final int count;

  const _FakeItem({required this.name, required this.count});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _FakeItem &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          count == other.count;

  @override
  int get hashCode => Object.hash(name, count);

  @override
  String toString() => '_FakeItem(name: $name, count: $count)';
}

/// In-memory fake: overrides Firestore mapping, never touches the network
/// when offline. Firestore is injected as a mock so the constructor never
/// hits `FirebaseFirestore.instance`.
class _FakeOfflineRepository extends OfflineCapableRepository<_FakeItem> {
  _FakeOfflineRepository({
    required super.collectionName,
    FirebaseFirestore? firestore,
  }) : super(firestore: firestore ?? _MockFirestore());

  @override
  _FakeItem fromFirestore(Map<String, dynamic> data) {
    final name = data['name'];
    if (name is! String) {
      throw const FormatException('invalid name');
    }
    final count = data['count'];
    return _FakeItem(
      name: name,
      count: count is num ? count.toInt() : 0,
    );
  }

  @override
  Map<String, dynamic> toFirestore(_FakeItem item) {
    return <String, dynamic>{
      'name': item.name,
      'count': item.count,
    };
  }
}

String _cacheKey(String collection) => 'offline_cache_$collection';

/// Polls until [repo] reports [expectedSize], or times out (assertion fails
/// via the caller's expect). Needed because the constructor restores via
/// `unawaited(_restoreOfflineCache())`.
Future<void> _waitForCacheSize(
  _FakeOfflineRepository repo,
  int expectedSize,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (DateTime.now().isBefore(deadline)) {
    if (repo.getOfflineCacheSize() == expectedSize) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Gives the constructor's async `_restoreOfflineCache` a chance to run when
/// we expect the cache to stay empty (polling would return immediately).
Future<void> _settleRestore() async {
  await Future<void>.delayed(const Duration(milliseconds: 200));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OfflineCapableRepository offline-cache persistence', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('offline create persists cache to SharedPreferences', () async {
      const collection = 'offline_persist';
      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();
      repo.setOnlineStatus(false);

      const item = _FakeItem(name: 'zero-two', count: 42);
      final result = await repo.create(item);

      expect(result.isSuccess, isTrue);
      final tempId = result.data;
      expect(tempId, isNotNull);
      expect(tempId, startsWith('offline_'));
      expect(repo.getOfflineCacheSize(), 1);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(collection));
      expect(raw, isNotNull);

      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded, hasLength(1));
      expect(decoded, contains(tempId));

      final inner = jsonDecode(decoded[tempId] as String) as Map<String, dynamic>;
      expect(inner['name'], 'zero-two');
      expect(inner['count'], 42);
    });

    test('new instance restores persisted cache (survives restart)',
        () async {
      const collection = 'offline_restore';
      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();
      repo.setOnlineStatus(false);

      const item = _FakeItem(name: 'rem', count: 7);
      final created = await repo.create(item);
      final tempId = created.data!;
      expect(repo.getOfflineCacheSize(), 1);

      // Simulate app restart: a fresh repository with the same collection
      // must pick up the persisted entry without touching Firestore.
      final restarted =
          _FakeOfflineRepository(collectionName: collection);
      await _waitForCacheSize(restarted, 1);

      expect(restarted.getOfflineCacheSize(), 1);
      final read = await restarted.readOfflineFirst(tempId);
      expect(read.isSuccess, isTrue);
      expect(read.data, const _FakeItem(name: 'rem', count: 7));
    });

    test('multiple offline creates round-trip values exactly', () async {
      const collection = 'offline_round_trip';
      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();
      repo.setOnlineStatus(false);

      const first = _FakeItem(name: 'alpha', count: 1);
      const second = _FakeItem(name: 'beta', count: 2);
      final idA = (await repo.create(first)).data!;
      final idB = (await repo.create(second)).data!;
      expect(repo.getOfflineCacheSize(), 2);

      final restarted =
          _FakeOfflineRepository(collectionName: collection);
      await _waitForCacheSize(restarted, 2);

      expect(restarted.getOfflineCacheSize(), 2);
      expect((await restarted.readOfflineFirst(idA)).data, first);
      expect((await restarted.readOfflineFirst(idB)).data, second);
    });

    test('restore skips malformed entries but keeps valid ones', () async {
      const collection = 'offline_malformed';
      const goodKey = 'offline_good';
      const good = <String, dynamic>{'name': 'celty', 'count': 3};
      final seeded = <String, String>{
        goodKey: jsonEncode(good),
        'offline_bad_json': 'not-json{{{',
        'offline_bad_model': jsonEncode(<String, dynamic>{'unexpected': 123}),
      };
      SharedPreferences.setMockInitialValues(<String, Object>{
        _cacheKey(collection): jsonEncode(seeded),
      });

      final repo = _FakeOfflineRepository(collectionName: collection);
      await _waitForCacheSize(repo, 1);

      expect(repo.getOfflineCacheSize(), 1);
      final read = await repo.readOfflineFirst(goodKey);
      expect(read.isSuccess, isTrue);
      expect(
        read.data,
        const _FakeItem(name: 'celty', count: 3),
      );
    });

    test('restore with missing prefs leaves cache empty', () async {
      const collection = 'offline_missing';
      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();

      expect(repo.getOfflineCacheSize(), 0);
    });

    test('restore ignores top-level corrupt JSON without throwing',
        () async {
      const collection = 'offline_corrupt';
      SharedPreferences.setMockInitialValues(<String, Object>{
        _cacheKey(collection): 'not-json-at-all{{{',
      });

      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();

      expect(repo.getOfflineCacheSize(), 0);
    });

    test('restore ignores empty string payload', () async {
      const collection = 'offline_empty_string';
      SharedPreferences.setMockInitialValues(<String, Object>{
        _cacheKey(collection): '',
      });

      final repo = _FakeOfflineRepository(collectionName: collection);
      await _settleRestore();

      expect(repo.getOfflineCacheSize(), 0);
    });

    test('caches are namespaced per collection', () async {
      const collectionA = 'offline_ns_a';
      const collectionB = 'offline_ns_b';

      final repoA = _FakeOfflineRepository(collectionName: collectionA);
      await _settleRestore();
      repoA.setOnlineStatus(false);
      await repoA.create(const _FakeItem(name: 'a', count: 1));
      expect(repoA.getOfflineCacheSize(), 1);

      final repoB = _FakeOfflineRepository(collectionName: collectionB);
      await _settleRestore();
      expect(repoB.getOfflineCacheSize(), 0);
    });
  });
}

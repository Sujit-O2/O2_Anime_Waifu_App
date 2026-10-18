// Unit tests for MemoryService.updateFact — the memory **edit** affordance
// (memory explorer rows / personalization-controls memory card).
//
// Run: flutter test test/services/memory_context/
//
// Strategy: MemoryService talks to FirestoreService in production, which needs
// a Firebase app + an authenticated user, so the suite installs the service's
// test-only seams (`debugFactsLoader` / `debugFactsWriter`, mirroring the
// existing `MemoryTimelineService.debugSetNowOverride` pattern) backed by an
// in-memory snapshot store. Everything around the store — sanitization, cap,
// LRU eviction, pending-sync queue, the SharedPreferences persistence of both
// queues (`memory_lru_stamps`, `memory_pending_queue`) — runs for real.
//
// Firestore limits (noted as instructed): the real
// `FirestoreService.loadMemoryFacts` / `saveMemoryFacts` round-trip and
// `EnhancedMemoryService.updateFact`'s Firestore document write are not
// unit-testable without Firebase initialization, so they are left on the
// production wiring and covered by contract only. EnhancedMemoryService's
// `updateFact` mirrors its `saveFact` (col.doc(key).set with a server
// timestamp), which is the same persistence path `saveFact` has always used.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';

/// Seeds mocked SharedPreferences and resets the PrefsCache singleton so every
/// test starts from a known, *initialised* state (same helper as
/// test/services/memory_timeline_service_test.dart).
Future<void> _seed(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

/// Decodes a SharedPreferences JSON map ("{}" when absent).
Map<String, dynamic> _prefJson(String key) {
  final str = PrefsCache.instance.getString(key);
  return Map<String, dynamic>.from(jsonDecode(str ?? '{}') as Map);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// In-memory stand-in for the cloud facts document (the debug seam target).
  var store = <String, String>{};

  /// Snapshots the service tried to persist, in write order — what
  /// `FirestoreService.saveMemoryFacts` would have been called with.
  final writes = <Map<String, String>>[];

  setUp(() async {
    await _seed(<String, Object>{});
    MemoryService.debugResetState();
    store = <String, String>{};
    writes.clear();
    MemoryService.debugFactsLoader = () async => Map<String, String>.from(store);
    MemoryService.debugFactsWriter = (facts) async {
      store = Map<String, String>.from(facts);
      writes.add(Map<String, String>.from(facts));
      return true;
    };
  });

  tearDown(() {
    MemoryService.debugFactsLoader = null;
    MemoryService.debugFactsWriter = null;
    MemoryService.debugResetState();
  });

  group('MemoryService.updateFact — in-place overwrite', () {
    test('overwrites the value of an existing fact', () async {
      store['favorite_food'] = 'sushi';

      await MemoryService.updateFact('favorite_food', 'ramen');

      final facts = await MemoryService.getAllFacts();
      expect(facts['favorite_food'], 'ramen');
      // An edit must never multiply facts: exactly one entry survives.
      expect(facts.keys.where((k) => k.contains('favorite')).length, 1);
    });

    test('does not semantically merge the edit into a different fact',
        () async {
      store['likes_apples'] = 'User likes apples';
      store['likes_bananas'] = 'User likes bananas';

      await MemoryService.updateFact('likes_apples', 'User loves apples');

      final facts = await MemoryService.getAllFacts();
      expect(facts['likes_apples'], 'User loves apples');
      // saveFact would merge near-duplicates on purpose; edit targets one key.
      expect(facts['likes_bananas'], 'User likes bananas');
    });

    test('keys are normalized the same way saveFact normalizes them',
        () async {
      store['interests'] = 'anime';

      await MemoryService.updateFact('Interests', 'manga');

      final facts = await MemoryService.getAllFacts();
      expect(facts['interests'], 'manga');
      expect(facts.length, 1);
    });

    test('editing an unknown key acts like a fresh save', () async {
      await MemoryService.updateFact('ghost', 'boo');

      final facts = await MemoryService.getAllFacts();
      expect(facts['ghost'], 'boo');
      expect(writes, hasLength(1));
      expect(writes.single, facts);
    });
  });

  group('MemoryService.updateFact — input guard rails', () {
    test('sanitizes the new value exactly like saveFact does (I5)', () async {
      store['note'] = 'I like quiet places';

      // Control char, zero-width smuggler and whitespace run in one value.
      await MemoryService.updateFact(
        'note',
        'I like\u0007quiet\u200B  places now',
      );

      final value = (await MemoryService.getAllFacts())['note']!;
      expect(value, isNot(contains('\u0007')));
      expect(value, isNot(contains('\u200B')));
      expect(value, isNot(contains('  ')));
    });

    test('a value that sanitizes away completely is a no-op', () async {
      store['note'] = 'original';

      await MemoryService.updateFact('note', '   ');

      expect((await MemoryService.getAllFacts())['note'], 'original');
      expect(writes, isEmpty);
    });

    test('empty key is a no-op', () async {
      store['note'] = 'original';

      await MemoryService.updateFact('   ', 'whatever');

      expect((await MemoryService.getAllFacts())['note'], 'original');
      expect(writes, isEmpty);
    });
  });

  group('MemoryService.updateFact — persistence mirror of saveFact', () {
    test('writes the updated snapshot through the same write path', () async {
      store['goal'] = 'learn guitar';

      await MemoryService.updateFact('goal', 'learn piano');

      // Exactly one persistence attempt, carrying the post-edit snapshot.
      expect(writes, hasLength(1));
      expect(writes.single['goal'], 'learn piano');
      expect(writes.single.keys, contains('goal'));
    });

    test('gets a fresh LRU stamp on disk so the edit resurfaces (I1)', () async {
      store['fact_00'] = 'v';
      store['fact_01'] = 'v';

      await MemoryService.updateFact('fact_00', 'edited');

      final stamps = _prefJson('memory_lru_stamps');
      final editedMs =
          DateTime.parse(stamps['fact_00'] as String).millisecondsSinceEpoch;
      final untouchedMs =
          DateTime.parse(stamps['fact_01'] as String).millisecondsSinceEpoch;
      expect(
        editedMs,
        greaterThan(untouchedMs),
        reason: 'the touched-up fact must become the most recently used one',
      );
    });
  });

  group('MemoryService.updateFact — pending-sync (I3)', () {
    test('updates the queued payload when the fact is pending', () async {
      // Simulate a write that cannot be confirmed (offline).
      MemoryService.debugFactsWriter = (facts) async => false;

      await MemoryService.updateFact('goal', 'learn guitar');
      final queued = _prefJson('memory_pending_queue');
      expect(queued['goal'], 'learn guitar');

      await MemoryService.updateFact('goal', 'learn piano');

      // The overlay serves the edited value…
      final facts = await MemoryService.getAllFacts();
      expect(facts['goal'], 'learn piano');
      // …the queue holds the edited value in place — not a second entry.
      final pending = _prefJson('memory_pending_queue');
      expect(pending.containsKey('goal'), isTrue);
      expect(pending['goal'], 'learn piano');
      expect(pending.length, 1);
    });

    test('edited pending fact flushes with the updated value', () async {
      MemoryService.debugFactsWriter = (facts) async => false;
      await MemoryService.updateFact('goal', 'learn guitar');
      await MemoryService.updateFact('goal', 'learn piano');

      // Connectivity comes back and the write succeeds.
      MemoryService.debugFactsWriter = (facts) async {
        store = Map<String, String>.from(facts);
        writes.add(Map<String, String>.from(facts));
        return true;
      };
      await MemoryService.flushPending();

      expect(store['goal'], 'learn piano');
      expect(_prefJson('memory_pending_queue'), isEmpty,
          reason: 'queue drained after a confirming flush');
    });

    test('a failed flush keeps the queue, queue entries intact', () async {
      // Both the initial queueing write and the flush write fail.
      MemoryService.debugFactsWriter = (facts) async => false;
      await MemoryService.updateFact('goal', 'learn guitar');
      await MemoryService.updateFact('goal', 'learn piano');

      await MemoryService.flushPending();

      expect(_prefJson('memory_pending_queue')['goal'], 'learn piano',
          reason: 'nothing is dropped when the flush cannot confirm');
    });

    test('deleteFact removes the fact from the pending queue as well',
        () async {
      MemoryService.debugFactsWriter = (facts) async => false;
      await MemoryService.updateFact('goal', 'learn guitar');

      await MemoryService.deleteFact('goal');

      expect(_prefJson('memory_pending_queue').containsKey('goal'), isFalse);
      expect((await MemoryService.getAllFacts()).containsKey('goal'), isFalse);
    });
  });

  group('MemoryService.updateFact — cap & LRU eviction', () {
    test('editing inside a full store keeps the cap (no growth, no shrink)',
        () async {
      for (var i = 0; i < 30; i++) {
        store['fact_${i.toString().padLeft(2, '0')}'] = 'value $i';
      }

      await MemoryService.updateFact('fact_15', 'edited');

      final facts = await MemoryService.getAllFacts();
      expect(facts.length, 30);
      expect(facts['fact_15'], 'edited');
    });

    test('the newest edited fact resurfaces when eviction hits', () async {
      // Seeded in order; first load stamps fact_00..fact_29 so that fact_00,
      // oddly, holds the *oldest* access stamp in the store.
      for (var i = 0; i < 30; i++) {
        store['fact_${i.toString().padLeft(2, '0')}'] = 'value $i';
      }
      await MemoryService.updateFact('fact_00', 'edited value');
      // Exceeds the cap: exactly one fact must be evicted.
      await MemoryService.updateFact('fact_30', 'the newest addition');

      final facts = await MemoryService.getAllFacts();
      expect(facts.length, 30);
      expect(facts.containsKey('fact_01'), isFalse,
          reason: 'the oldest never-edited fact is the eviction victim');
      expect(facts['fact_00'], 'edited value',
          reason: 'the edited fact got a fresh stamp; it must NOT be evicted '
              'just because it used to be the oldest');
      expect(facts['fact_30'], 'the newest addition',
          reason: 'the newest fact is kept');
      expect(facts.containsKey('fact_29'), isTrue,
          reason: 'the 29 remaining untouched facts are kept');
    });
  });

  group('MemoryService.updateFact — concurrent edits under the write queue',
      () {
    test('rapid edits serialize and the last value wins', () async {
      store['note'] = 'v0';

      await Future.wait(<Future<void>>[
        MemoryService.updateFact('note', 'v1'),
        MemoryService.updateFact('note', 'v2'),
        MemoryService.updateFact('note', 'v3'),
      ]);

      final value = (await MemoryService.getAllFacts())['note'];
      expect(value, 'v3', reason: 'updateFact shares saveFact’s write chain so '
          'the last edit lands last');
    });
  });
}

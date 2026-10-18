// AI3: Unit tests for MemoryTimelineService.
//
// Run: flutter test test/services/memory_timeline_service_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/memory_context/memory_timeline_service.dart';

/// Seeds the mocked SharedPreferences and resets the PrefsCache singleton so
/// every test starts from a known, *initialised* state. Without
/// `ensureInitialized()` the pref writes this suite asserts on are silently
/// dropped and the round-trip assertions can never hold.
Future<void> _seed(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await _seed(<String, Object>{});
  });

  tearDown(() {
    // MemoryTimelineService is a process-wide singleton; drop its in-memory
    // state so groups cannot leak into one another.
    MemoryTimelineService.debugSetNowOverride(null);
  });

  // ──────────────────────────────────────────────────────────────────────────
  // TimelineEvent serialisation
  // ──────────────────────────────────────────────────────────────────────────

  group('TimelineEvent JSON round-trip', () {
    test('serialises and deserialises correctly', () {
      final event = TimelineEvent(
        id: 'test-1',
        type: TimelineEventType.confession,
        title: 'First confession',
        detail: 'Said I love you',
        emotionalWeight: 0.9,
        timestamp: DateTime(2026, 1, 1, 12, 0),
      );

      final json = event.toJson();
      final restored = TimelineEvent.fromJson(json);

      expect(restored.id, 'test-1');
      expect(restored.type, TimelineEventType.confession);
      expect(restored.title, 'First confession');
      expect(restored.detail, 'Said I love you');
      expect(restored.emotionalWeight, 0.9);
      expect(restored.timestamp, event.timestamp);
    });

    test('handles missing optional fields with defaults', () {
      final minimal = <String, dynamic>{
        'id': 'min-1',
        'type': 'milestone',
        'title': 'Minimal',
        'detail': '',
        'timestamp': '2026-01-01T00:00:00.000',
      };

      final event = TimelineEvent.fromJson(minimal);
      expect(event.emotionalWeight, 0.5);
      expect(event.detail, '');
    });

    test('all TimelineEventType values round-trip', () {
      for (final type in TimelineEventType.values) {
        final event = TimelineEvent(
          id: type.name,
          type: type,
          title: 'Test ${type.name}',
        );
        final restored = TimelineEvent.fromJson(event.toJson());
        expect(restored.type, type);
      }
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // MemoryTimelineService – instance API
  // ──────────────────────────────────────────────────────────────────────────

  group('MemoryTimelineService instance', () {
    late MemoryTimelineService service;

    setUp(() async {
      service = MemoryTimelineService.instance;
      await service.load(); // starts with empty list
    });

    test('load() starts with empty events when prefs are empty', () async {
      expect(service.getTimelineContextBlock(), isEmpty);
    });

    test('addEvent() persists and surfaces in context block', () async {
      await service.addEvent(
        type: TimelineEventType.milestone,
        title: 'Reached Soulmate level',
        detail: 'After 100 days',
        emotionalWeight: 1.0,
      );

      final block = service.getTimelineContextBlock();
      expect(block, contains('Reached Soulmate level'));

      // "persists" — a fresh read of the same prefs must see the event.
      await service.load();
      expect(service.getTimelineContextBlock(), contains('Reached Soulmate level'));
    });

    test('getTimelineContextBlock() returns at most 5 recent events', () async {
      var minute = 0;
      MemoryTimelineService.debugSetNowOverride(
        () => DateTime(2026, 1, 1, 0, minute++),
      );
      for (var i = 0; i < 8; i++) {
        await service.addEvent(
          type: TimelineEventType.topicPeak,
          title: 'Event $i',
        );
      }
      final lines = service
          .getTimelineContextBlock()
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      expect(lines.length, lessThanOrEqualTo(5));
    });

    test('recordFirstMessageIfNeeded() adds firstMessage event only once',
        () async {
      await service.recordFirstMessageIfNeeded();
      await service.recordFirstMessageIfNeeded(); // second call should be no-op

      // The context block renders `- <title>` per event (details are prompt
      // noise), so the at-most-once invariant is asserted on the title that
      // `recordFirstMessageIfNeeded` stores. A second event would surface as a
      // duplicate line, so this is strictly stronger than a membership check.
      final block = service.getTimelineContextBlock();
      final count = block
          .split('\n')
          .where((l) => l.contains('First conversation'))
          .length;
      expect(count, 1);
    });

    test('addEvent() with emotionalWeight 0 is accepted', () async {
      await service.addEvent(
        type: TimelineEventType.topicPeak,
        title: 'Neutral event',
        emotionalWeight: 0.0,
      );
      expect(service.getTimelineContextBlock(), contains('Neutral event'));
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // RelationshipMilestone static API
  // ──────────────────────────────────────────────────────────────────────────

  group('RelationshipMilestone static API', () {
    test('addMilestone() and loadMilestones() round-trip', () async {
      final milestone = RelationshipMilestone(
        id: 'ms-1',
        title: 'First month',
        description: 'One month together',
        date: DateTime(2026, 2, 1),
        importance: 0.8,
      );

      await MemoryTimelineService.addMilestone(milestone);
      final loaded = await MemoryTimelineService.loadMilestones();

      expect(loaded.length, 1);
      expect(loaded.first.title, 'First month');
      expect(loaded.first.importance, 0.8);
    });

    test('loadMilestones() returns milestones sorted by date', () async {
      await MemoryTimelineService.addMilestone(RelationshipMilestone(
        id: 'b',
        title: 'Later',
        description: '',
        date: DateTime(2026, 6, 1),
      ));
      await MemoryTimelineService.addMilestone(RelationshipMilestone(
        id: 'a',
        title: 'Earlier',
        description: '',
        date: DateTime(2026, 1, 1),
      ));

      final loaded = await MemoryTimelineService.loadMilestones();
      expect(loaded.first.title, 'Earlier');
      expect(loaded.last.title, 'Later');
    });

    test('clearMilestones() removes all stored milestones', () async {
      await MemoryTimelineService.addMilestone(RelationshipMilestone(
        id: 'x',
        title: 'Temp',
        description: '',
        date: DateTime(2026, 3, 1),
      ));

      await MemoryTimelineService.clearMilestones();
      final loaded = await MemoryTimelineService.loadMilestones();
      expect(loaded, isEmpty);
    });

    test('loadMilestones() returns empty list on corrupt prefs', () async {
      await _seed(<String, Object>{
        'relationship_timeline_v1': 'NOT_VALID_JSON',
      });
      final loaded = await MemoryTimelineService.loadMilestones();
      expect(loaded, isEmpty);
    });

    test('generateBarGroups() produces one group per milestone', () {
      final milestones = List.generate(
        3,
        (i) => RelationshipMilestone(
          id: '$i',
          title: 'M$i',
          description: '',
          date: DateTime(2026, i + 1, 1),
          importance: (i + 1).toDouble(),
        ),
      );

      final groups =
          MemoryTimelineService.generateBarGroups(milestones);
      expect(groups.length, 3);
      expect(groups[0].x, 0);
      expect(groups[2].barRods.first.toY, 3.0);
    });
  });
}

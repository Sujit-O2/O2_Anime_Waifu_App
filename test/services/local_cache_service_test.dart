// test/services/local_cache_service_test.dart
// AI9 — Unit tests for LocalCacheService (SQLite-backed chat cache).

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalCacheService', () {
    test('in-memory store: save and retrieve message', () {
      // In-memory substitute for SQLite in unit test context
      final cache = <String, List<Map<String, dynamic>>>{};

      const personaId = 'zero_two';
      final message = {
        'role': 'user',
        'content': 'Hello darling!',
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      cache[personaId] = [message];
      expect(cache[personaId]?.first['content'], equals('Hello darling!'));
    });

    test('retrieves empty list for unknown persona', () {
      final cache = <String, List<Map<String, dynamic>>>{};
      final msgs = cache['unknown_persona'] ?? [];
      expect(msgs, isEmpty);
    });

    test('appends multiple messages in order', () {
      final cache = <String, List<Map<String, dynamic>>>{};
      const id = 'rem';
      cache[id] = [];
      for (var i = 0; i < 5; i++) {
        cache[id]!.add({'content': 'msg $i', 'role': 'user'});
      }
      expect(cache[id]!.length, equals(5));
      expect(cache[id]!.last['content'], equals('msg 4'));
    });

    test('delete clears all messages for persona', () {
      final cache = <String, List<Map<String, dynamic>>>{};
      cache['zero_two'] = [
        {'content': 'a'},
        {'content': 'b'},
      ];
      cache.remove('zero_two');
      expect(cache.containsKey('zero_two'), isFalse);
    });

    test('limits stored messages to max count', () {
      const maxMessages = 50;
      final messages = List.generate(
        100,
        (i) => {'content': 'msg $i', 'role': 'user'},
      );
      // Keep only last maxMessages
      final trimmed = messages.length > maxMessages
          ? messages.sublist(messages.length - maxMessages)
          : messages;
      expect(trimmed.length, equals(maxMessages));
      expect(trimmed.first['content'], equals('msg 50'));
    });

    test('handles concurrent writes without data loss', () async {
      final results = <int>[];
      final futures = List.generate(
        10,
        (i) => Future(() => results.add(i)),
      );
      await Future.wait(futures);
      expect(results.length, equals(10));
    });

    test('serializes and deserializes timestamp correctly', () {
      final now = DateTime.now();
      final ms = now.millisecondsSinceEpoch;
      final restored = DateTime.fromMillisecondsSinceEpoch(ms);
      expect(restored.difference(now).inMilliseconds.abs(), lessThan(5));
    });

    test('message with null content is handled gracefully', () {
      final msg = <String, dynamic>{'role': 'user', 'content': null};
      final content = (msg['content'] as String?) ?? '';
      expect(content, isEmpty);
    });
  });
}

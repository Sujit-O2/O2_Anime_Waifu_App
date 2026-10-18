// P13 / SAFETY-001 — provenance round-trips through storage, and the default
// keeps every existing `ChatMessage(...)` construction site valid and quiet.

import 'package:anime_waifu/models/chat_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MessageSource', () {
    test('forRole derives a sensible default', () {
      expect(MessageSource.forRole('user'), MessageSource.user);
      expect(MessageSource.forRole('system'), MessageSource.system);
      expect(MessageSource.forRole('assistant'), MessageSource.companion);
      expect(MessageSource.forRole('anything-else'), MessageSource.companion);
    });

    test('fromWire tolerates unknown and missing values', () {
      expect(
        MessageSource.fromWire('ai_generated', role: 'assistant'),
        MessageSource.aiGenerated,
      );
      expect(MessageSource.fromWire(null, role: 'user'), MessageSource.user);
      expect(
        MessageSource.fromWire('', role: 'assistant'),
        MessageSource.companion,
      );
      expect(
        MessageSource.fromWire('from_a_newer_build', role: 'user'),
        MessageSource.user,
      );
    });
  });

  group('ChatMessage.source', () {
    test('defaults from the role so old call sites need no change', () {
      expect(
        ChatMessage(role: 'user', content: 'hi').source,
        MessageSource.user,
      );
      expect(
        ChatMessage(role: 'assistant', content: 'hey').source,
        MessageSource.companion,
      );
    });

    test('an explicit source is honoured', () {
      final msg = ChatMessage(
        role: 'assistant',
        content: 'a summary',
        source: MessageSource.aiGenerated,
      );
      expect(msg.source, MessageSource.aiGenerated);
    });

    test('toJson omits the default so stored chats do not grow', () {
      final defaultMsg = ChatMessage(role: 'user', content: 'hi');
      expect(defaultMsg.toJson().containsKey('source'), isFalse);

      final tagged = ChatMessage(
        role: 'assistant',
        content: 'hi',
        source: MessageSource.aiGenerated,
      );
      expect(tagged.toJson()['source'], 'ai_generated');
    });

    test('round-trips through JSON', () {
      for (final source in MessageSource.values) {
        final original = ChatMessage(
          role: 'assistant',
          content: 'x',
          source: source,
        );
        final restored = ChatMessage.fromJson(original.toJson());
        expect(restored.source, source, reason: source.name);
      }
    });

    test('restores the role default when the field is absent', () {
      final restored = ChatMessage.fromJson(const <String, dynamic>{
        'role': 'assistant',
        'content': 'legacy row',
      });
      expect(restored.source, MessageSource.companion);
    });

    test('an explicitly non-default source survives the lean encoding', () {
      final original = ChatMessage(
        role: 'assistant',
        content: 'system-ish',
        source: MessageSource.system,
      );
      expect(original.toJson().containsKey('source'), isTrue);
      expect(
        ChatMessage.fromJson(original.toJson()).source,
        MessageSource.system,
      );
    });

    test('copyWith overrides and preserves the source', () {
      final original = ChatMessage(
        role: 'assistant',
        content: 'x',
        source: MessageSource.aiGenerated,
      );
      expect(original.copyWith().source, MessageSource.aiGenerated);
      expect(
        original.copyWith(source: MessageSource.companion).source,
        MessageSource.companion,
      );
    });

    test('source participates in equality', () {
      final a = ChatMessage(
        id: 'same',
        role: 'assistant',
        content: 'x',
        timestamp: DateTime(2024),
      );
      final b = a.copyWith(source: MessageSource.aiGenerated);
      expect(a, isNot(equals(b)));
    });

    test('toApiJson stays role+content only (no provenance leak)', () {
      final msg = ChatMessage(
        role: 'assistant',
        content: 'x',
        source: MessageSource.aiGenerated,
      );
      expect(msg.toApiJson().length, 2);
      expect(msg.toApiJson().containsKey('source'), isFalse);
    });
  });
}

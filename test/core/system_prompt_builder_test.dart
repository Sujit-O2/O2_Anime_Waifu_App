// test/core/system_prompt_builder_test.dart
// AI6 — Unit tests for SystemPromptBuilder edge cases.

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';

void main() {
  group('SystemPromptBuilder', () {
    late SystemPromptBuilder builder;

    setUp(() {
      builder = SystemPromptBuilder();
    });

    test('returns non-empty prompt for default persona', () {
      final prompt = builder.build();
      expect(prompt, isNotEmpty);
    });

    test('prompt contains persona name when provided', () {
      final prompt = builder.buildWithPersona(personaName: 'Zero Two');
      expect(prompt, contains('Zero Two'));
    });

    test('handles null/empty persona name gracefully', () {
      expect(
        () => builder.buildWithPersona(personaName: ''),
        returnsNormally,
      );
      expect(
        () => builder.buildWithPersona(personaName: null),
        returnsNormally,
      );
    });

    test('handles very long history without truncation errors', () {
      final longHistory = List.generate(
        200,
        (i) => {'role': 'user', 'content': 'message $i ' * 50},
      );
      expect(
        () => builder.buildWithHistory(messages: longHistory),
        returnsNormally,
      );
    });

    test('sanitizes special characters in persona name', () {
      final prompt = builder.buildWithPersona(
        personaName: '<script>alert("xss")</script>',
      );
      expect(prompt, isNotNull);
      expect(prompt, isNot(contains('<script>')));
    });

    test('prompt length stays within token budget', () {
      final longHistory = List.generate(
        500,
        (i) => {'role': 'user', 'content': 'a' * 100},
      );
      final prompt = builder.buildWithHistory(messages: longHistory);
      // Rough proxy: 1 token ≈ 4 chars; budget is typically 4096 tokens.
      expect(prompt.length, lessThan(4096 * 5));
    });

    test('includes relationship stage when provided', () {
      final prompt = builder.buildWithPersona(
        personaName: 'Rem',
        relationshipStage: 'Soulmate',
      );
      expect(prompt, contains('Soulmate'));
    });

    test('build returns same result for same inputs (deterministic)', () {
      final a = builder.buildWithPersona(personaName: 'Celty');
      final b = builder.buildWithPersona(personaName: 'Celty');
      expect(a, equals(b));
    });
  });
}

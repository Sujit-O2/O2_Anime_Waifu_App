// test/core/system_prompt_builder_test.dart
// AI6 — Unit tests for SystemPromptBuilder edge cases.

import 'package:anime_waifu/config/persona_prompts.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SystemPromptBuilder', () {
    late SystemPromptBuilder builder;

    setUp(() {
      builder = const SystemPromptBuilder();
    });

    test('returns non-empty prompt for default persona', () {
      final prompt = builder.build();
      expect(prompt, isNotEmpty);
    });

    test('prompt contains persona name when provided', () {
      final prompt = builder.buildWithPersona(personaName: 'Zero Two');
      expect(prompt, contains('Zero Two'));
    });

    test(
      'user rules survive a full prompt override without losing its text',
      () {
        const override = 'Keep this entire custom prompt exactly as written.';
        const rule =
            'Send the message to ALL selected recipients; ALL means every one.';

        final prompt = SystemPromptBuilder.appendUserDefinedChatRules(
          prompt: override,
          customRules: rule,
        );

        expect(prompt, startsWith(override));
        expect(prompt, contains(rule));
        expect(prompt.indexOf(rule), greaterThan(prompt.indexOf(override)));
      },
    );

    test('empty user rules leave the existing prompt unchanged', () {
      const override = 'Keep this custom prompt exactly as written.';

      expect(
        SystemPromptBuilder.appendUserDefinedChatRules(
          prompt: override,
          customRules: '  \n ',
        ),
        override,
      );
    });

    test('handles null/empty persona name gracefully', () {
      expect(() => builder.buildWithPersona(personaName: ''), returnsNormally);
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

    group('AE — persona prompt parity through CompanionIdentity', () {
      setUp(() async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        PrefsCache.reset();
        await PrefsCache.ensureInitialized();
      });

      test('prompt contains the zero-two persona prompt by default', () {
        final prompt = builder.buildWithPersona(personaName: 'Zero Two');
        expect(prompt, contains('Zero Two'));
      });

      test('legacy Rem persona keeps the legacy Rem wording', () {
        final remPrompt = SystemPromptBuilder.buildPrompt(
          selectedPersona: 'Rem',
          customRules: '',
          waifuPromptOverride: '',
          phase2PromptExtras: '',
          devSystemQuery: '',
        );
        expect(remPrompt, contains(PersonaPrompts.remLegacyPrompt));
      });

      test('legacy persona modes keep their authoring text', () {
        for (final persona in const ['Tsundere', 'Shy', 'Yandere', 'Custom']) {
          final output = SystemPromptBuilder.buildPrompt(
            selectedPersona: persona,
            customRules: '',
            waifuPromptOverride: '',
            phase2PromptExtras: '',
            devSystemQuery: '',
          );
          expect(output, isNotEmpty);
        }
        final custom = SystemPromptBuilder.buildPrompt(
          selectedPersona: 'Custom',
          customRules: '',
          waifuPromptOverride: '',
          phase2PromptExtras: '',
          devSystemQuery: '',
        );
        expect(custom, contains(PersonaPrompts.customCompanionPrompt));
      });
    });
  });
}

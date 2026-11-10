// test/services/ai_personalization/code_switching_test.dart
//
// Unit tests for FEAT-AI-010 Bilingual Code-Switching.

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:anime_waifu/services/ai_personalization/code_switching.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await PrefsCache.ensureInitialized();
  });

  tearDown(() {
    PrefsCache.reset();
  });

  group('CodeSwitching lexicon & detection', () {
    test('lexicon contains the core honorifics', () {
      for (final h in ['Darling', 'Baka', 'Senpai', 'Otsukaresama', 'ne', 'desu']) {
        expect(CodeSwitching.honorifics, contains(h));
      }
    });

    test('containsHonorific matches whole words case-insensitively', () {
      expect(CodeSwitching.containsHonorific('Hello Darling~'), isTrue);
      expect(CodeSwitching.containsHonorific('yes senpai'), isTrue);
      expect(CodeSwitching.containsHonorific('that is fine, ne?'), isTrue);
      expect(CodeSwitching.containsHonorific('plain english sentence'), isFalse);
      expect(CodeSwitching.containsHonorific(''), isFalse);
      expect(CodeSwitching.containsHonorific(null), isFalse);
      // Substring inside a larger word must not count.
      expect(CodeSwitching.containsHonorific('nebula'), isFalse);
    });

    test('containsAnimeTerm detects anime-register terms', () {
      expect(CodeSwitching.containsAnimeTerm('I love anime'), isTrue);
      expect(CodeSwitching.containsAnimeTerm('arigatou!'), isTrue);
      expect(CodeSwitching.containsAnimeTerm('what is the weather'), isFalse);
      expect(CodeSwitching.containsAnimeTerm(null), isFalse);
      expect(CodeSwitching.containsAnimeTerm(''), isFalse);
    });

    test('shouldCodeSwitch engages on anime terms or honorifics', () {
      expect(CodeSwitching.shouldCodeSwitch('you are my senpai'), isTrue);
      expect(CodeSwitching.shouldCodeSwitch('sugoi!'), isTrue);
      expect(CodeSwitching.shouldCodeSwitch('hello there'), isFalse);
      expect(CodeSwitching.shouldCodeSwitch(null), isFalse);
    });
  });

  group('CodeSwitching.promptHint', () {
    test('base hint mentions blending and honorifics', () {
      expect(CodeSwitching.promptHint, contains('Code-switching'));
      expect(CodeSwitching.promptHint, contains('Darling'));
      expect(CodeSwitching.promptHint, contains('Senpai'));
    });

    test('engaged hint fires for anime-term messages', () {
      final hint = CodeSwitching.promptHintFor('baka, you made my day');
      expect(hint, contains('engaged'));
      expect(hint, contains('honorific'));
    });

    test('plain messages get the base hint', () {
      expect(
        CodeSwitching.promptHintFor('what time is it?'),
        CodeSwitching.promptHint,
      );
      expect(CodeSwitching.promptHintFor(null), CodeSwitching.promptHint);
    });

    test('disabled toggle renders no hint', () async {
      await PrefsCache.instance.setBool(CodeSwitching.enabledKey, false);
      expect(CodeSwitching.promptHintFor('sugoi anime'), '');
      expect(CodeSwitching.promptHintBlock('sugoi anime'), '');
      expect(CodeSwitching.isEnabled, isFalse);
    });

    test('enabled by default', () {
      expect(CodeSwitching.isEnabled, isTrue);
    });
  });

  group('CodeSwitching.ensureHonorifics post-processor', () {
    test('appends an honorific when user used anime terms', () {
      final out = CodeSwitching.ensureHonorifics(
        'That was wonderful.',
        userMessage: 'sugoi, you did it',
      );
      expect(CodeSwitching.containsHonorific(out), isTrue);
      expect(out, startsWith('That was wonderful'));
    });

    test('mirrors the honorific the user used', () {
      final out = CodeSwitching.ensureHonorifics(
        'Welcome back.',
        userMessage: 'hello senpai',
      );
      expect(out, contains('Senpai'));
    });

    test('leaves replies that already have an honorific untouched', () {
      const reply = 'Of course, Darling~';
      expect(
        CodeSwitching.ensureHonorifics(reply, userMessage: 'anime time'),
        reply,
      );
    });

    test('leaves plain conversations untouched', () {
      const reply = 'It is three o clock.';
      expect(
        CodeSwitching.ensureHonorifics(reply, userMessage: 'what time is it'),
        reply,
      );
    });

    test('empty reply is never padded', () {
      expect(CodeSwitching.ensureHonorifics('', userMessage: 'sugoi'), '');
      expect(CodeSwitching.ensureHonorifics('  ', userMessage: 'sugoi'), '  ');
    });

    test('disabled toggle is a no-op', () async {
      await PrefsCache.instance.setBool(CodeSwitching.enabledKey, false);
      const reply = 'That was wonderful.';
      expect(
        CodeSwitching.ensureHonorifics(reply, userMessage: 'sugoi'),
        reply,
      );
    });
  });

  group('SystemPromptBuilder wiring', () {
    Future<String> build({String? lastUserMessage}) async {
      await PrefsCache.ensureInitialized();
      return SystemPromptBuilder.buildPrompt(
        selectedPersona: 'Zero Two',
        customRules: '',
        waifuPromptOverride: '',
        phase2PromptExtras: '',
        devSystemQuery: '',
        userProfileBlock: '',
        userEmail: '',
        lastUserMessage: lastUserMessage,
      );
    }

    test('base hint is present in the built prompt', () async {
      final prompt = await build();
      expect(prompt, contains(CodeSwitching.promptHint));
    });

    test('engaged hint is present for anime-term messages', () async {
      final prompt = await build(lastUserMessage: 'baka, otsukaresama');
      expect(prompt, contains('engaged'));
    });

    test('hint sits after the persona block', () async {
      final prompt = await build();
      final hintIndex = prompt.indexOf('Code-switching');
      expect(hintIndex, greaterThan(0));
      expect(prompt.indexOf('STRICT DIRECTIVES'), greaterThan(hintIndex));
    });

    test('disabled toggle removes the hint from the prompt', () async {
      await PrefsCache.instance.setBool(CodeSwitching.enabledKey, false);
      final prompt = await build(lastUserMessage: 'sugoi anime');
      expect(prompt, isNot(contains('Code-switching')));
    });
  });
}

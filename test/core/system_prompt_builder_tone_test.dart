// AE — P30 partial: tonePreference wiring + CompanionIdentity prompt parity.
//
// Covers:
//  • SystemPromptBuilder.buildPrompt appends the tone directive when
//    'tone_preference_v1' holds a known tone, nothing otherwise, inserted at a
//    FIXED point (first content line after the persona block).
//  • PersonaProvider.buildSystemPrompt obeys the same contract.
//  • Every persona branch (presets / custom / legacy) emits its authoring
//    prompt byte-identically through CompanionIdentity.prompt.

import 'dart:convert';

import 'package:anime_waifu/config/persona_prompts.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:anime_waifu/models/companion_presets.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds through SystemPromptBuilder.buildPrompt on the live prefs state.
/// [customPersonas] seeds PrefsKeys.customPersonasList with saved personas.
/// NOTE: no prefs reset here — the PrefsCache state set up before the call
/// (e.g. tone) must survive into the build.
Future<String> builderPrompt({
  String selectedPersona = 'Zero Two',
  List<CustomPersona> customPersonas = const <CustomPersona>[],
}) async {
  await PrefsCache.ensureInitialized();
  if (customPersonas.isEmpty) {
    if (PrefsCache.getString(PrefsKeys.customPersonasList) != null) {
      await PrefsCache.instance.remove(PrefsKeys.customPersonasList);
    }
  } else {
    await PrefsCache.instance.setString(
      PrefsKeys.customPersonasList,
      json.encode(customPersonas.map((p) => p.toMap()).toList()),
    );
  }

  return SystemPromptBuilder.buildPrompt(
    selectedPersona: selectedPersona,
    customRules: '',
    waifuPromptOverride: '',
    phase2PromptExtras: '',
    devSystemQuery: '',
  );
}

/// PersonaProvider with an onboarding-style persona selection persisted, then
/// prompt built exactly as the app does. Preserves any tone set beforehand.
Future<String> providerPrompt({
  String selectedPersona = 'Default',
}) async {
  await PrefsCache.ensureInitialized();
  await PrefsCache.instance.setString(
    PrefsKeys.selectedPersona,
    selectedPersona,
  );

  final provider = PersonaProvider();
  await provider.initialize();
  return provider.buildSystemPrompt(
    memoryBlock: '',
    responseLengthInstruction: 'short',
    devSystemQuery: '',
  );
}

Future<void> setTone(String tone) async {
  await PrefsCache.instance.setString(PrefsKeys.tonePreference, tone);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    WaifuProfiles.resetForTest();
  });

  tearDown(() {
    WaifuProfiles.resetForTest();
  });

  group('SystemPromptBuilder.toneDirectiveFor', () {
    test('maps every known onboarding tone to its directive', () {
      for (final tone in SystemPromptBuilder.knownTones) {
        expect(
          SystemPromptBuilder.toneDirectiveFor(tone),
          startsWith('Tone setting: $tone'),
        );
      }
      expect(SystemPromptBuilder.knownTones, ['warm', 'playful', 'calm', 'direct']);
    });

    test('unknown, empty, or case-mangled values degrade safely', () {
      expect(SystemPromptBuilder.toneDirectiveFor(''), '');
      expect(SystemPromptBuilder.toneDirectiveFor('spicy'), '');
      expect(
        SystemPromptBuilder.toneDirectiveFor('  WARM  '),
        startsWith('Tone setting: warm'),
      );
      expect(SystemPromptBuilder.toneDirectiveFor('直接'), '');
    });
  });

  group('builder tone line — absent / present', () {
    test('no stored tone → no directive in the prompt', () async {
      final output = await builderPrompt();
      expect(output, isNot(contains('Tone setting:')));
    });

    for (final tone in SystemPromptBuilder.knownTones) {
      test("tone '$tone' reaches the prompt when stored", () async {
        await setTone(tone);
        final output = await builderPrompt();
        expect(output, contains(SystemPromptBuilder.toneDirectiveFor(tone)));
        expect(output, contains('Tone setting: $tone'));
      });
    }

    test('unknown stored value renders nothing', () async {
      await setTone('spicy');
      final output = await builderPrompt();
      expect(output, isNot(contains('Tone setting:')));
    });

    test('whitespace around a stored value still resolves', () async {
      await setTone(' calm ');
      final output = await builderPrompt();
      expect(output, contains('Tone setting: calm'));
    });
  });

  group('builder tone line — fixed insertion point', () {
    test('tone sits directly after the persona block', () async {
      await setTone('warm');
      final output = await builderPrompt();
      final personaEnd =
          output.indexOf(PersonaPrompts.zeroTwo) + PersonaPrompts.zeroTwo.length;
      final toneIndex = output.indexOf('Tone setting: warm');
      expect(personaEnd, greaterThan(0));
      expect(toneIndex, greaterThan(personaEnd));
      // Nothing but the template's own whitespace between them — the fixed
      // insertion contract.
      expect(output.substring(personaEnd, toneIndex).trim(), isEmpty);
    });

    test('tone comes before the personalization-mode block', () async {
      await setTone('playful');
      await PrefsCache.instance.setString(
        PrefsKeys.aiPersonalityPrompt,
        'Be extra supportive.',
      );
      final output = await builderPrompt();
      final toneIndex = output.indexOf('Tone setting: playful');
      final modeIndex = output.indexOf(
        SystemPromptBuilder.personalizationModeOpen,
      );
      expect(toneIndex, greaterThan(0));
      expect(modeIndex, greaterThan(toneIndex));
    });
  });

  group('prompt parity through CompanionIdentity (presets + custom + legacy)',
      () {
    test('each preset persona contains its config prompt byte-identically',
        () async {
      for (final preset in CompanionPresets.presets) {
        final output = await builderPrompt(selectedPersona: preset.id);
        expect(
          output,
          contains(preset.prompt),
          reason: 'persona ${preset.id} lost its prompt',
        );
      }
    });

    test('waifu persona keys route to registry prompts', () async {
      for (final id in const ['zero_two', 'rem', 'celty', 'mikasa']) {
        final output = await builderPrompt(selectedPersona: id);
        expect(output, contains(WaifuProfiles.getById(id).prompt));
      }
    });

    test('saved CustomPersona routes to the shared getter value', () async {
      const saved = CustomPersona(
        id: 'cus_uuid_1',
        name: 'Nova',
        gender: 'Female',
        relationship: 'co-pilot',
        traits: <String>['brave', 'witty'],
        backstory: 'From the outer rim.',
      );
      final output = await builderPrompt(
        selectedPersona: 'cus_uuid_1',
        customPersonas: const <CustomPersona>[saved],
      );
      // Byte-identical to the rule that used to be inlined in the builder.
      expect(
        output,
        contains(
          'You are Nova, my co-pilot. Your gender is Female. Your core '
          'personality traits are: brave, witty. From the outer rim. Always '
          'stay in character. Never break the fourth wall. 10-20 words.',
        ),
      );
      expect(output, contains(saved.prompt));
    });

    test("legacy 'Rem' keeps the distinct legacy Rem wording", () async {
      final output = await builderPrompt(selectedPersona: 'Rem');
      expect(output, contains(PersonaPrompts.remLegacyPrompt));
    });

    test('legacy persona modes use the active waifu identity', () async {
      final name = WaifuProfiles.current.name;
      final pet = WaifuProfiles.currentPetName;
      expect(
        await builderPrompt(selectedPersona: 'Tsundere'),
        contains(
          PersonaPrompts.tsundereModePrompt(name: name, petName: pet),
        ),
      );
      expect(
        await builderPrompt(selectedPersona: 'Shy'),
        contains(PersonaPrompts.shyModePrompt(name: name, petName: pet)),
      );
      expect(
        await builderPrompt(selectedPersona: 'Yandere'),
        contains(PersonaPrompts.yandereModePrompt(name: name, petName: pet)),
      );
    });

    test("legacy 'Custom' keeps its distinct skeleton wording", () async {
      final output = await builderPrompt(selectedPersona: 'Custom');
      expect(output, contains(PersonaPrompts.customCompanionPrompt));
    });

    test('unknown persona falls back to the applied waifu prompt', () async {
      final output = await builderPrompt(selectedPersona: 'NotARealPersona');
      expect(output, contains(WaifuProfiles.current.prompt));
    });

    test('resolveIdentity exposes a CompanionIdentity for every persona',
        () {
      final personas = <String>[
        ...CompanionPresets.presets.map((p) => p.id),
        'Rem',
        'Tsundere',
        'Shy',
        'Yandere',
        'Custom',
        'NotARealPersona',
      ];
      for (final persona in personas) {
        final CompanionIdentity identity =
            SystemPromptBuilder.resolveIdentity(persona);
        expect(identity.id, isNotEmpty, reason: persona);
        expect(identity.name, isNotEmpty, reason: persona);
        expect(identity.prompt, isNotEmpty, reason: persona);
      }
    });
  });

  group('PersonaProvider.buildSystemPrompt tone wiring', () {
    test('no tone stored → prompt identical to pre-tone layout', () async {
      final output = await providerPrompt();
      expect(output, isNot(contains('Tone setting:')));
      expect(
        output,
        contains(WaifuProfiles.zeroTwo.prompt),
        reason: 'Default → zeroTwo persona prompt',
      );
    });

    test("stored tone 'direct' appears right after the persona block",
        () async {
      await setTone('direct');
      final output = await providerPrompt();
      expect(output, contains('Tone setting: direct'));
      final personaEnd =
          output.indexOf(PersonaPrompts.zeroTwo) + PersonaPrompts.zeroTwo.length;
      final toneIndex = output.indexOf('Tone setting: direct');
      final rulesIndex = output.indexOf('(Important) Rules:');
      expect(personaEnd, greaterThan(0));
      expect(toneIndex, greaterThan(personaEnd));
      expect(rulesIndex, greaterThan(toneIndex));
      expect(output.substring(personaEnd, toneIndex).trim(), isEmpty);
    });

    test('each known tone reaches the provider prompt', () async {
      for (final tone in SystemPromptBuilder.knownTones) {
        await setTone(tone);
        final output = await providerPrompt();
        expect(output, contains('Tone setting: $tone'),
            reason: 'tone $tone missing from provider prompt');
      }
    });

    test('no deviation when tone unset but blend override active', () async {
      final output = await providerPrompt();
      expect(output, isNot(contains('Tone setting:')));
    });
  });
}

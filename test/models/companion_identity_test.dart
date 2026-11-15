// AE — CompanionIdentity interface + JSON catalog registry tests.
//
// Covers:
//  • WaifuProfile / CustomPersona / CompanionPreset all honour CompanionIdentity
//  • CustomPersona.prompt == the previously-inlined builder rule (byte parity)
//  • WaifuProfiles JSON loader: valid merge, unknown ids, missing fields,
//    malformed JSON fallback, visual asset paths untouched

import 'package:anime_waifu/config/persona_prompts.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:anime_waifu/models/companion_presets.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:flutter_test/flutter_test.dart';

const String _validCatalog = '''
{
  "version": 1,
  "waifus": [
    {
      "id": "zero_two",
      "name": "Zero Two Prime",
      "description": "Refreshed description from catalog.",
      "personaKey": "Default",
      "prompt": "You are Zero Two, refreshed by catalog.",
      "greeting": "Catalog greeting~ 💕",
      "aiLabel": "Z2",
      "safebooruTag": "zero_two_redirected+solo",
      "petName": "honey"
    },
    {
      "id": "rem",
      "name": "Rem",
      "petName": ""
    },
    {
      "id": "mikasa_missing_prompt",
      "name": "Unknown waifu that must be ignored"
    }
  ]
}
''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    WaifuProfiles.resetForTest();
  });
  tearDown(() {
    WaifuProfiles.resetForTest();
  });

  group('CompanionIdentity interface', () {
    test('WaifuProfile implements CompanionIdentity', () {
      const CompanionIdentity identity = WaifuProfiles.zeroTwo;
      expect(identity.id, 'zero_two');
      expect(identity.name, 'Zero Two');
      expect(identity.prompt, PersonaPrompts.zeroTwo);
      expect(identity.greeting, WaifuProfiles.zeroTwo.greetingLine);
    });

    test('CompanionPreset implements CompanionIdentity and matches its waifu',
        () {
      for (final preset in CompanionPresets.presets) {
        final CompanionIdentity identity = preset;
        expect(identity.id, preset.id);
        expect(identity.prompt, preset.waifu.prompt);
      }
    });

    test('CustomPersona implements CompanionIdentity', () {
      const persona = CustomPersona(
        id: 'cus_test',
        name: 'Nova',
        gender: 'Female',
        relationship: 'co-pilot',
        traits: <String>['brave', 'witty'],
        backstory: 'From the outer rim.',
      );
      const CompanionIdentity identity = persona;
      expect(identity.id, 'cus_test');
      expect(identity.greeting, '');
    });
  });

  group('CustomPersona prompt rule parity', () {
    test('matches the rule formerly inlined in SystemPromptBuilder', () {
      const persona = CustomPersona(
        id: 'cus_rule',
        name: 'Nova',
        gender: 'Female',
        relationship: 'co-pilot',
        traits: <String>['brave', 'witty'],
        backstory: 'From the outer rim.',
      );

      // Byte-identical to the literal that used to live in
      // SystemPromptBuilder.buildPrompt's custom-persona branch.
      const expected =
          'You are Nova, my co-pilot. Your gender is Female. Your core '
          'personality traits are: brave, witty. From the outer rim. Always '
          'stay in character. Never break the fourth wall. 10-20 words.';

      expect(persona.prompt, expected);
    });

    test('fromMap-derived persona prompts through the same getter', () {
      final persona = CustomPersona.fromMap(const <String, dynamic>{
        'id': 'cus_map',
        'name': 'Ayami',
        'gender': 'Female',
        'relationship': 'childhood friend',
        'traits': <String>['shy'],
        'backstory': 'Met in kindergarten.',
      });
      final CompanionIdentity identity = persona;
      expect(
        identity.prompt,
        'You are Ayami, my childhood friend. Your gender is Female. Your core '
        'personality traits are: shy. Met in kindergarten. Always stay in '
        'character. Never break the fourth wall. 10-20 words.',
      );
    });
  });

  group('WaifuProfiles registry sources prompts from PersonaPrompts', () {
    test('const entries equal the config constants (byte parity)', () {
      expect(WaifuProfiles.zeroTwo.prompt, PersonaPrompts.zeroTwo);
      expect(WaifuProfiles.rem.prompt, PersonaPrompts.rem);
      expect(WaifuProfiles.celty.prompt, PersonaPrompts.celty);
      expect(WaifuProfiles.mikasa.prompt, PersonaPrompts.mikasa);
    });

    test('Presets are byte-identical with registry prompts', () {
      for (final preset in CompanionPresets.presets) {
        expect(preset.prompt, preset.waifu.prompt);
      }
    });
  });

  group('WaifuProfiles JSON loader', () {
    test('load() reads the bundled catalog and reports loadedFromJson',
        () async {
      await WaifuProfiles.load();
      expect(WaifuProfiles.loadedFromJson, isTrue);
      // Bundled catalog mirrors the const values exactly.
      final zeroTwo = WaifuProfiles.getById('zero_two');
      expect(zeroTwo.name, 'Zero Two');
      expect(zeroTwo.prompt, PersonaPrompts.zeroTwo);
      expect(zeroTwo.greetingLine, 'Zero Two is waiting to talk with you~ 💕');
    });

    test('mergeFromJsonString refreshes textual fields via `all`', () {
      WaifuProfiles.mergeFromJsonString(_validCatalog);
      expect(WaifuProfiles.loadedFromJson, isTrue);

      final all = WaifuProfiles.all;
      expect(all.length, 4);

      final zeroTwo = all.firstWhere((w) => w.id == 'zero_two');
      expect(zeroTwo.name, 'Zero Two Prime');
      expect(zeroTwo.description, 'Refreshed description from catalog.');
      expect(zeroTwo.prompt, 'You are Zero Two, refreshed by catalog.');
      expect(zeroTwo.greetingLine, 'Catalog greeting~ 💕');
      expect(zeroTwo.aiLabel, 'Z2');
      expect(zeroTwo.safebooruTag, 'zero_two_redirected+solo');
      expect(zeroTwo.petName, 'honey');

      // getById must reflect the same refreshed entry.
      expect(WaifuProfiles.getById('zero_two').name, 'Zero Two Prime');
    });

    test('visual asset paths stay authored by the const objects', () {
      WaifuProfiles.mergeFromJsonString(_validCatalog);
      final zeroTwo = WaifuProfiles.getById('zero_two');
      expect(zeroTwo.avatar, 'assets/img/zero_two/avatar.webp');
      expect(zeroTwo.outfit, 'assets/img/zero_two/bg.webp');
      expect(zeroTwo.sleepGif, 'assets/img/zero_two/sleep.webp');
      expect(zeroTwo.sidebarTop, 'assets/img/zero_two/sidebar_top.webp');
      expect(zeroTwo.appIcon, 'assets/img/zero_two/app_icon.webp');
      expect(zeroTwo.assetFolder, 'assets/img/zero_two');
    });

    test('unknown ids are ignored and fall back to const entries', () {
      WaifuProfiles.mergeFromJsonString(_validCatalog);
      final unknown = WaifuProfiles.getById('mikasa_missing_prompt');
      expect(unknown.id, 'zero_two'); // normalize fallback
      const expectedIds = {'zero_two', 'rem', 'celty', 'mikasa'};
      expect(WaifuProfiles.all.map((w) => w.id).toSet(), expectedIds);
    });

    test('missing fields keep the const fallback values', () {
      WaifuProfiles.mergeFromJsonString(_validCatalog);
      final rem = WaifuProfiles.getById('rem');
      expect(rem.prompt, PersonaPrompts.rem); // no prompt in JSON → const
      expect(rem.greetingLine, 'Rem is waiting to serve you~ 💙');
      expect(rem.aiLabel, 'REM');
      // Empty-string petName override is legitimate (e.g. Mikasa).
      expect(rem.petName, '');
    });

    test('empty-string unrecognized text fields fall back to const values',
        () {
      const catalog = '''
      {
        "waifus": [
          {
            "id": "celty",
            "name": "",
            "description": "   ",
            "prompt": "",
            "greeting": null,
            "aiLabel": "CELTY"
          }
        ]
      }
      ''';
      WaifuProfiles.mergeFromJsonString(catalog);
      final celty = WaifuProfiles.getById('celty');
      expect(celty.name, 'Celty Sturluson');
      expect(celty.description,
          'Headless rider, types on PDA, shadow powers. Cyan theme.');
      expect(celty.prompt, PersonaPrompts.celty);
      expect(celty.greetingLine, 'Celty is typing on her PDA for you~ 📱');
    });

    test('malformed JSON falls back silently to const entries', () {
      WaifuProfiles.mergeFromJsonString('{not json at all,,,');
      expect(WaifuProfiles.loadedFromJson, isFalse);
      final zeroTwo = WaifuProfiles.getById('zero_two');
      expect(zeroTwo.name, 'Zero Two');
      expect(zeroTwo.prompt, PersonaPrompts.zeroTwo);
      expect(WaifuProfiles.all.length, 4);
    });

    test('wrong top-level shapes fall back silently', () {
      WaifuProfiles.mergeFromJsonString('["a", "b"]');
      expect(WaifuProfiles.loadedFromJson, isFalse);

      WaifuProfiles.mergeFromJsonString('{"waifus": "not a list"}');
      expect(WaifuProfiles.loadedFromJson, isFalse);

      WaifuProfiles.mergeFromJsonString('{"waifus": [1, "x", null]}');
      expect(WaifuProfiles.loadedFromJson, isFalse);

      final zeroTwo = WaifuProfiles.getById('zero_two');
      expect(zeroTwo.name, 'Zero Two');
      expect(WaifuProfiles.all.length, 4);
    });

    test('merge invalidates the cached `all` list so refreshes are visible',
        () {
      final before = WaifuProfiles.all;
      expect(before.firstWhere((w) => w.id == 'zero_two').name, 'Zero Two');

      WaifuProfiles.mergeFromJsonString(_validCatalog);

      final after = WaifuProfiles.all;
      expect(after.firstWhere((w) => w.id == 'zero_two').name, 'Zero Two Prime');
    });

    test('defaultId/currentId/currentPetName still behave after merge', () {
      WaifuProfiles.mergeFromJsonString(_validCatalog);
      expect(WaifuProfiles.defaultId, 'zero_two');
      expect(WaifuProfiles.currentId(), WaifuProfiles.getById('zero_two').id);
      // Prefs are unset here → current() falls back to the const zeroTwo,
      // whose pet name is 'darling' (never an empty lookup crash).
      expect(WaifuProfiles.currentPetName, isNotEmpty);
    });
  });
}

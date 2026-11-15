import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/domain/models/waifu_domain.dart';

void main() {
  group('WaifuDomain Model Tests (Epic C5)', () {
    test('Default presets are initialized correctly', () {
      expect(WaifuDomain.all.length, 5);
      expect(WaifuDomain.zeroTwo.id, 'zero_two');
      expect(WaifuDomain.rem.id, 'rem');
      expect(WaifuDomain.celty.id, 'celty');
      expect(WaifuDomain.mikasa.id, 'mikasa');
      expect(WaifuDomain.miku.id, 'miku');

      expect(WaifuDomain.zeroTwo.isValid, isTrue);
      expect(WaifuDomain.zeroTwo.effectivePetName, 'darling');
      expect(WaifuDomain.mikasa.effectivePetName, 'darling'); // fallback
      expect(WaifuDomain.rem.effectivePetName, 'Master');
    });

    test('getById resolves known and fallback IDs', () {
      expect(WaifuDomain.getById('zero_two'), WaifuDomain.zeroTwo);
      expect(WaifuDomain.getById('rem'), WaifuDomain.rem);
      expect(WaifuDomain.getById('Default'), WaifuDomain.zeroTwo);
      expect(WaifuDomain.getById('Miku'), WaifuDomain.miku);
      expect(WaifuDomain.getById('unknown_id'), WaifuDomain.zeroTwo);
      expect(WaifuDomain.getById(null), WaifuDomain.zeroTwo);
    });

    test('Serialization and deserialization roundtrip', () {
      const original = WaifuDomain.rem;
      final json = original.toJson();
      final reconstructed = WaifuDomain.fromJson(json);

      expect(reconstructed.id, original.id);
      expect(reconstructed.name, original.name);
      expect(reconstructed.description, original.description);
      expect(reconstructed.personaKey, original.personaKey);
      expect(reconstructed.prompt, original.prompt);
      expect(reconstructed.aiLabel, original.aiLabel);
      expect(reconstructed.greetingLine, original.greetingLine);
      expect(reconstructed.safebooruTag, original.safebooruTag);
      expect(reconstructed.petName, original.petName);
      expect(reconstructed.affinityLevel, original.affinityLevel);
      expect(reconstructed.traits, original.traits);
      expect(reconstructed, original);
    });

    test('copyWith updates properties properly', () {
      final updated = WaifuDomain.zeroTwo.copyWith(
        name: 'Zero Two Bride',
        affinityLevel: 200,
        petName: 'Honey',
      );

      expect(updated.name, 'Zero Two Bride');
      expect(updated.affinityLevel, 200);
      expect(updated.petName, 'Honey');
      expect(updated.id, WaifuDomain.zeroTwo.id);
      expect(updated.traits, WaifuDomain.zeroTwo.traits);
    });
  });
}

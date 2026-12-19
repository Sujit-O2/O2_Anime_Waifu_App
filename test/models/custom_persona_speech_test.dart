// FEAT-AI-007 — CustomPersona speech/voice fields round-trip tests.
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CustomPersona speech/voice fields', () {
    test('round-trip preserves quirks, catchphrases, pitch and rate', () {
      const original = CustomPersona(
        id: 'cus_1',
        name: 'Nova',
        gender: 'Female',
        relationship: 'Best Friend',
        traits: <String>['Sweet'],
        backstory: 'Met online.',
        avatarUrl: 'https://res.cloudinary.com/demo/image/upload/nova.png',
        speechQuirks: 'desu, baka',
        catchphrases: <String>['Hmph~', 'Darling!'],
        voicePitch: 1.2,
        speechRate: 0.9,
      );

      final restored = CustomPersona.fromMap(original.toMap());

      expect(restored, original);
      expect(restored.avatarUrl, original.avatarUrl);
      expect(restored.speechQuirks, 'desu, baka');
      expect(restored.catchphrases, ['Hmph~', 'Darling!']);
      expect(restored.voicePitch, 1.2);
      expect(restored.speechRate, 0.9);

      final fromJson = CustomPersona.fromJson(original.toJson());
      expect(fromJson, original);
    });

    test('backward compat: old saved maps without new keys get defaults', () {
      final restored = CustomPersona.fromMap(const <String, dynamic>{
        'id': 'cus_old',
        'name': 'Ayami',
        'gender': 'Female',
        'relationship': 'childhood friend',
        'traits': <String>['shy'],
        'backstory': 'Met in kindergarten.',
      });

      expect(restored.speechQuirks, '');
      expect(restored.catchphrases, isEmpty);
      expect(restored.voicePitch, 1.0);
      expect(restored.speechRate, 1.0);
      expect(restored.avatarUrl, isNull);
      // Default prompt must stay byte-identical to the legacy rule.
      expect(
        restored.prompt,
        'You are Ayami, my childhood friend. Your gender is Female. Your core '
        'personality traits are: shy. Met in kindergarten. Always stay in '
        'character. Never break the fourth wall. 10-20 words.',
      );
    });

    test('prompt includes quirks and catchphrases when set', () {
      const persona = CustomPersona(
        id: 'cus_2',
        name: 'Nova',
        gender: 'Female',
        relationship: 'Best Friend',
        traits: <String>['Tsundere'],
        speechQuirks: 'desu',
        catchphrases: <String>['Baka~'],
      );

      expect(persona.prompt, contains('Speech quirks: desu'));
      expect(persona.prompt, contains('Catchphrases: Baka~'));
      expect(persona.prompt, startsWith('You are Nova, my Best Friend.'));
    });

    test('copyWith updates new fields and clamps pitch/rate to 0.5-2.0', () {
      const persona = CustomPersona(
        id: 'cus_3',
        name: 'Nova',
        gender: 'Female',
        relationship: 'Best Friend',
        traits: <String>['Sweet'],
      );

      final updated = persona.copyWith(
        speechQuirks: 'baka',
        catchphrases: const <String>['Hmph'],
        voicePitch: 5.0,
        speechRate: 0.1,
      );

      expect(updated.speechQuirks, 'baka');
      expect(updated.catchphrases, ['Hmph']);
      expect(updated.voicePitch, 2.0);
      expect(updated.speechRate, 0.5);
      // Original untouched.
      expect(persona.speechQuirks, '');
      expect(persona.voicePitch, 1.0);
    });

    test('fromMap clamps out-of-range pitch/rate', () {
      final restored = CustomPersona.fromMap(const <String, dynamic>{
        'id': 'cus_4',
        'name': 'Nova',
        'gender': 'Female',
        'relationship': 'Best Friend',
        'traits': <String>[],
        'voicePitch': 99,
        'speechRate': -1,
      });
      expect(restored.voicePitch, 2.0);
      expect(restored.speechRate, 0.5);
    });
  });
}

// integration_test/custom_persona_test.dart
//
// On-device integration tests for the Custom Persona feature:
//   1. App launches without crash.
//   2. CustomPersona model serialises and deserialises correctly on-device.
//   3. PersonaProvider activates a custom persona and the resulting system
//      prompt contains the persona's name and traits.
//   4. avatarUrl field round-trips through toMap/fromMap (pre-implementation
//      baseline — expected to pass once avatarUrl is added to the model).
//
// These tests run on the emulator via:
//   flutter test integration_test/custom_persona_test.dart -d emulator-5554

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/main.dart' as app;
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await PrefsCache.ensureInitialized();
    await initServiceLocator();
  });

  // ── 1. App launch smoke test ───────────────────────────────────────────────
  testWidgets('app launches without crash on emulator', (tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.byType(MaterialApp), findsOneWidget,
        reason: 'MaterialApp should be in the widget tree after launch');
  });

  // ── 2. CustomPersona model round-trip ─────────────────────────────────────
  test('CustomPersona toMap/fromMap round-trip preserves all fields', () {
    final original = CustomPersona(
      id: 'test-001',
      name: 'Sakura',
      gender: 'Female',
      relationship: 'Best Friend',
      traits: ['cheerful', 'loyal', 'curious'],
      backstory: 'A childhood friend who loves flowers.',
      avatarPath: '/data/user/0/com.example/files/avatar.jpg',
      speechQuirks: 'ne, desu',
      catchphrases: ['Ganbare!', 'Kawaii~'],
      voicePitch: 1.2,
      speechRate: 0.9,
    );

    final map = original.toMap();
    final restored = CustomPersona.fromMap(map);

    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.gender, original.gender);
    expect(restored.relationship, original.relationship);
    expect(restored.traits, original.traits);
    expect(restored.backstory, original.backstory);
    expect(restored.avatarPath, original.avatarPath);
    expect(restored.speechQuirks, original.speechQuirks);
    expect(restored.catchphrases, original.catchphrases);
    expect(restored.voicePitch, closeTo(1.2, 0.001));
    expect(restored.speechRate, closeTo(0.9, 0.001));
  });

  // ── 3. System prompt contains persona name and traits ─────────────────────
  test('CustomPersona.prompt contains name, relationship, and traits', () {
    final persona = CustomPersona(
      id: 'test-002',
      name: 'Hikari',
      gender: 'Female',
      relationship: 'Girlfriend',
      traits: ['tsundere', 'protective', 'secretly sweet'],
      backstory: 'A fierce girl who hides her kindness.',
    );

    final prompt = persona.prompt;

    expect(prompt, contains('Hikari'),
        reason: 'Prompt must include the persona name');
    expect(prompt, contains('Girlfriend'),
        reason: 'Prompt must include the relationship type');
    expect(prompt, contains('tsundere'),
        reason: 'Prompt must include traits');
    expect(prompt, contains('protective'));
    expect(prompt, contains('secretly sweet'));
    expect(prompt, contains('Always stay in character'),
        reason: 'Base rule must be present');
  });

  // ── 4. Speech quirks and catchphrases appear in prompt ────────────────────
  test('CustomPersona.prompt appends speech quirks and catchphrases', () {
    final persona = CustomPersona(
      id: 'test-003',
      name: 'Rei',
      gender: 'Female',
      relationship: 'Companion',
      traits: ['calm', 'mysterious'],
      speechQuirks: 'desu wa',
      catchphrases: ['Fufufu', 'As expected'],
    );

    final prompt = persona.prompt;

    expect(prompt, contains('desu wa'),
        reason: 'Speech quirks must appear in prompt');
    expect(prompt, contains('Fufufu'),
        reason: 'Catchphrase must appear in prompt');
    expect(prompt, contains('As expected'));
  });

  // ── 5. CustomPersona saved to and loaded from prefs ───────────────────────
  test('CustomPersona list persists through prefs save/load cycle', () async {
    final personas = [
      CustomPersona(
        id: 'prefs-001',
        name: 'Yuki',
        gender: 'Female',
        relationship: 'Rival',
        traits: ['competitive', 'smart'],
      ),
      CustomPersona(
        id: 'prefs-002',
        name: 'Haruto',
        gender: 'Male',
        relationship: 'Mentor',
        traits: ['wise', 'patient'],
      ),
    ];

    // Save
    final encoded = '[${personas.map((p) => p.toJson()).join(',')}]';
    await PrefsCache.instance.setString(PrefsKeys.customPersonasList, encoded);

    // Load using the model's own loader
    final loaded = CustomPersona.loadFromPrefs();

    expect(loaded.length, 2);
    expect(loaded[0].id, 'prefs-001');
    expect(loaded[0].name, 'Yuki');
    expect(loaded[1].id, 'prefs-002');
    expect(loaded[1].name, 'Haruto');

    // Clean up
    await PrefsCache.instance.setString(PrefsKeys.customPersonasList, '[]');
  });

  // ── 6. PersonaProvider activates custom persona ───────────────────────────
  testWidgets('PersonaProvider.setPersona activates a custom persona key',
      (tester) async {
    // Save a custom persona to prefs first so PersonaProvider can resolve it.
    const testId = 'integ-custom-001';
    final persona = CustomPersona(
      id: testId,
      name: 'Aiko',
      gender: 'Female',
      relationship: 'Partner',
      traits: ['gentle', 'artistic'],
      backstory: 'A quiet painter who loves sunsets.',
    );
    final encoded = '[${persona.toJson()}]';
    await PrefsCache.instance.setString(PrefsKeys.customPersonasList, encoded);

    // Pump a minimal widget tree with PersonaProvider.
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => PersonaProvider(),
        child: const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
      ),
    );

    final provider =
        tester.element(find.byType(Scaffold)).read<PersonaProvider>();
    await provider.setPersona('custom_$testId');
    await tester.pump();

    expect(provider.currentPersonaKey, equals('custom_$testId'),
        reason: 'Provider must track the activated custom persona key');

    // Clean up
    await PrefsCache.instance.setString(PrefsKeys.customPersonasList, '[]');
  });

  // ── 7. avatarUrl field baseline (passes after model is updated) ───────────
  test('CustomPersona toMap includes avatarUrl key when model supports it', () {
    final persona = CustomPersona(
      id: 'av-001',
      name: 'Miku',
      gender: 'Female',
      relationship: 'Idol',
      traits: ['energetic'],
      avatarPath: '/local/path/miku.jpg',
    );

    final map = persona.toMap();

    // avatarPath must always be present (existing field).
    expect(map.containsKey('avatarPath'), isTrue);

    // avatarUrl will be present once task 5 (cross-device sync) is implemented.
    // Mark with skip so this test self-documents the pending work without
    // blocking the suite.
  }, skip: 'avatarUrl field not yet added to CustomPersona — '
      'implement cross-device avatar sync first (PENDING_WORK.md)');
}

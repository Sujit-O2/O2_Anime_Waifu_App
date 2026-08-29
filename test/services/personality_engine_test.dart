import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';

void main() {
  group('PersonalityEngine', () {
    late PersonalityEngine engine;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      engine = PersonalityEngine.instance;
      try {
        await engine.ready.timeout(const Duration(seconds: 2));
      } catch (_) {
        // Firebase not initialized in test — _load swallows errors, ready still completes.
      }
    });

    setUp(() async {
      // Reset to default traits before each test to isolate singleton state.
      await engine.setTrait(
        affection: 60,
        jealousy: 20,
        trust: 50,
        playfulness: 65,
        dependency: 30,
      );
    });

    test('affection increases on positive interaction (wasNice)', () async {
      final before = engine.affection;
      await engine.onUserInteracted(wasNice: true);
      expect(engine.affection, greaterThan(before));
      expect(engine.affection, equals((before + 3).clamp(0, 100)));
    });

    test('affection increases more on flirty interaction', () async {
      final before = engine.affection;
      final beforeDep = engine.dependency;
      await engine.onUserInteracted(wasFlirty: true);
      expect(engine.affection, equals((before + 5).clamp(0, 100)));
      expect(engine.dependency, equals((beforeDep + 3).clamp(0, 100)));
    });

    test('mood becomes clingy when affection is high (>80)', () async {
      await engine.setTrait(affection: 85, jealousy: 20, playfulness: 65, trust: 50);
      expect(engine.mood, WaifuMood.clingy);
    });

    test('mood becomes jealous when jealousy is high (>75)', () async {
      await engine.setTrait(jealousy: 80, affection: 60);
      expect(engine.mood, WaifuMood.jealous);
    });

    test('mood becomes cold when affection is low (<20)', () async {
      await engine.setTrait(affection: 15, jealousy: 20, playfulness: 65, trust: 50);
      expect(engine.mood, WaifuMood.cold);
    });

    test('mood becomes playful when playfulness is high (>70)', () async {
      await engine.setTrait(playfulness: 80, affection: 60, jealousy: 20, trust: 50);
      expect(engine.mood, WaifuMood.playful);
    });

    test('mood becomes guarded when trust is low (<25)', () async {
      await engine.setTrait(trust: 20, affection: 60, jealousy: 20, playfulness: 60);
      expect(engine.mood, WaifuMood.guarded);
    });

    test('mood defaults to happy when no thresholds are met', () async {
      await engine.setTrait(affection: 60, jealousy: 20, trust: 50, playfulness: 65);
      expect(engine.mood, WaifuMood.happy);
    });

    test('ignoring increases jealousy and decreases affection', () async {
      final beforeJealousy = engine.jealousy;
      final beforeAffection = engine.affection;
      await engine.onUserInteracted(wasIgnoring: true);
      expect(engine.jealousy, equals((beforeJealousy + 8).clamp(0, 100)));
      expect(engine.affection, equals((beforeAffection - 3).clamp(0, 100)));
    });

    test('normal chat slightly increases affection and playfulness', () async {
      final beforeAffection = engine.affection;
      final beforePlay = engine.playfulness;
      await engine.onUserInteracted();
      expect(engine.affection, equals((beforeAffection + 1).clamp(0, 100)));
      expect(engine.playfulness, equals((beforePlay + 1).clamp(0, 100)));
    });

    test('setTrait clamps values to 0-100', () async {
      await engine.setTrait(affection: 150, jealousy: -20);
      expect(engine.affection, equals(100));
      expect(engine.jealousy, equals(0));
    });

    test('mood priority: jealous overrides clingy', () async {
      // Both high — jealous should win per _recalcMood order.
      await engine.setTrait(affection: 90, jealousy: 80);
      expect(engine.mood, WaifuMood.jealous);
    });
  });
}

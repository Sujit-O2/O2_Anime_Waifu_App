import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/advanced_personalization_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `AdvancedPersonalizationEngine` previously manufactured "similar content"
/// ids (`similar_<type>:<id>:1..3`) that resolved to nothing. With no content
/// catalogue or recommendation backend in this build, the prediction paths
/// must return an empty list rather than invented identifiers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AdvancedPersonalizationEngine engine;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    engine = AdvancedPersonalizationEngine();
    await engine.initialize();
  });

  group('AdvancedPersonalizationEngine content prediction', () {
    test('returns no predictions when nothing was recorded', () async {
      expect(await engine.predictNextContent(), isEmpty);
      expect(await engine.getRecommendedAnime(), isEmpty);
    });

    test('returns no predictions even after interactions are recorded',
        () async {
      for (var i = 0; i < 5; i++) {
        await engine.recordInteraction(
          contentType: 'anime',
          contentId: 'show_$i',
          action: 'view',
          duration: 120,
        );
      }

      expect(await engine.predictNextContent(), isEmpty);
      expect(await engine.getRecommendedAnime(), isEmpty);
    });

    test('never emits a manufactured similar-content id', () async {
      await engine.recordInteraction(
        contentType: 'anime',
        contentId: 'frieren',
        action: 'like',
        duration: 300,
      );

      final predictions = await engine.predictNextContent();
      for (final id in predictions) {
        expect(id, isNot(startsWith('similar_')));
      }

      final recommendations = await engine.getRecommendedAnime();
      for (final id in recommendations) {
        expect(id, isNot(contains('similar_')));
      }
    });

    test('recommendations contain only ids this service actually recorded',
        () async {
      await engine.recordInteraction(
        contentType: 'anime',
        contentId: 'frieren',
        action: 'like',
        duration: 300,
      );

      final recommendations = await engine.getRecommendedAnime();
      final profile = await engine.getProfile();
      expect(recommendations, isNot(contains('show_1')));
      expect(recommendations.every(profile.topInterests.contains), isTrue);
    });

    test('personalization report states that nothing was predicted', () async {
      await engine.recordInteraction(
        contentType: 'anime',
        contentId: 'frieren',
        action: 'like',
        duration: 300,
      );

      final report = await engine.generatePersonalizationReport();
      expect(report, contains('no recommendation source configured'));
      expect(report, isNot(contains('similar_')));
    });
  });
}
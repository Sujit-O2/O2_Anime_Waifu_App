import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';

void main() {
  setUp(() async {
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues({});
    await PrefsCache.ensureInitialized();
    AffectionService.instance.reset();
  });

  group('AffectionService', () {
    test('initial points is 0', () {
      expect(AffectionService.instance.points, 0);
    });

    test('addPoints increases points', () async {
      await AffectionService.instance.addPoints(100);
      expect(AffectionService.instance.points, 100);
    });
  });

  group('RelationshipProgressionService', () {
    test('currentStage returns stranger at 0 points', () {
      final stage = RelationshipProgressionService.instance.currentStage;
      expect(stage.name.toLowerCase(), contains('stranger'));
    });
  });

  group('MoodService', () {
    test('moodDisplay returns emoji+label', () {
      final result = MoodService.moodDisplay(WaifuMood.happy);
      expect(result, contains('😊'));
      expect(result.split(' ').length, greaterThanOrEqualTo(2));
    });
  });
}

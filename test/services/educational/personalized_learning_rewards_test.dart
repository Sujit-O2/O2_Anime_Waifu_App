import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/educational/personalized_learning_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    AffectionService.instance.reset();
  });

  tearDown(AffectionService.instance.reset);

  test(
    'finishing a learning session grants its completion reward once',
    () async {
      final service = PersonalizedLearningService.instance;
      await service.initialize();
      final recommendation = await service.generateRecommendation(
        userId: 'learning-reward-test',
        category: SkillCategory.programming,
        difficulty: DifficultyLevel.beginner,
        interests: const <String>['Flutter'],
        completedTopics: const <String>[],
      );
      await service.startLearningSession(
        recommendationId: recommendation.id,
        userId: 'learning-reward-test',
      );
      final session = service.getSessions().first;

      await service.completeSession(session.id);
      await service.completeSession(session.id);

      expect(AffectionService.instance.points, 10);
      expect(service.getSessions().first.completed, isTrue);
      expect(service.getSessions().first.progress, 100);
    },
  );

  test(
    'completing the final path module grants its module and path rewards',
    () async {
      final service = PersonalizedLearningService.instance;
      await service.initialize();
      final path = await service.createLearningPath(
        title: 'Reward test path',
        description: 'Test module progression',
        category: SkillCategory.programming,
        difficulty: DifficultyLevel.beginner,
        estimatedHours: 1,
        topics: const <String>['Dart'],
        prerequisites: const <String>[],
      );
      await service.addModuleToPath(
        pathId: path.id,
        title: 'Dart basics',
        description: 'Variables and types',
        resources: const <String>[],
        estimatedMinutes: 20,
      );
      final module = service.getPaths().first.modules.first;

      await service.addModuleToPathAndComplete(path.id, module.id);
      await service.addModuleToPathAndComplete(path.id, module.id);

      expect(
        AffectionService.instance.points,
        PersonalizedLearningService.moduleCompletionPoints +
            PersonalizedLearningService.pathCompletionBonusPoints,
      );
      expect(service.getPaths().first.progress, 100);
    },
  );
}

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A milestone celebration is the kind of reward a user should never be able to
/// farm: reaching 100 points twice has to stay worth 100 points, not two
/// celebrations. These tests pin the at-most-once behaviour so a future refactor
/// cannot quietly reintroduce replay (the reason the original in-memory
/// `_crossed` set was unusable).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> seed({List<String> celebrated = const [], int level = 0}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (celebrated.isNotEmpty)
        PrefsKeys.lastCelebratedMilestone: celebrated,
      if (level > 0) PrefsKeys.lastCelebratedLevel: level,
    });
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
    AffectionService.instance.reset();
  }

  tearDown(AffectionService.instance.reset);

  group('AffectionService milestone celebration', () {
    test('celebration milestones are ascending and positive', () {
      const milestones = AffectionService.celebrationMilestones;
      expect(milestones, isNotEmpty);
      for (var i = 1; i < milestones.length; i++) {
        expect(milestones[i], greaterThan(milestones[i - 1]));
      }
    });

    test('crossing a milestone emits it once', () async {
      await seed();
      final seen = <int>[];
      AffectionService.instance.onPointsMilestone.listen(seen.add);

      await AffectionService.instance.addPoints(40);
      expect(seen, isEmpty, reason: '40 points is below every milestone');

      await AffectionService.instance.addPoints(70);
      await Future<void>.delayed(Duration.zero);
      expect(seen, <int>[100]);
    });

    test('the same milestone is never emitted twice', () async {
      await seed();
      final seen = <int>[];
      AffectionService.instance.onPointsMilestone.listen(seen.add);

      await AffectionService.instance.addPoints(120);
      await Future<void>.delayed(Duration.zero);
      expect(seen, <int>[100]);

      // Earning more points crosses 500 then 1000 for the first time, so those
      // fire — but 100 must never come round again.
      await AffectionService.instance.addPoints(500);
      await AffectionService.instance.addPoints(500);
      await Future<void>.delayed(Duration.zero);
      expect(
        seen,
        <int>[100, 500, 1000],
        reason: 'each milestone fires once, in order, and never repeats',
      );

      // Further earnings that stay under the next milestone are silent.
      await AffectionService.instance.addPoints(1000);
      await Future<void>.delayed(Duration.zero);
      expect(seen, <int>[100, 500, 1000]);
    });

    test('an already-celebrated milestone stays celebrated after a relaunch',
        () async {
      await seed(celebrated: const ['100']);
      final seen = <int>[];
      AffectionService.instance.onPointsMilestone.listen(seen.add);

      await AffectionService.instance.addPoints(200);
      await Future<void>.delayed(Duration.zero);
      expect(seen, isEmpty);
    });

    test('level up emits the new level once', () async {
      await seed();
      final levels = <int>[];
      AffectionService.instance.onLevelUp.listen(levels.add);

      await AffectionService.instance.addPoints(250);
      await Future<void>.delayed(Duration.zero);
      expect(levels, <int>[3]);
      expect(AffectionService.instance.level, 3);

      await AffectionService.instance.addPoints(10);
      await Future<void>.delayed(Duration.zero);
      expect(levels, <int>[3], reason: 'same level must not re-announce');
    });

    test('removing points never replays a celebration', () async {
      await seed(celebrated: const ['100'], level: 3);
      final seen = <int>[];
      final levels = <int>[];
      AffectionService.instance.onPointsMilestone.listen(seen.add);
      AffectionService.instance.onLevelUp.listen(levels.add);

      await AffectionService.instance.addPoints(150);
      await AffectionService.instance.removePoints(150);
      await Future<void>.delayed(Duration.zero);

      expect(seen, isEmpty);
      expect(levels, isEmpty);
    });
  });
}
import 'package:anime_waifu/screens/games/dating_sim_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('endingForAffection', () {
    test('romance at/above threshold', () {
      expect(endingForAffection(kRomanceThreshold), DatingEnding.romance);
      expect(endingForAffection(999), DatingEnding.romance);
    });
    test('friendship in middle band', () {
      expect(endingForAffection(kFriendshipThreshold), DatingEnding.friendship);
      expect(endingForAffection(kRomanceThreshold - 1), DatingEnding.friendship);
    });
    test('distant below friendship threshold', () {
      expect(endingForAffection(0), DatingEnding.distant);
      expect(endingForAffection(-10), DatingEnding.distant);
    });
  });

  group('script shape', () {
    test('3 chapters, 4-6 scenes each, choices have 2-3 options', () {
      final script = buildDatingSimScript();
      expect(script, hasLength(3));
      for (final chapter in script) {
        expect(chapter.scenes.length, inInclusiveRange(4, 6));
        for (final scene in chapter.scenes) {
          expect(scene.dialogue, isNotEmpty);
          expect(scene.background, contains('bg.webp'));
          if (scene.isChoice) {
            expect(scene.choices.length, inInclusiveRange(2, 3));
          }
        }
      }
      final choiceScenes =
          script.expand((c) => c.scenes).where((s) => s.isChoice);
      expect(choiceScenes, isNotEmpty);
    });
    test('max affection reaches romance threshold', () {
      expect(DatingSimEngine().maxAffection,
          greaterThanOrEqualTo(kRomanceThreshold));
    });
  });

  group('DatingSimEngine.advance', () {
    test('positive choice raises affection and advances scene', () {
      final engine = DatingSimEngine();
      const start = DatingSimProgress();
      final scene = engine.sceneAt(start)!;
      expect(scene.isChoice, isTrue);
      final next = engine.advance(start, scene.choices.firstWhere(
          (c) => c.affectionDelta > 0));
      expect(next.affection, greaterThan(0));
      expect(next.sceneIndex, 1);
    });
    test('negative choice lowers affection', () {
      final engine = DatingSimEngine();
      const start = DatingSimProgress(affection: 10);
      final scene = engine.sceneAt(start)!;
      final neg = scene.choices.firstWhere((c) => c.affectionDelta < 0);
      expect(engine.advance(start, neg).affection, lessThan(10));
    });
    test('crossing chapter boundary resets scene index', () {
      final engine = DatingSimEngine();
      final lastSceneOfCh1 = engine.script[0].scenes.length - 1;
      final p = DatingSimProgress(chapterIndex: 0, sceneIndex: lastSceneOfCh1);
      final next = engine.advance(p, null);
      expect(next.chapterIndex, 1);
      expect(next.sceneIndex, 0);
    });
    test('full playthrough via best choices yields romance', () {
      final engine = DatingSimEngine();
      var p = const DatingSimProgress();
      while (!p.isFinished) {
        final scene = engine.sceneAt(p);
        if (scene == null) break;
        final best = scene.isChoice
            ? scene.choices.reduce((a, b) =>
                a.affectionDelta >= b.affectionDelta ? a : b)
            : null;
        p = engine.advance(p, best);
      }
      expect(p.isFinished, isTrue);
      expect(p.ending, DatingEnding.romance);
    });
    test('full playthrough via worst choices yields distant', () {
      final engine = DatingSimEngine();
      var p = const DatingSimProgress();
      while (!p.isFinished) {
        final scene = engine.sceneAt(p);
        if (scene == null) break;
        final worst = scene.isChoice
            ? scene.choices.reduce((a, b) =>
                a.affectionDelta <= b.affectionDelta ? a : b)
            : null;
        p = engine.advance(p, worst);
      }
      expect(p.ending, DatingEnding.distant);
    });
  });

  group('CG gallery', () {
    test('chapter CGs unlock by progress; endings unlock by id', () {
      final cgs = buildCgGallery(
        unlockedEndingIds: {DatingEnding.romance.id},
        reachedChapter: 0,
      );
      expect(cgs, hasLength(3 + DatingEnding.values.length));
      expect(cgs.firstWhere((c) => c.id == 'chapter_0').unlocked, isTrue);
      expect(cgs.firstWhere((c) => c.id == 'chapter_2').unlocked, isFalse);
      expect(
          cgs.firstWhere((c) => c.id == 'ending_romance').unlocked, isTrue);
      expect(
          cgs.firstWhere((c) => c.id == 'ending_distant').unlocked, isFalse);
      for (final cg in cgs) {
        expect(cg.asset, contains('bg.webp'));
      }
    });
  });
}

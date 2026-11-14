import 'package:anime_waifu/models/companion/companion_state.dart';
import 'package:anime_waifu/widgets/live2d/live2d_expression_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('live2DMouthLevel', () {
    test('quantizes mouthOpen into 11 levels', () {
      expect(live2DMouthLevel(0.0), 0);
      expect(live2DMouthLevel(0.05), 1); // 0.05 * 10 = 0.5 → rounds to 1
      expect(live2DMouthLevel(0.5), 5);
      expect(live2DMouthLevel(1.0), 10);
    });

    test('clamps out-of-range values', () {
      expect(live2DMouthLevel(-3), 0);
      expect(live2DMouthLevel(7), 10);
      expect(live2DMouthLevel(0.49), 5);
    });
  });

  group('live2DSpeechExpressionIndex', () {
    test('base index matches the model3 registration block', () {
      expect(kLive2DSpeechExpressionBase, 16);
      expect(kLive2DMouthLevels, 11);
    });

    test('neutral level 0 lands on the first composite', () {
      expect(live2DSpeechExpressionIndex(Live2DMood.neutral, 0), 16);
    });

    test('layout is mood-major and stays inside the 66-entry block', () {
      final seen = <int>{};
      for (final mood in Live2DMood.values) {
        for (var level = 0; level < kLive2DMouthLevels; level++) {
          final index = live2DSpeechExpressionIndex(mood, level);
          expect(seen.add(index), isTrue, reason: 'duplicate index $index');
          expect(index, inInclusiveRange(16, 81));
          expect(
            index,
            16 + mood.index * kLive2DMouthLevels + level,
          );
        }
      }
      expect(seen.length, Live2DMood.values.length * kLive2DMouthLevels);
      expect(seen.length, 66);
    });

    test('level is clamped', () {
      expect(
        live2DSpeechExpressionIndex(Live2DMood.focused, 99),
        live2DSpeechExpressionIndex(Live2DMood.focused, 10),
      );
      expect(
        live2DSpeechExpressionIndex(Live2DMood.focused, -4),
        live2DSpeechExpressionIndex(Live2DMood.focused, 0),
      );
    });
  });

  group('mood expression indices stay in the original block', () {
    test('every mood maps below the speech base', () {
      kLive2DMoodExpressionIndex.forEach((mood, index) {
        expect(index, lessThan(kLive2DSpeechExpressionBase), reason: '$mood');
      });
      expect(kLive2DMoodExpressionIndex.length, Live2DMood.values.length);
    });
  });

  group('live2DMoodFromCompanion', () {
    test('non-neutral affects win over mode', () {
      expect(
        live2DMoodFromCompanion(CompanionAffect.happy, CompanionMode.error),
        Live2DMood.happy,
      );
      expect(
        live2DMoodFromCompanion(
          CompanionAffect.surprised,
          CompanionMode.idle,
        ),
        Live2DMood.happy,
      );
      expect(
        live2DMoodFromCompanion(CompanionAffect.sad, CompanionMode.idle),
        Live2DMood.sad,
      );
      expect(
        live2DMoodFromCompanion(CompanionAffect.sleepy, CompanionMode.idle),
        Live2DMood.focused,
      );
    });

    test('neutral affect falls back to the mode mapping', () {
      expect(
        live2DMoodFromCompanion(
          CompanionAffect.neutral,
          CompanionMode.idle,
        ),
        Live2DMood.neutral,
      );
      expect(
        live2DMoodFromCompanion(
          CompanionAffect.neutral,
          CompanionMode.planning,
        ),
        Live2DMood.focused,
      );
      expect(
        live2DMoodFromCompanion(
          CompanionAffect.neutral,
          CompanionMode.executing,
        ),
        Live2DMood.happy,
      );
      expect(
        live2DMoodFromCompanion(
          CompanionAffect.neutral,
          CompanionMode.awaitingApproval,
        ),
        Live2DMood.excited,
      );
      expect(
        live2DMoodFromCompanion(CompanionAffect.neutral, CompanionMode.error),
        Live2DMood.angry,
      );
    });
  });
}

/// AL1–AL45 verification tests: pure-Dart coverage for the global
/// architecture pattern utilities. No Firebase, plugins, or widgets.
library;

import 'package:anime_waifu/core/animations/animate_decision.dart';
import 'package:anime_waifu/core/firestore/firestore_projection.dart';
import 'package:anime_waifu/core/models/strict_model_exemplar.dart';
import 'package:anime_waifu/core/sanitize/text_sanitizer.dart';
import 'package:anime_waifu/core/services/achievement_guard.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/theme/app_contrast.dart';
import 'package:anime_waifu/core/theme/math_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AL2/AL17 TextSanitizer', () {
    test('strips HTML tags for Firestore', () {
      expect(
        TextSanitizer.sanitizeForFirestore('hi <script>alert(1)</script>'),
        'hi alert(1)',
      );
    });

    test('strips control characters but keeps newlines', () {
      expect(
        TextSanitizer.sanitizeForPrompt('a\x00b\x1Fc\n\td'),
        'abc\n\td',
      );
      expect(
        TextSanitizer.sanitizeForPrompt('line1\nline2\tindented'),
        'line1\nline2\tindented',
      );
    });

    test('neutralizes prompt-breaking fences', () {
      expect(
        TextSanitizer.sanitizeForPrompt('```code```'),
        "'''code'''",
      );
    });

    test('enforces maxLength', () {
      expect(
        TextSanitizer.sanitizeForFirestore('123456789', maxLength: 5),
        '12345',
      );
    });

    test('sanitizeMap recurses into nested maps', () {
      final out = TextSanitizer.sanitizeMapForFirestore({
        'a': '<b>x</b>',
        'nested': {'b': 'y\x00z'},
        'n': 3,
      });
      expect(out['a'], 'x');
      expect((out['nested'] as Map)['b'], 'yz');
      expect(out['n'], 3);
    });
  });

  group('AL23 HapticGate', () {
    test('run executes only when enabled', () {
      HapticGate.sync(true);
      var ran = false;
      HapticGate.run(() => ran = true);
      expect(ran, isTrue);
      HapticGate.sync(false);
      HapticGate.run(() => ran = false);
      expect(ran, isTrue); // unchanged: gated off
      HapticGate.sync(true); // restore for other tests
    });
  });

  group('AL28 AppContrast', () {
    test('black on white meets AA text', () {
      expect(
        AppContrast.meetsAA(
            const Color(0xFF000000), const Color(0xFFFFFFFF)),
        isTrue,
      );
    });

    test('readableOn picks the higher-contrast pole', () {
      expect(
        AppContrast.readableOn(const Color(0xFF000000)),
        const Color(0xFFFFFFFF),
      );
      expect(
        AppContrast.readableOn(const Color(0xFFFFFFFF)),
        const Color(0xFF000000),
      );
    });
  });

  group('AL29 AnimMath docs', () {
    test('tau is a full circle', () {
      expect(AnimMath.tau, closeTo(2 * AnimMath.pi, 1e-12));
    });
  });

  group('AL6 AnimateDecision', () {
    test('documents the skip with a revisit threshold', () {
      expect(AnimateDecision.rationale, contains('skipped'));
      expect(AnimateDecision.revisitThresholdSteps, 4);
    });
  });

  group('AL10 AchievementGuard', () {
    setUp(AchievementGuard.resetForTests);

    test('rejects unknown badge ids when catalog registered', () {
      AchievementGuard.registerCatalog(['first_message']);
      expect(AchievementGuard.check('first_message'), isTrue);
      expect(AchievementGuard.check('hacked_admin'), isFalse);
    });

    test('throttles unlock bursts', () {
      AchievementGuard.registerCatalog(['b']);
      final t = DateTime(2026, 1, 1);
      for (var i = 0; i < AchievementGuard.maxUnlocksPerWindow; i++) {
        expect(
          AchievementGuard.check('b',
              now: t.add(Duration(seconds: i))),
          isTrue,
        );
      }
      expect(
        AchievementGuard.check('b', now: t.add(const Duration(seconds: 30))),
        isFalse,
      );
    });
  });

  group('AL25 StrictKeyValue', () {
    test('round-trips through JSON with strict casts', () {
      const kv = StrictKeyValue(
          key: 'k', value: '{"a":1}', updatedAtMs: 123);
      final back = StrictKeyValue.fromJson(kv.toJson());
      expect(back.key, 'k');
      expect(back.value, '{"a":1}');
      expect(back.updatedAtMs, 123);
    });
  });

  group('AL40 FirestoreProjection.project', () {
    test('selects only requested keys with dot-path support', () {
      final out = FirestoreProjection.project({
        'badges': ['a'],
        'updatedAt': 'x',
        'stats': {'level': 3, 'xp': 10},
      }, {
        'badges',
        'stats.level',
        'missing',
      });
      expect(out.keys, unorderedEquals(['badges', 'stats.level']));
      expect(out['stats.level'], 3);
    });
  });
}

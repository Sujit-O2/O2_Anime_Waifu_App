// Unit tests for WakeWordService pipeline helpers.
// The old Dart-side mel/delta/SG APIs (buildMelTensorForTest, savgolCoeffsForTest,
// savgolDeltaForTest) were removed when switching to the LiveKit 3-stage ONNX
// pipeline (melspectrogram.onnx -> embedding_model.onnx -> all_companions.onnx).
// This file now tests the remaining pure-Dart utilities:
//   • WakeWordService.flattenForTest  — ONNX nested-list flattener
//   • WakeWordService.testProcessProbability — confirmation engine facade
import 'dart:typed_data';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('flattenToFloat32', () {
    test('flat list of ints', () {
      final result = WakeWordService.flattenForTest([1, 2, 3]);
      expect(result, Float32List.fromList([1, 2, 3]));
    });

    test('nested list [[a, b], [c, d]]', () {
      final result = WakeWordService.flattenForTest([
        [1.0, 2.0],
        [3.0, 4.0],
      ]);
      expect(result.length, 4);
      expect(result[0], closeTo(1.0, 1e-9));
      expect(result[3], closeTo(4.0, 1e-9));
    });

    test('deeply nested list', () {
      final result = WakeWordService.flattenForTest([
        [
          [0.5],
        ],
        [
          [0.25],
        ],
      ]);
      expect(result.length, 2);
      expect(result[0], closeTo(0.5, 1e-9));
      expect(result[1], closeTo(0.25, 1e-9));
    });

    test('empty list returns empty Float32List', () {
      final result = WakeWordService.flattenForTest([]);
      expect(result.length, 0);
    });

    test('mixed depth list', () {
      final result = WakeWordService.flattenForTest([
        1,
        [2, 3],
        [
          [4],
        ],
      ]);
      expect(result.length, 4);
      expect(result[0], closeTo(1.0, 1e-9));
      expect(result[1], closeTo(2.0, 1e-9));
      expect(result[2], closeTo(3.0, 1e-9));
      expect(result[3], closeTo(4.0, 1e-9));
    });
  });

  group('WakeWordService confirmation engine (via facade)', () {
    // We use a fresh WakeWordService singleton per test by calling
    // setTestCallback which marks _initialized=true without loading ONNX.
    // After each test we call dispose() which resets the singleton internally.

    setUp(() {
      WakeWordService().setTestCallback((_) {});
    });

    tearDown(() async {
      // dispose() nulls _instance internally so the next test gets a fresh one.
      await WakeWordService().dispose();
    });

    test(
      'fires after N consecutive crossings (default thr=0.86, consec=3)',
      () {
        final svc = WakeWordService();
        // Default threshold = 0.86, consecutiveNeeded = 3.
        // 1st crossing: 1/3 -> false
        expect(svc.testProcessProbability(0.88), isFalse);
        // 2nd crossing: 2/3 -> false
        expect(svc.testProcessProbability(0.88), isFalse);
        // 3rd crossing: 3/3 -> fires
        expect(svc.testProcessProbability(0.88), isTrue);
        expect(svc.testFireCount, 1);
      },
    );

    test('fast-pass fires immediately on very confident score (>= 0.96)', () {
      final svc = WakeWordService();
      // Default fastPassThreshold = 0.96.
      expect(svc.testProcessProbability(0.97), isTrue);
      expect(svc.testFireCount, 1);
    });

    test('sub-threshold score returns false and resets streak', () {
      final svc = WakeWordService();
      svc.testProcessProbability(0.88); // 1/3
      expect(svc.testProcessProbability(0.50), isFalse); // reset
      expect(svc.testFireCount, 0);
      // Need fresh 3 consecutive again
      svc.testProcessProbability(0.88); // 1/3
      svc.testProcessProbability(0.88); // 2/3
      expect(svc.testProcessProbability(0.88), isTrue); // 3/3
      expect(svc.testFireCount, 1);
    });

    test('strict mode raises threshold to 0.90, consecutive stays 3', () {
      final svc = WakeWordService();
      svc.setStrictMode(true);
      // strict: thr=0.90, consec=3
      expect(svc.testProcessProbability(0.92), isFalse); // 1/3
      expect(svc.testProcessProbability(0.92), isFalse); // 2/3
      expect(svc.testProcessProbability(0.92), isTrue); // 3/3 -> fire
      expect(svc.testFireCount, 1);
    });
  });

  group('all_companions profile mapping', () {
    // Class order must match all_companions.onnx `class_names` metadata and
    // WaifuProfiles.all: [zero_two, rem, celty, mikasa].
    test('loadedKeywords lists every companion in model order', () {
      expect(WakeWordService().loadedKeywords, [
        'zero_two',
        'rem',
        'celty',
        'mikasa',
      ]);
    });

    test('keywordIndexForProfileId maps ids and legacy names', () {
      expect(WakeWordService.keywordIndexForProfileId('zero_two'), 0);
      expect(WakeWordService.keywordIndexForProfileId('rem'), 1);
      expect(WakeWordService.keywordIndexForProfileId('celty'), 2);
      expect(WakeWordService.keywordIndexForProfileId('mikasa'), 3);
      // Legacy persona strings normalize onto the same classes.
      expect(WakeWordService.keywordIndexForProfileId('Default'), 0);
      expect(WakeWordService.keywordIndexForProfileId('Rem'), 1);
      expect(WakeWordService.keywordIndexForProfileId('Celty'), 2);
      expect(WakeWordService.keywordIndexForProfileId('Mikasa'), 3);
      // Unknown / empty falls back to zero_two.
      expect(WakeWordService.keywordIndexForProfileId('custom_uuid'), 0);
      expect(WakeWordService.keywordIndexForProfileId(null), 0);
      expect(WakeWordService.keywordIndexForProfileId(''), 0);
    });

    test('setActiveProfileId pins the active class until cleared', () {
      final svc = WakeWordService();
      svc.setActiveProfileId('rem');
      expect(svc.activeKeywordIndex, 1);
      expect(svc.activeKeywordLabel, 'rem');
      svc.setActiveProfileId('mikasa');
      expect(svc.activeKeywordIndex, 3);
      expect(svc.activeKeywordLabel, 'mikasa');
      svc.setActiveProfileId(null);
      // Cleared: tracks WaifuProfiles.current again (zero_two default here,
      // no persisted persona in this unit test).
      expect(
        svc.loadedKeywords[svc.activeKeywordIndex],
        svc.activeKeywordLabel,
      );
    });
  });
}

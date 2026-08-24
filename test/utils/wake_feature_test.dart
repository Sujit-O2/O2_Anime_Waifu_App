// Unit tests for WakeWordService pipeline helpers.
// The old Dart-side mel/delta/SG APIs (buildMelTensorForTest, savgolCoeffsForTest,
// savgolDeltaForTest) were removed when switching to the LiveKit 3-stage ONNX
// pipeline (melspectrogram.onnx -> embedding_model.onnx -> zerotwo.onnx).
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
      final result =
          WakeWordService.flattenForTest([[1.0, 2.0], [3.0, 4.0]]);
      expect(result.length, 4);
      expect(result[0], closeTo(1.0, 1e-9));
      expect(result[3], closeTo(4.0, 1e-9));
    });

    test('deeply nested list', () {
      final result =
          WakeWordService.flattenForTest([[[0.5]], [[0.25]]]);
      expect(result.length, 2);
      expect(result[0], closeTo(0.5, 1e-9));
      expect(result[1], closeTo(0.25, 1e-9));
    });

    test('empty list returns empty Float32List', () {
      final result = WakeWordService.flattenForTest([]);
      expect(result.length, 0);
    });

    test('mixed depth list', () {
      final result =
          WakeWordService.flattenForTest([1, [2, 3], [[4]]]);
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

    test('fires after N consecutive crossings (default thr=0.80, consec=2)',
        () {
      final svc = WakeWordService();
      // Default threshold = 0.80, consecutiveNeeded = 2.
      // 1st crossing: 1/2 -> false
      expect(svc.testProcessProbability(0.85), isFalse);
      // 2nd crossing: 2/2 -> fires
      expect(svc.testProcessProbability(0.85), isTrue);
      expect(svc.testFireCount, 1);
    });

    test('fast-pass fires immediately on very confident score (>= 0.92)', () {
      final svc = WakeWordService();
      // Default fastPassThreshold = 0.92.
      expect(svc.testProcessProbability(0.95), isTrue);
      expect(svc.testFireCount, 1);
    });

    test('sub-threshold score returns false and resets streak', () {
      final svc = WakeWordService();
      svc.testProcessProbability(0.85); // 1/2
      expect(svc.testProcessProbability(0.50), isFalse); // reset
      expect(svc.testFireCount, 0);
      // Need fresh 2 consecutive again
      svc.testProcessProbability(0.85);
      expect(svc.testProcessProbability(0.85), isTrue);
      expect(svc.testFireCount, 1);
    });

    test('strict mode raises threshold to 0.88, consecutive stays 2', () {
      final svc = WakeWordService();
      svc.setStrictMode(true);
      // strict: thr=0.88, consec=2
      expect(svc.testProcessProbability(0.90), isFalse); // 1/2
      expect(svc.testProcessProbability(0.90), isTrue);  // 2/2 -> fire
      expect(svc.testFireCount, 1);
    });
  });
}

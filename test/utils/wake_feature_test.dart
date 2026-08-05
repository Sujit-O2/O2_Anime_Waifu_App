import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Savitzky-Golay coefficients', () {
    test('1st-derivative coeffs width=9 match the linear-regression table', () {
      // Linear regression slope over [-4..4] -> coefficients = k / 60.
      final c = WakeWordService.savgolCoeffsForTest(9, 1, 1);
      expect(c.length, 9);
      for (int i = 0; i < 9; i++) {
        expect(c[i], closeTo((i - 4) / 60.0, 1e-12));
      }
      // antisymmetric + zero-sum (derivative of a constant is 0)
      expect(c[4], closeTo(0.0, 1e-12));
      double sum = 0;
      for (final v in c) {
        sum += v;
      }
      expect(sum, closeTo(0.0, 1e-12));
    });

    test('2nd-derivative coeffs width=9 are symmetric + zero-sum', () {
      final c = WakeWordService.savgolCoeffsForTest(9, 2, 2);
      expect(c.length, 9);
      for (int i = 0; i < 9; i++) {
        expect(c[i], closeTo(c[8 - i], 1e-12));
      }
      double sum = 0;
      for (final v in c) {
        sum += v;
      }
      expect(sum, closeTo(0.0, 1e-9));
    });
  });

  group('Savitzky-Golay delta', () {
    test('delta of a constant series is zero', () {
      final series = Float64List(50)..fillRange(0, 50, 5.0);
      final d1 = WakeWordService.savgolDeltaForTest(series, 9, 1);
      final d2 = WakeWordService.savgolDeltaForTest(series, 9, 2);
      for (int i = 0; i < 50; i++) {
        expect(d1[i], closeTo(0.0, 1e-9));
        expect(d2[i], closeTo(0.0, 1e-9));
      }
    });

    test('delta of a linear series is the slope (1.0), everywhere incl. edges', () {
      // y = x  -> 1st derivative = 1 everywhere. SG with mode='interp'
      // (polynomial extrapolation) reproduces this exactly, matching scipy.
      final series = Float64List(50);
      for (int i = 0; i < 50; i++) {
        series[i] = i.toDouble();
      }
      final d1 = WakeWordService.savgolDeltaForTest(series, 9, 1);
      for (int i = 0; i < 50; i++) {
        expect(d1[i], closeTo(1.0, 1e-6));
      }
    });

    test('delta-2 of a parabola is 2a everywhere', () {
      // y = (x - 25)^2  -> 2nd derivative = 2. SG (polyorder 2) reproduces it.
      final series = Float64List(50);
      for (int i = 0; i < 50; i++) {
        final x = (i - 25).toDouble();
        series[i] = x * x;
      }
      final d2 = WakeWordService.savgolDeltaForTest(series, 9, 2);
      for (int i = 0; i < 50; i++) {
        expect(d2[i], closeTo(2.0, 1e-6));
      }
    });
  });

  group('Mel feature tensor', () {
    test('builds a finite, per-channel normalised [1,3,80,100]=24000-float tensor', () {
      // 1.0 s of a 220 Hz sine at 16 kHz.
      final audio = Float32List(16000);
      const sr = 16000;
      for (int i = 0; i < 16000; i++) {
        audio[i] = math.sin(2.0 * math.pi * 220.0 * i / sr);
      }

      final tensor = WakeWordService.buildMelTensorForTest(audio);

      // Shape: 1 * 3 * 80 * 100 = 24000 floats.
      expect(tensor.length, 3 * 80 * 100);
      expect(tensor.length, 24000);

      // Every value finite.
      for (int i = 0; i < tensor.length; i++) {
        expect(tensor[i].isFinite, isTrue, reason: 'non-finite at $i');
      }

      // Signal present (not all zero).
      var anyNonZero = false;
      for (final v in tensor) {
        if (v.abs() > 1e-6) {
          anyNonZero = true;
          break;
        }
      }
      expect(anyNonZero, isTrue);

      // PER-CHANNEL normalisation: computed over ALL 101 raw frames (librosa
      // stats), while only the first 100 are stored — so the stored slice mean
      // may drift slightly from 0 (the excluded 101st frame is all-zero-pad
      // and sits at -80 dB). Assert it stays near 0 and the std is ~1.
      for (int c = 0; c < 3; c++) {
        var sum = 0.0;
        var sumSq = 0.0;
        for (int i = c * 8000; i < (c + 1) * 8000; i++) {
          final v = tensor[i];
          sum += v;
          sumSq += v * v;
        }
        final mean = sum / 8000;
        final std = math.sqrt((sumSq / 8000) - mean * mean);
        expect(mean.abs(), lessThan(0.05), reason: 'channel $c mean');
        expect(std, closeTo(1.0, 0.15), reason: 'channel $c std');
      }
    });

    test('produces stable output for identical inputs (determinism)', () {
      final audio = Float32List(16000);
      for (int i = 0; i < 16000; i++) {
        audio[i] = math.sin(2.0 * math.pi * 440.0 * i / 16000);
      }
      final a = WakeWordService.buildMelTensorForTest(audio);
      final b = WakeWordService.buildMelTensorForTest(audio);
      expect(a.length, b.length);
      for (int i = 0; i < a.length; i++) {
        expect(a[i], closeTo(b[i], 1e-12));
      }
    });
  });
}

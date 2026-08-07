import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// On-device end-to-end verification of the wake-word stack:
/// Dart feature pipeline (`buildMelTensorForTest`) + the real ONNX Runtime +
/// `assets/wakeword/zerotwo_livekit.onnx`.
///
/// Signals are deterministic formulas (reproducible in Python/librosa), and the
/// expected logits below are librosa-0.11 ground truth (power_to_db without
/// squaring, 27/ln(6.4) Slaney scale, scipy savgol mode='interp') run through
/// the SAME model. On-device logits must match within 1e-2.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final ort = OnnxRuntime();
  late OrtSession session;

  setUpAll(() async {
    session = await ort
        .createSessionFromAsset('assets/wakeword/zerotwo_livekit.onnx');
  });

  tearDownAll(() async {
    await session.close();
  });

  Float32List sine(double freq, double amp) {
    const sr = 16000;
    return Float32List(sr)
      ..setAll(0, List.generate(sr, (i) => amp * math.sin(2 * math.pi * freq * i / sr)));
  }

  Float32List chirp() {
    const sr = 16000;
    return Float32List(sr)
      ..setAll(0, List.generate(
          sr,
          (i) => 0.25 *
              math.sin(2 * math.pi *
                  (300 * i + 0.5 * (200.0 / sr) * i * i) / sr)));
  }

  Float32List multiTone() {
    const sr = 16000;
    return Float32List(sr)
      ..setAll(0, List.generate(
          sr,
          (i) => 0.2 * math.sin(2 * math.pi * 880 * i / sr) +
              0.1 * math.sin(2 * math.pi * 1320 * i / sr) +
              0.05 * math.sin(2 * math.pi * 1760 * i / sr)));
  }

  Future<List<double>> runLogits(Float32List audio) async {
    final tensor = WakeWordService.buildMelTensorForTest(audio);
    expect(tensor.length, 3 * 80 * 100);
    final input = await OrtValue.fromList(tensor, [1, 3, 80, 100]);
    final outputs = await session.run({'melspectrogram': input});
    final logitsOut = outputs['logits'] ?? outputs.values.first;
    final raw = await logitsOut.asList();
    final inner = (raw.isNotEmpty && raw[0] is List) ? raw[0] as List : raw;
    final l0 = (inner[0] as num).toDouble();
    final l1 = (inner[1] as num).toDouble();
    for (final v in outputs.values) {
      await v.dispose();
    }
    await input.dispose();
    return [l0, l1];
  }

  test('Dart features + real onnxruntime match librosa ground-truth logits.',
      () async {
    final cases = <String, (Float32List, List<double>)>{
      'silence': (Float32List(16000), [0.6730, -1.5492]),
      'tone440': (sine(440, 0.3), [0.3928, -1.0908]),
      'tones': (multiTone(), [0.3591, -1.0285]),
      'chirp': (chirp(), [0.3751, -1.0507]),
    };

    for (final entry in cases.entries) {
      final (audio, ref) = entry.value;
      final logits = await runLogits(audio);
      expect(logits[0], closeTo(ref[0], 1e-2),
          reason: '${entry.key} logit0 (got ${logits[0]}, want ${ref[0]})');
      expect(logits[1], closeTo(ref[1], 1e-2),
          reason: '${entry.key} logit1 (got ${logits[1]}, want ${ref[1]})');
    }
  });
}
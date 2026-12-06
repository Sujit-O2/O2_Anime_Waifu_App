import 'dart:typed_data';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// On-device end-to-end smoke-test of the 3-stage LiveKit wake-word pipeline:
/// melspectrogram.onnx -> embedding_model.onnx -> all_companions.onnx
///
/// We don't assert exact logit values (the pipeline produces probability
/// scores, not logits) — instead we verify:
///  1. All 3 sessions load from assets without error.
///  2. The mel stage produces output of the correct rank and bin count (32).
///  3. The embed stage produces a 96-dim embedding.
///  4. The classifier produces 4 scores (zero_two, rem, celty, mikasa),
///     each in [0, 1] — the app wakes only on the ACTIVE profile's score.
///  5. Silence scores LOW (< 0.5) on every class — no false wake on empty audio.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final ort = OnnxRuntime();
  late OrtSession melSession;
  late OrtSession embedSession;
  late OrtSession clsSession;

  setUpAll(() async {
    melSession = await ort.createSessionFromAsset(
      'assets/wakeword/melspectrogram.onnx',
    );
    embedSession = await ort.createSessionFromAsset(
      'assets/wakeword/embedding_model.onnx',
    );
    clsSession = await ort.createSessionFromAsset(
      'assets/wakeword/all_companions.onnx',
    );
  });

  tearDownAll(() async {
    await melSession.close();
    await embedSession.close();
    await clsSession.close();
  });

  // ── Helper: flatten nested ONNX list ──────────────────────────────────────
  Float32List flatten(List<dynamic> raw) => WakeWordService.flattenForTest(raw);

  // ── Stage 1: mel ──────────────────────────────────────────────────────────
  Future<Float32List> runMel(Float32List audio) async {
    final input = await OrtValue.fromList(audio, [1, audio.length]);
    final outputs = await melSession.run({'input': input});
    final out = outputs['output'] ?? outputs.values.first;
    final raw = await out.asList();
    final flat = flatten(raw);
    for (final v in outputs.values) {
      try {
        await v.dispose();
      } catch (_) {}
    }
    await input.dispose();
    return flat;
  }

  // ── Stage 2: embed ────────────────────────────────────────────────────────
  Future<Float32List> runEmbed(Float32List melFlat) async {
    const int framesNeeded = 76;
    const int bins = 32;
    final int nFrames = melFlat.length ~/ bins;
    final int frameOffset = nFrames - framesNeeded;
    final embedInput = Float32List(framesNeeded * bins);
    for (int f = 0; f < framesNeeded; f++) {
      for (int b = 0; b < bins; b++) {
        embedInput[f * bins + b] = melFlat[(frameOffset + f) * bins + b];
      }
    }
    final input = await OrtValue.fromList(embedInput, [
      1,
      framesNeeded,
      bins,
      1,
    ]);
    final outputs = await embedSession.run({'input_1': input});
    final out = outputs['conv2d_19'] ?? outputs.values.first;
    final raw = await out.asList();
    final flat = flatten(raw);
    for (final v in outputs.values) {
      try {
        await v.dispose();
      } catch (_) {}
    }
    await input.dispose();
    return flat;
  }

  // ── Stage 3: classifier ───────────────────────────────────────────────────
  Future<Float32List> runClassifier(Float32List window16x96) async {
    final input = await OrtValue.fromList(window16x96, [1, 16, 96]);
    final outputs = await clsSession.run({'embeddings': input});
    final out = outputs['score'] ?? outputs.values.first;
    final raw = await out.asList();
    final flat = flatten(raw);
    for (final v in outputs.values) {
      try {
        await v.dispose();
      } catch (_) {}
    }
    await input.dispose();
    return flat;
  }

  test('Mel stage output has correct shape (rank, bins=32)', () async {
    const sr = 16000;
    final silence = Float32List(sr * 1); // 1 s of silence
    final melFlat = await runMel(silence);
    // melFlat is [1, 1, n_frames, 32] flattened; must be divisible by 32.
    expect(melFlat.length % 32, 0, reason: 'mel bins must be 32');
    final nFrames = melFlat.length ~/ 32;
    expect(
      nFrames,
      greaterThanOrEqualTo(76),
      reason: 'need >= 76 frames for embed stage',
    );
  });

  test('Embed stage produces 96-dim embedding', () async {
    const sr = 16000;
    final silence = Float32List(sr * 1);
    final melFlat = await runMel(silence);
    final embedFlat = await runEmbed(melFlat);
    // output is [1, 1, 1, 96] flattened
    expect(
      embedFlat.length,
      greaterThanOrEqualTo(96),
      reason: 'embedding must have >= 96 values',
    );
  });

  test('Classifier scores silence LOW (no false wake)', () async {
    const sr = 16000;
    final silence = Float32List(sr * 1);

    // Build 16 embeddings from silence.
    final melFlat = await runMel(silence);
    final oneEmbed = await runEmbed(melFlat);
    final embedding = Float32List.sublistView(oneEmbed, oneEmbed.length - 96);

    final window16x96 = Float32List(16 * 96);
    for (int i = 0; i < 16; i++) {
      window16x96.setRange(i * 96, (i + 1) * 96, embedding);
    }

    final scores = await runClassifier(window16x96);
    expect(
      scores.length,
      4,
      reason: 'all_companions outputs [zero_two, rem, celty, mikasa]',
    );
    for (final score in scores) {
      expect(
        score,
        lessThan(0.5),
        reason: 'silence should score below 0.5 on every class (got $scores)',
      );
    }
  });

  test('Classifier outputs are in [0, 1] (one per companion)', () async {
    const sr = 16000;
    final noise = Float32List.fromList(
      List.generate(sr, (i) => (i % 17 - 8) / 8.0),
    );
    final melFlat = await runMel(noise);
    final oneEmbed = await runEmbed(melFlat);
    final embedding = Float32List.sublistView(oneEmbed, oneEmbed.length - 96);
    final window16x96 = Float32List(16 * 96);
    for (int i = 0; i < 16; i++) {
      window16x96.setRange(i * 96, (i + 1) * 96, embedding);
    }
    final scores = await runClassifier(window16x96);
    expect(
      scores.length,
      4,
      reason: 'all_companions outputs [zero_two, rem, celty, mikasa]',
    );
    for (final score in scores) {
      expect(
        score,
        inInclusiveRange(0.0, 1.0),
        reason: 'every class score must be in [0,1] (got $scores)',
      );
    }
  });
}

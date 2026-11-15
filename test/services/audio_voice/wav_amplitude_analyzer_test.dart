import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/services/audio_voice/wav_amplitude_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pcm16Wave(List<int> samples, {int sampleRate = 1000}) {
  final bytes = ByteData(44 + samples.length * 2);
  void writeTag(int offset, String tag) {
    for (var index = 0; index < tag.length; index++) {
      bytes.setUint8(offset + index, tag.codeUnitAt(index));
    }
  }

  writeTag(0, 'RIFF');
  bytes.setUint32(4, 36 + samples.length * 2, Endian.little);
  writeTag(8, 'WAVE');
  writeTag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  writeTag(36, 'data');
  bytes.setUint32(40, samples.length * 2, Endian.little);
  for (var index = 0; index < samples.length; index++) {
    bytes.setInt16(44 + index * 2, samples[index], Endian.little);
  }
  return bytes.buffer.asUint8List();
}

void main() {
  test('measures voiced and silent PCM windows', () {
    final samples = <int>[
      ...List<int>.filled(100, 16000),
      ...List<int>.filled(100, 0),
    ];
    final envelope = WavAmplitudeAnalyzer.analyze(
      _pcm16Wave(samples),
      framesPerSecond: 10,
    );

    expect(envelope, hasLength(2));
    expect(envelope[0], closeTo(16000 / 32768, 0.001));
    expect(envelope[1], 0);
  });

  test('rejects malformed and unsupported audio safely', () {
    expect(WavAmplitudeAnalyzer.analyze(Uint8List(8)), isEmpty);
    expect(WavAmplitudeAnalyzer.analyze(Uint8List.fromList([1, 2, 3])), isEmpty);
  });

  test('synthesizes natural speech amplitude envelope for offline TTS text', () {
    expect(WavAmplitudeAnalyzer.synthesizeSpeechEnvelope(''), isEmpty);
    expect(WavAmplitudeAnalyzer.synthesizeSpeechEnvelope('   '), isEmpty);

    final envelope = WavAmplitudeAnalyzer.synthesizeSpeechEnvelope('Hello darling, let us go!');
    expect(envelope, isNotEmpty);
    expect(envelope.every((v) => v >= 0.0 && v <= 1.0), isTrue);
    // Pauses and vowels create distinct peak and trough amplitudes
    final maxAmp = envelope.reduce(math.max);
    final minAmp = envelope.reduce(math.min);
    expect(maxAmp, greaterThan(0.4));
    expect(minAmp, lessThan(0.3));
  });
}

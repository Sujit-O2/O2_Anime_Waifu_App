// FEAT-AI-004: unit tests for the voice-emotion -> comfort-response mapping.
// Covers the pure helpers on VoiceEmotionService (no audio hardware, no
// network) plus WAV-byte handling used by the Gladia/SpeechService paths.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a synthetic WAV: 44-byte RIFF header + 16-bit LE mono PCM sine.
Uint8List _syntheticWav({
  required double freqHz,
  required double amplitude,
  double seconds = 1.0,
  int sampleRate = 16000,
}) {
  final frames = (sampleRate * seconds).round();
  final pcm = Uint8List(frames * 2);
  final bd = ByteData.view(pcm.buffer);
  for (int i = 0; i < frames; i++) {
    final s = amplitude * math.sin(2 * math.pi * freqHz * i / sampleRate);
    bd.setInt16(i * 2, (s * 32767).round(), Endian.little);
  }
  final header = Uint8List(44);
  final hd = ByteData.view(header.buffer);
  header[0] = 0x52; // R
  header[1] = 0x49; // I
  header[2] = 0x46; // F
  header[3] = 0x46; // F
  hd.setUint32(4, 36 + pcm.length, Endian.little);
  header[8] = 0x57; // WAVE
  hd.setUint32(24, sampleRate, Endian.little);
  hd.setUint16(28, (sampleRate * 2), Endian.little);
  hd.setUint16(32, 2, Endian.little);
  hd.setUint16(34, 16, Endian.little);
  hd.setUint32(40, pcm.length, Endian.little);
  final out = Uint8List(44 + pcm.length)
    ..setRange(0, 44, header)
    ..setRange(44, 44 + pcm.length, pcm);
  return out;
}

void main() {
  group('FEAT-AI-004 emotion mapping', () {
    test('sad/stressed/angry speech is comforting', () {
      expect(VoiceEmotionService.isComforting(EmotionType.sad), isTrue);
      expect(VoiceEmotionService.isComforting(EmotionType.stressed), isTrue);
      expect(VoiceEmotionService.isComforting(EmotionType.angry), isTrue);
    });

    test('happy/excited/calm/neutral speech is not comforting', () {
      expect(VoiceEmotionService.isComforting(EmotionType.happy), isFalse);
      expect(VoiceEmotionService.isComforting(EmotionType.excited), isFalse);
      expect(VoiceEmotionService.isComforting(EmotionType.calm), isFalse);
      expect(VoiceEmotionService.isComforting(EmotionType.neutral), isFalse);
    });

    test('sad prefix asks for a comforting response', () {
      final prefix = VoiceEmotionService.promptPrefixFor(EmotionType.sad);
      expect(prefix, contains('comforting'));
      expect(prefix, contains('sad'));
    });

    test('stressed prefix asks for a comforting response', () {
      final prefix = VoiceEmotionService.promptPrefixFor(EmotionType.stressed);
      expect(prefix, contains('comforting'));
    });

    test('excited prefix asks for enthusiasm', () {
      final prefix = VoiceEmotionService.promptPrefixFor(EmotionType.excited);
      expect(prefix, contains('enthusiasm'));
    });

    test('neutral adds no prefix', () {
      expect(
        VoiceEmotionService.promptPrefixFor(EmotionType.neutral),
        isEmpty,
      );
    });

    test('applyToMessage prefixes sad speech, leaves neutral untouched', () {
      final sad = VoiceEmotionService.applyToMessage(
        'I had a bad day',
        EmotionType.sad,
      );
      expect(sad, startsWith('[Voice emotion:'));
      expect(sad, endsWith('I had a bad day'));

      expect(
        VoiceEmotionService.applyToMessage(
          'I had a bad day',
          EmotionType.neutral,
        ),
        'I had a bad day',
      );
      expect(
        VoiceEmotionService.applyToMessage('', EmotionType.sad),
        isEmpty,
      );
    });

    test('chip label shows emoji, label and confidence', () {
      final emotion = VoiceEmotion(
        emotion: EmotionType.sad,
        confidence: 0.85,
        pitch: 120,
        tempo: 80,
        volume: 0.1,
        features: EmotionFeatures.neutral(),
      );
      expect(
        VoiceEmotionService.chipLabelFor(emotion),
        '${EmotionType.sad.emoji} Sad · 85%',
      );
    });
  });

  group('FEAT-AI-004 analyzeWavBytes', () {
    test('returns null for too-short input', () {
      expect(VoiceEmotionService.analyzeWavBytes(Uint8List(10)), isNull);
      expect(VoiceEmotionService.analyzeWavBytes(Uint8List(0)), isNull);
    });

    test('classifies a synthetic low quiet tone without throwing', () {
      final result = VoiceEmotionService.analyzeWavBytes(
        _syntheticWav(freqHz: 120, amplitude: 0.05),
      );
      expect(result, isNotNull);
      expect(result!.confidence, inInclusiveRange(0.0, 1.0));
    });

    test('classifies raw PCM (no header) too', () {
      final wav = _syntheticWav(freqHz: 200, amplitude: 0.5);
      final pcmOnly = wav.sublist(44);
      expect(VoiceEmotionService.analyzeWavBytes(pcmOnly), isNotNull);
    });

    test('analyzeEmotion falls back to neutral on silence/empty input', () {
      final result = VoiceEmotionService.instance.analyzeEmotion(
        Uint8List(0),
      );
      expect(result.emotion, EmotionType.neutral);
    });

    test('getResponseModifier stays in sync with the comfort mapping', () {
      for (final e in EmotionType.values) {
        final modifier = VoiceEmotionService.instance.getResponseModifier(e);
        expect(modifier, isNotEmpty);
        if (VoiceEmotionService.isComforting(e)) {
          expect(
            modifier.toLowerCase(),
            anyOf(contains('comfort'), contains('calm'), contains('sooth')),
            reason: 'comforting emotion $e should soothe, got: $modifier',
          );
        }
      }
    });
  });
}

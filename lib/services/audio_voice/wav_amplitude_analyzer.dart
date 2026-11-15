import 'dart:math' as math;
import 'dart:typed_data';

class WavAmplitudeAnalyzer {
  const WavAmplitudeAnalyzer._();

  static List<double> analyze(
    Uint8List wav, {
    int framesPerSecond = 30,
  }) {
    if (wav.length < 44 || framesPerSecond < 1) return const [];

    final data = ByteData.sublistView(wav);
    if (!_matches(wav, 0, 'RIFF') || !_matches(wav, 8, 'WAVE')) {
      return const [];
    }

    var format = 0;
    var channels = 0;
    var sampleRate = 0;
    var bitsPerSample = 0;
    var blockAlign = 0;
    var sampleOffset = -1;
    var sampleLength = 0;

    try {
      var offset = 12;
      while (offset + 8 <= wav.length) {
        final chunkLength = data.getUint32(offset + 4, Endian.little);
        final contentOffset = offset + 8;
        final chunkEnd = contentOffset + chunkLength;
        if (chunkEnd > wav.length) return const [];

        if (_matches(wav, offset, 'fmt ') && chunkLength >= 16) {
          format = data.getUint16(contentOffset, Endian.little);
          channels = data.getUint16(contentOffset + 2, Endian.little);
          sampleRate = data.getUint32(contentOffset + 4, Endian.little);
          blockAlign = data.getUint16(contentOffset + 12, Endian.little);
          bitsPerSample = data.getUint16(contentOffset + 14, Endian.little);
          if (format == 0xfffe && chunkLength >= 40) {
            format = data.getUint16(contentOffset + 24, Endian.little);
          }
        } else if (_matches(wav, offset, 'data')) {
          sampleOffset = contentOffset;
          sampleLength = chunkLength;
        }

        offset = chunkEnd + (chunkLength & 1);
      }

      if (sampleOffset < 0 ||
          sampleLength <= 0 ||
          sampleRate <= 0 ||
          channels <= 0 ||
          blockAlign <= 0 ||
          (format != 1 && format != 3)) {
        return const [];
      }

      final bytesPerSample = (bitsPerSample + 7) ~/ 8;
      if (bytesPerSample <= 0 ||
          channels * bytesPerSample > blockAlign ||
          (format == 3 && bitsPerSample != 32 && bitsPerSample != 64) ||
          (format == 1 &&
              bitsPerSample != 8 &&
              bitsPerSample != 16 &&
              bitsPerSample != 24 &&
              bitsPerSample != 32)) {
        return const [];
      }

      final frameCount = sampleLength ~/ blockAlign;
      if (frameCount <= 0) return const [];
      final windowFrames = math.max(1, sampleRate ~/ framesPerSecond);
      final envelope = <double>[];

      for (var firstFrame = 0;
          firstFrame < frameCount;
          firstFrame += windowFrames) {
        final endFrame = math.min(firstFrame + windowFrames, frameCount);
        var sumSquares = 0.0;
        var sampleCount = 0;
        for (var frame = firstFrame; frame < endFrame; frame++) {
          final frameOffset = sampleOffset + frame * blockAlign;
          for (var channel = 0; channel < channels; channel++) {
            final sampleOffsetInFrame =
                frameOffset + channel * bytesPerSample;
            final sample = _readSample(
              data,
              sampleOffsetInFrame,
              format,
              bitsPerSample,
            );
            sumSquares += sample * sample;
            sampleCount++;
          }
        }
        if (sampleCount > 0) {
          envelope.add(
            math.sqrt(sumSquares / sampleCount).clamp(0.0, 1.0).toDouble(),
          );
        }
      }
      return List<double>.unmodifiable(envelope);
    } on RangeError {
      return const [];
    }
  }

  /// Synthesizes an organic speech amplitude envelope for text when real WAV audio
  /// bytes are unavailable (e.g. FlutterTts offline fallback).
  ///
  /// Maps phonetic syllabic rhythm and punctuation pauses into a normalized 0..1
  /// envelope sampled at [framesPerSecond].
  static List<double> synthesizeSpeechEnvelope(
    String text, {
    int framesPerSecond = 30,
  }) {
    final clean = text.trim();
    if (clean.isEmpty || framesPerSecond < 1) return const [];

    final runes = clean.runes.toList(growable: false);
    // Typical speech pacing is ~14 characters per second (~71ms/char).
    final totalFrames = math.max(
      15,
      ((runes.length / 14.0) * framesPerSecond).round(),
    );
    final raw = List<double>.filled(totalFrames, 0.0);

    for (var i = 0; i < totalFrames; i++) {
      final progress = totalFrames == 1 ? 0.0 : i / (totalFrames - 1);
      final charIndex = (progress * (runes.length - 1)).round().clamp(0, runes.length - 1);
      final char = String.fromCharCode(runes[charIndex]).toLowerCase();

      if (' \t\n\r'.contains(char)) {
        raw[i] = 0.05;
      } else if (',;:'.contains(char)) {
        raw[i] = 0.08;
      } else if ('.!?'.contains(char)) {
        raw[i] = 0.02;
      } else if ('aeiouyáàâäãåāéèêëēíìîïīóòôöõøōúùûüūаеёиоуыэюя'.contains(char)) {
        final syllabic = math.sin(i * 0.45).abs();
        raw[i] = (0.55 + 0.45 * syllabic).clamp(0.0, 1.0);
      } else if ('bpmptk'.contains(char)) {
        raw[i] = 0.12;
      } else {
        final syllabic = math.sin(i * 0.35).abs();
        raw[i] = (0.35 + 0.45 * syllabic).clamp(0.0, 1.0);
      }
    }

    // Apply a 3-tap moving average filter for natural fluid envelope transitions.
    final smoothed = List<double>.filled(totalFrames, 0.0);
    for (var i = 0; i < totalFrames; i++) {
      final prev = i > 0 ? raw[i - 1] : raw[i];
      final curr = raw[i];
      final next = i < totalFrames - 1 ? raw[i + 1] : raw[i];
      smoothed[i] = ((prev + curr * 2 + next) / 4.0).clamp(0.0, 1.0);
    }

    return List<double>.unmodifiable(smoothed);
  }

  static bool _matches(Uint8List bytes, int offset, String tag) {
    if (offset < 0 || offset + 4 > bytes.length) return false;
    for (var index = 0; index < 4; index++) {
      if (bytes[offset + index] != tag.codeUnitAt(index)) return false;
    }
    return true;
  }

  static double _readSample(
    ByteData data,
    int offset,
    int format,
    int bitsPerSample,
  ) {
    if (format == 3) {
      return bitsPerSample == 32
          ? data.getFloat32(offset, Endian.little).clamp(-1.0, 1.0).toDouble()
          : data.getFloat64(offset, Endian.little).clamp(-1.0, 1.0).toDouble();
    }

    return switch (bitsPerSample) {
      8 => (data.getUint8(offset) - 128) / 128,
      16 => data.getInt16(offset, Endian.little) / 32768,
      24 => _read24(data, offset) / 8388608,
      32 => data.getInt32(offset, Endian.little) / 2147483648,
      _ => 0,
    };
  }

  static int _read24(ByteData data, int offset) {
    var value = data.getUint8(offset) |
        (data.getUint8(offset + 1) << 8) |
        (data.getUint8(offset + 2) << 16);
    if ((value & 0x800000) != 0) value -= 0x1000000;
    return value;
  }
}

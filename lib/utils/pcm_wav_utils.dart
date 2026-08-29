import 'dart:convert';
import 'dart:typed_data';

/// #51 Extracted from `lib/main.dart` `_pcmToWav` (60 lines manual byte manipulation).
/// Converts Float32 PCM data to WAV bytes. Prefer an audio conversion package
/// (e.g. `flutter_sound` or `audio_waveforms`) for production, but this
/// standalone util keeps the logic testable and out of the God Object.
///
/// Usage: `final wav = pcmToWav(pcmData, 16000);`
Uint8List pcmToWav(Float32List pcmData, int sampleRate) {
  var maxVal = 0.0;
  for (var s in pcmData) {
    if (s.abs() > maxVal) maxVal = s.abs();
  }
  var multiplier = 1.0;
  if (maxVal > 0 && maxVal < 0.5) multiplier = 0.8 / maxVal;

  const channels = 1;
  final byteRate = sampleRate * channels * 2;
  final dataSize = pcmData.length * 2;
  final fileSize = 36 + dataSize;

  final builder = BytesBuilder();
  builder.add(ascii.encode('RIFF'));

  final Uint8List b4 = Uint8List(4);
  b4.buffer.asByteData().setInt32(0, fileSize, Endian.little);
  builder.add(b4);

  builder.add(ascii.encode('WAVE'));
  builder.add(ascii.encode('fmt '));

  b4.buffer.asByteData().setInt32(0, 16, Endian.little);
  builder.add(b4);

  final Uint8List b2 = Uint8List(2);
  b2.buffer.asByteData().setInt16(0, 1, Endian.little);
  builder.add(b2);

  b2.buffer.asByteData().setInt16(0, channels, Endian.little);
  builder.add(b2);

  b4.buffer.asByteData().setInt32(0, sampleRate, Endian.little);
  builder.add(b4);

  b4.buffer.asByteData().setInt32(0, byteRate, Endian.little);
  builder.add(b4);

  b2.buffer.asByteData().setInt16(0, channels * 2, Endian.little);
  builder.add(b2);

  b2.buffer.asByteData().setInt16(0, 16, Endian.little);
  builder.add(b2);

  builder.add(ascii.encode('data'));

  b4.buffer.asByteData().setInt32(0, dataSize, Endian.little);
  builder.add(b4);

  for (final sample in pcmData) {
    var s = ((sample * multiplier) * 32767).round();
    if (s > 32767) s = 32767;
    if (s < -32768) s = -32768;
    b2.buffer.asByteData().setInt16(0, s, Endian.little);
    builder.add(b2);
  }
  return builder.toBytes();
}

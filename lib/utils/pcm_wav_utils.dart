import 'dart:convert';
import 'dart:typed_data';

/// AC3 — Optimized Float32 PCM → WAV encoder using a single [ByteData]
/// allocation and in-place [setInt16] / [setInt32] / [setUint32] writes.
///
/// The previous implementation re-used two small [Uint8List] buffers (`b4`,
/// `b2`) and issued one `BytesBuilder.add` per field *and* per PCM sample.
/// On a 20-second clip at 16 kHz that is ~320 000 add-calls just for samples.
///
/// This version:
///   • Allocates **one** [ByteData] of exactly the right size.
///   • Writes the 44-byte WAV header with typed setters (no intermediaries).
///   • Writes all PCM samples with a single loop of [ByteData.setInt16].
///   • Returns a zero-copy [Uint8List.view] over that buffer.
///
/// Usage: `final wav = pcmToWav(pcmData, 16000);`
Uint8List pcmToWav(Float32List pcmData, int sampleRate) {
  // ── Normalisation ──────────────────────────────────────────────────────────
  var maxVal = 0.0;
  for (final s in pcmData) {
    final abs = s < 0 ? -s : s;
    if (abs > maxVal) maxVal = abs;
  }
  final double multiplier = (maxVal > 0 && maxVal < 0.5) ? (0.8 / maxVal) : 1.0;

  // ── Layout constants ───────────────────────────────────────────────────────
  const int channels    = 1;
  const int bitsPerSample = 16;
  const int bytesPerSample = bitsPerSample ~/ 8; // 2
  final int byteRate    = sampleRate * channels * bytesPerSample;
  final int blockAlign  = channels * bytesPerSample;
  final int dataSize    = pcmData.length * bytesPerSample;

  // "RIFF" chunk size = 4 (WAVE) + 24 (fmt  chunk) + 8 (data header) + dataSize
  final int riffChunkSize = 36 + dataSize;

  // Total buffer = 12 (RIFF header) + 24 (fmt) + 8 (data header) + pcm bytes
  final int totalBytes = 44 + dataSize;

  // ── Single allocation ──────────────────────────────────────────────────────
  final ByteData bd = ByteData(totalBytes);
  int offset = 0;

  // RIFF header (12 bytes)
  // "RIFF"
  bd.setUint8(offset++, 0x52); // R
  bd.setUint8(offset++, 0x49); // I
  bd.setUint8(offset++, 0x46); // F
  bd.setUint8(offset++, 0x46); // F
  bd.setInt32(offset, riffChunkSize, Endian.little);
  offset += 4;
  // "WAVE"
  bd.setUint8(offset++, 0x57); // W
  bd.setUint8(offset++, 0x41); // A
  bd.setUint8(offset++, 0x56); // V
  bd.setUint8(offset++, 0x45); // E

  // fmt  sub-chunk (24 bytes)
  // "fmt "
  bd.setUint8(offset++, 0x66); // f
  bd.setUint8(offset++, 0x6D); // m
  bd.setUint8(offset++, 0x74); // t
  bd.setUint8(offset++, 0x20); // (space)
  bd.setInt32(offset, 16, Endian.little);         // sub-chunk size
  offset += 4;
  bd.setInt16(offset, 1, Endian.little);           // PCM = 1
  offset += 2;
  bd.setInt16(offset, channels, Endian.little);
  offset += 2;
  bd.setInt32(offset, sampleRate, Endian.little);
  offset += 4;
  bd.setInt32(offset, byteRate, Endian.little);
  offset += 4;
  bd.setInt16(offset, blockAlign, Endian.little);
  offset += 2;
  bd.setInt16(offset, bitsPerSample, Endian.little);
  offset += 2;

  // data sub-chunk header (8 bytes)
  // "data"
  bd.setUint8(offset++, 0x64); // d
  bd.setUint8(offset++, 0x61); // a
  bd.setUint8(offset++, 0x74); // t
  bd.setUint8(offset++, 0x61); // a
  bd.setInt32(offset, dataSize, Endian.little);
  offset += 4;

  // PCM samples — single tight loop, no intermediary allocations
  for (int i = 0; i < pcmData.length; i++) {
    var s = ((pcmData[i] * multiplier) * 32767.0).round();
    if (s >  32767) s =  32767;
    if (s < -32768) s = -32768;
    bd.setInt16(offset, s, Endian.little);
    offset += 2;
  }

  // Return a zero-copy view over the backing buffer.
  return bd.buffer.asUint8List();
}

/// Convenience overload: accepts raw interleaved [Int16List] (e.g. from
/// Android AudioRecord in PCM_16BIT mode) and writes it directly without
/// float conversion.
Uint8List int16ToWav(Int16List pcmData, int sampleRate) {
  const int channels      = 1;
  const int bitsPerSample = 16;
  const int bytesPerSample = 2;
  final int byteRate       = sampleRate * channels * bytesPerSample;
  final int blockAlign     = channels * bytesPerSample;
  final int dataSize       = pcmData.length * bytesPerSample;
  final int riffChunkSize  = 36 + dataSize;
  final int totalBytes     = 44 + dataSize;

  final ByteData bd = ByteData(totalBytes);
  int offset = 0;

  // RIFF header
  bd.setUint8(offset++, 0x52);
  bd.setUint8(offset++, 0x49);
  bd.setUint8(offset++, 0x46);
  bd.setUint8(offset++, 0x46);
  bd.setInt32(offset, riffChunkSize, Endian.little); offset += 4;
  bd.setUint8(offset++, 0x57);
  bd.setUint8(offset++, 0x41);
  bd.setUint8(offset++, 0x56);
  bd.setUint8(offset++, 0x45);

  // fmt  chunk
  bd.setUint8(offset++, 0x66);
  bd.setUint8(offset++, 0x6D);
  bd.setUint8(offset++, 0x74);
  bd.setUint8(offset++, 0x20);
  bd.setInt32(offset, 16, Endian.little);           offset += 4;
  bd.setInt16(offset, 1,  Endian.little);           offset += 2;
  bd.setInt16(offset, channels, Endian.little);     offset += 2;
  bd.setInt32(offset, sampleRate, Endian.little);   offset += 4;
  bd.setInt32(offset, byteRate, Endian.little);     offset += 4;
  bd.setInt16(offset, blockAlign, Endian.little);   offset += 2;
  bd.setInt16(offset, bitsPerSample, Endian.little);offset += 2;

  // data chunk header
  bd.setUint8(offset++, 0x64);
  bd.setUint8(offset++, 0x61);
  bd.setUint8(offset++, 0x74);
  bd.setUint8(offset++, 0x61);
  bd.setInt32(offset, dataSize, Endian.little); offset += 4;

  // Samples — bulk copy as bytes via TypedData view
  final Uint8List srcBytes = pcmData.buffer.asUint8List(
    pcmData.offsetInBytes,
    pcmData.lengthInBytes,
  );
  for (int i = 0; i < srcBytes.length; i++) {
    bd.setUint8(offset + i, srcBytes[i]);
  }

  return bd.buffer.asUint8List();
}

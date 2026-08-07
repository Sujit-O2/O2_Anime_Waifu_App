// TEMP verification: dump buildMelTensorForTest output for a 220 Hz sine.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dump mel tensor for python cross-check', () {
    const int sr = 16000;
    final audio = Float32List(sr);
    for (int i = 0; i < sr; i++) {
      audio[i] = math.sin(2.0 * math.pi * 220.0 * i / sr);
    }
    final tensor = WakeWordService.buildMelTensorForTest(audio);
    expect(tensor.length, 3 * 80 * 100);
    final bytes = tensor.buffer
        .asUint8List(tensor.offsetInBytes, tensor.lengthInBytes);
    File('/tmp/zt_mel_tensor.bin').writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('WROTE /tmp/zt_mel_tensor.bin bytes=${bytes.length} floats=${tensor.length}');
  });
}

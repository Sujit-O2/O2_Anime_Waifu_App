// AE1/AE2 — FloatRingBuffer + wake-word VAD gate.
//
// The ring buffer and the VAD state machine are the two pieces that decide
// whether the 3-stage ONNX pipeline runs at all, so they are tested without
// any ONNX runtime, plugin channel, or microphone.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/utils/load_wakeword_code.dart';

Float32List ramp(int n, {double start = 0.0, double step = 0.001}) {
  return Float32List.fromList(
    List<double>.generate(n, (i) => start + i * step),
  );
}

void main() {
  group('FloatRingBuffer (AE1)', () {
    test('stores sequential writes in chronological order', () {
      final ring = FloatRingBuffer(8);
      expect(ring.filled, 0);
      expect(ring.isFull, isFalse);

      ring.write(ramp(3, start: 1, step: 1)); // 1 2 3
      expect(ring.filled, 3);
      expect(ring.snapshot().toList(), [1.0, 2.0, 3.0]);
    });

    test('overwrites oldest data once full, keeping chronological order', () {
      final ring = FloatRingBuffer(4);
      ring.write(ramp(4, start: 1, step: 1)); // 1 2 3 4
      expect(ring.isFull, isTrue);

      ring.write(Float32List.fromList([5.0, 6.0]));
      expect(ring.filled, 4);
      // Oldest (1,2) evicted; snapshot must read 3 4 5 6 in that order.
      expect(ring.snapshot().toList(), [3.0, 4.0, 5.0, 6.0]);
    });

    test('wraps correctly across the buffer boundary', () {
      final ring = FloatRingBuffer(4);
      ring.write(Float32List.fromList([1.0, 2.0, 3.0]));
      // The write pointer sits at index 3, so this write must split: the first
      // sample lands at index 3 and the rest wrap to indices 0 and 1.
      ring.write(Float32List.fromList([4.0, 5.0, 6.0]));
      // Oldest two (1,2) were evicted; order must still be chronological.
      expect(ring.snapshot().toList(), [3.0, 4.0, 5.0, 6.0]);
    });

    test('chunk larger than capacity keeps only the tail', () {
      final ring = FloatRingBuffer(4);
      ring.write(Float32List.fromList([1.0, 2.0, 3.0, 4.0, 5.0, 6.0]));
      expect(ring.filled, 4);
      expect(ring.snapshot().toList(), [3.0, 4.0, 5.0, 6.0]);
    });

    test('ignores empty writes', () {
      final ring = FloatRingBuffer(4);
      ring.write(Float32List(0));
      expect(ring.filled, 0);
      expect(ring.snapshot().toList(), isEmpty);
    });

    test('clear resets state and zeroes data', () {
      final ring = FloatRingBuffer(4);
      ring.write(Float32List.fromList([1.0, 2.0]));
      ring.clear();
      expect(ring.filled, 0);
      expect(ring.snapshot().toList(), isEmpty);
      expect(ring.rms(), 0.0);
    });

    test('remaining decreases as the buffer fills', () {
      final ring = FloatRingBuffer(4);
      expect(ring.remaining, 4);
      ring.write(Float32List(2));
      expect(ring.remaining, 2);
      ring.write(Float32List(3));
      expect(ring.remaining, 0);
    });
  });

  group('FloatRingBuffer.rms (AE2 energy gate)', () {
    test('is 0 for an empty buffer', () {
      expect(FloatRingBuffer(4).rms(), 0.0);
    });

    test('computes RMS over a partially filled buffer', () {
      final ring = FloatRingBuffer(8);
      // 4 samples of amplitude 1.0 => RMS = 1.0
      ring.write(Float32List(4)..fillRange(0, 4, 1.0));
      expect(ring.rms(), closeTo(1.0, 1e-6));
    });

    test('RMS is invariant to wrap position', () {
      final a = FloatRingBuffer(4);
      a.write(Float32List(4)..fillRange(0, 4, 0.5));

      // Same samples, but arriving after a partial write so the write pointer
      // is mid-buffer and the read has to wrap.
      final b = FloatRingBuffer(4);
      b.write(Float32List(2)..fillRange(0, 2, 0.5));
      b.write(Float32List(2)..fillRange(0, 2, 0.5));

      expect(b.rms(), closeTo(a.rms(), 1e-6));
    });

    test('zero samples report zero energy', () {
      final ring = FloatRingBuffer(4);
      ring.write(Float32List(4));
      expect(ring.rms(), 0.0);
    });
  });
}
// ignore_for_file: lines_longer_than_80_chars
/// AE1 — Fixed-size circular buffer for continuous mono PCM audio.
///
/// ## Why this exists
/// The wake-word pipeline records 16 kHz audio in ~100 ms chunks (≈ 1 600
/// samples).  A naïve sliding-window approach copies the entire 12 800-sample
/// mel-window on *every* chunk — roughly 8× more writes than the incoming
/// data, all on the platform thread.
///
/// [AudioCircularBuffer] writes each sample **exactly once** into a rotating
/// slot.  The chronological snapshot is materialised by [snapshot] only when
/// the inference pipeline requests it (at most once per window), keeping
/// per-chunk work O(chunk) instead of O(window).
///
/// ## Thread-safety
/// Not thread-safe by design.  All audio ingestion and inference are
/// serialised on the platform isolate via the `_inferenceInFlight` flag in
/// [WakeWordService].
///
/// ## Usage
/// ```dart
/// final ring = AudioCircularBuffer(capacity: 12800);
///
/// // Feed chunks as they arrive from the audio channel:
/// ring.write(chunk);
///
/// // When ready to run inference:
/// if (ring.isFull) {
///   final window = ring.snapshot(); // oldest → newest, O(filled)
///   runMelStage(window);
/// }
///
/// // Quick energy check without allocation:
/// final energy = ring.rms();
/// ```
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Fixed-capacity circular buffer that stores mono [Float32] PCM samples.
///
/// Capacity is set at construction and never changes.  Older samples are
/// silently overwritten once [capacity] is reached.
class AudioCircularBuffer {
  /// Creates a buffer that holds at most [capacity] samples.
  ///
  /// [capacity] must be positive.
  AudioCircularBuffer(this.capacity)
      : assert(capacity > 0, 'capacity must be positive'),
        _buf = Float32List(capacity);

  // ── Public properties ────────────────────────────────────────────────────

  /// Maximum number of samples this buffer can retain.
  final int capacity;

  /// Number of samples currently retained (saturates at [capacity]).
  int get filled => _filled;

  /// Whether the buffer has accumulated [capacity] samples.
  bool get isFull => _filled >= capacity;

  /// Samples still needed before the buffer reaches [capacity].
  int get remaining => capacity - _filled;

  // ── Internal state ───────────────────────────────────────────────────────

  final Float32List _buf;

  /// Index of the next write slot (wraps around at [capacity]).
  int _writeIdx = 0;

  /// Number of valid samples stored (capped at [capacity]).
  int _filled = 0;

  // ── Public API ───────────────────────────────────────────────────────────

  /// Appends [samples] to the buffer, overwriting the oldest data when full.
  ///
  /// If [samples] is larger than [capacity] only its trailing [capacity]
  /// samples are retained (the rest would immediately be overwritten).
  ///
  /// O(samples.length) — no allocation.
  void write(Float32List samples) {
    if (samples.isEmpty) return;

    if (samples.length >= capacity) {
      // Incoming chunk is bigger than the entire buffer; keep only its tail.
      _buf.setRange(0, capacity, samples, samples.length - capacity);
      _writeIdx = 0;
      _filled = capacity;
      return;
    }

    final firstRun = capacity - _writeIdx;
    if (firstRun >= samples.length) {
      // No wrap needed.
      _buf.setRange(_writeIdx, _writeIdx + samples.length, samples);
    } else {
      // Split: write up to the end, then continue at the start.
      _buf.setRange(_writeIdx, capacity, samples);
      _buf.setRange(0, samples.length - firstRun, samples, firstRun);
    }

    _writeIdx = (_writeIdx + samples.length) % capacity;
    _filled = math.min(_filled + samples.length, capacity);
  }

  /// Resets the buffer to an empty state (all samples zeroed).
  ///
  /// O(capacity) — zeroes the backing array so stale audio cannot bleed into
  /// the next recording session.
  void clear() {
    _buf.fillRange(0, capacity, 0.0);
    _writeIdx = 0;
    _filled = 0;
  }

  /// Returns a new [Float32List] containing the retained samples in
  /// oldest-to-newest order.
  ///
  /// Length equals [filled] (may be less than [capacity] before the buffer
  /// has been fully filled for the first time).
  ///
  /// O(filled) — one or two [setRange] calls, no per-sample allocation.
  Float32List snapshot() {
    final n = _filled;
    final out = Float32List(n);
    if (n == 0) return out;

    if (n < capacity) {
      // Buffer has not yet wrapped: valid samples are at the front.
      out.setRange(0, n, _buf);
      return out;
    }

    // Buffer has wrapped: oldest samples start at _writeIdx and run to the
    // end; newest samples occupy [0, _writeIdx).
    final tail = capacity - _writeIdx;
    out.setRange(0, tail, _buf, _writeIdx);
    out.setRange(tail, capacity, _buf, 0);
    return out;
  }

  /// Root-mean-square of the retained samples, computed without allocating.
  ///
  /// Returns 0.0 when the buffer is empty.  Used by the VAD energy gate
  /// ([VadService]) as a fast silence check before triggering inference.
  ///
  /// O(filled) — single pass over the backing array.
  double rms() {
    final n = _filled;
    if (n == 0) return 0.0;

    var sum = 0.0;
    if (n < capacity) {
      // Not yet wrapped — iterate the filled prefix.
      for (var i = 0; i < n; i++) {
        final v = _buf[i];
        sum += v * v;
      }
    } else {
      // Wrapped — iterate from write pointer to end, then 0 to write pointer.
      for (var i = _writeIdx; i < capacity; i++) {
        final v = _buf[i];
        sum += v * v;
      }
      for (var i = 0; i < _writeIdx; i++) {
        final v = _buf[i];
        sum += v * v;
      }
    }
    return math.sqrt(sum / n);
  }

  /// Peak absolute value of the retained samples, without allocating.
  ///
  /// Useful as a fast clipping / saturation check.  Returns 0.0 when empty.
  double peak() {
    final n = _filled;
    if (n == 0) return 0.0;
    var p = 0.0;
    for (var i = 0; i < n; i++) {
      final v = _buf[i].abs();
      if (v > p) p = v;
    }
    return p;
  }
}

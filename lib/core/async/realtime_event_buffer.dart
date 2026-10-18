import 'dart:async';

/// A bounded, throttled buffer for high-frequency real-time events (PERF-017).
///
/// Prevents memory churn and UI jank by coalescing rapid events (e.g. STT tokens,
/// incoming notifications, streaming response deltas, sensor updates) into
/// batched flushes with a strict capacity ceiling.
class RealtimeEventBuffer<T> {
  final Duration throttleDuration;
  final int maxCapacity;
  final void Function(List<T> batch) onFlush;

  final List<T> _buffer = <T>[];
  Timer? _flushTimer;
  bool _isDisposed = false;

  RealtimeEventBuffer({
    this.throttleDuration = const Duration(milliseconds: 50),
    this.maxCapacity = 100,
    required this.onFlush,
  });

  /// Current number of buffered items waiting for the next flush.
  int get currentSize => _buffer.length;

  /// True if buffer has been disposed.
  bool get isDisposed => _isDisposed;

  /// Adds an [event] to the buffer. If [maxCapacity] is reached, flushes immediately.
  void add(T event) {
    if (_isDisposed) return;

    _buffer.add(event);

    if (_buffer.length >= maxCapacity) {
      flush();
      return;
    }

    _flushTimer ??= Timer(throttleDuration, flush);
  }

  /// Adds multiple [events] to the buffer.
  void addAll(Iterable<T> events) {
    if (_isDisposed) return;
    for (final event in events) {
      add(event);
    }
  }

  /// Immediately flushes all queued items to [onFlush] and resets the timer.
  void flush() {
    _flushTimer?.cancel();
    _flushTimer = null;

    if (_buffer.isEmpty || _isDisposed) return;

    final batch = List<T>.from(_buffer, growable: false);
    _buffer.clear();
    onFlush(batch);
  }

  /// Disposes the buffer and cancels any pending timer.
  void dispose() {
    _isDisposed = true;
    _flushTimer?.cancel();
    _flushTimer = null;
    _buffer.clear();
  }
}

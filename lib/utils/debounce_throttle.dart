/// AC1 — Generic `Debouncer` and `Throttler` utility classes.
///
/// The canonical implementations live in `o2_async_utils.dart`.
/// This file re-exports them under the expected `lib/utils/debounce_throttle.dart`
/// path so all import sites can use either location interchangeably.
///
/// Additionally extends the `Throttler` with an async-safe variant and a
/// stream-based throttle helper for RxDart-free backpressure (used by AC8).
library;

import 'dart:async';
import 'package:flutter/foundation.dart' show VoidCallback;

// ── Re-export canonical implementations ──────────────────────────────────────

export 'package:anime_waifu/utils/o2_async_utils.dart' show Debouncer, Throttler;

// ── Async-capable throttler ───────────────────────────────────────────────────

/// A `Throttler` variant that works with async callbacks and ensures only one
/// execution runs at a time (no overlapping futures).
class AsyncThrottler {
  final Duration interval;
  DateTime? _lastRun;
  bool _running = false;

  AsyncThrottler({this.interval = const Duration(milliseconds: 500)});

  /// Runs [action] if the interval has elapsed and no previous call is in
  /// flight. Returns `true` if the action was invoked.
  Future<bool> run(Future<void> Function() action) async {
    final now = DateTime.now();
    if (_running) return false;
    if (_lastRun != null && now.difference(_lastRun!) < interval) return false;
    _lastRun = now;
    _running = true;
    try {
      await action();
      return true;
    } finally {
      _running = false;
    }
  }

  /// Resets the throttle so the next call is always permitted.
  void reset() {
    _lastRun = null;
    _running = false;
  }
}

// ── Stream throttle helper (AC8) ──────────────────────────────────────────────

/// Wraps a [StreamController] sink and drops events that arrive faster than
/// [interval]. Useful for amplitude/sensor streams that fire far faster than
/// the UI needs them.
///
/// ```dart
/// final throttled = ThrottledSink<double>(
///   interval: const Duration(milliseconds: 120),
///   onEvent: (amp) => _handleAmplitude(amp),
/// );
/// amplitudeStream.listen(throttled.add);
/// ```
class ThrottledSink<T> {
  final Duration interval;
  final void Function(T) onEvent;

  DateTime? _lastFired;

  ThrottledSink({
    required this.interval,
    required this.onEvent,
  });

  /// Forwards [value] to [onEvent] only if [interval] has elapsed since the
  /// last forwarded event. Otherwise the event is silently dropped.
  void add(T value) {
    final now = DateTime.now();
    if (_lastFired == null || now.difference(_lastFired!) >= interval) {
      _lastFired = now;
      onEvent(value);
    }
  }

  /// Resets the throttle so the next event is always forwarded.
  void reset() => _lastFired = null;
}

// ── Leading-edge debouncer ────────────────────────────────────────────────────

/// Like [Debouncer] but fires *immediately* on the first call and then ignores
/// subsequent calls until the [delay] has elapsed (leading-edge behaviour).
///
/// Useful for button-press guards where you want instant feedback but need to
/// prevent rapid double-taps.
class LeadingDebouncer {
  final Duration delay;
  Timer? _cooldown;

  LeadingDebouncer({this.delay = const Duration(milliseconds: 500)});

  /// Runs [action] immediately if not in cooldown, then blocks for [delay].
  bool run(VoidCallback action) {
    if (_cooldown?.isActive ?? false) return false;
    action();
    _cooldown = Timer(delay, () {});
    return true;
  }

  /// Whether the debouncer is currently in its cooldown period.
  bool get isBlocked => _cooldown?.isActive ?? false;

  /// Cancel the cooldown early.
  void reset() {
    _cooldown?.cancel();
    _cooldown = null;
  }

  void dispose() => reset();
}

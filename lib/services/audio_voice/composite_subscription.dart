// lib/services/audio_voice/composite_subscription.dart
// AE4 — Composite disposable for StreamSubscription management.
//
// Tracks multiple [StreamSubscription] objects and disposes them all at once.
// Prevents the common pattern of manually cancelling each subscription.
//
// Usage:
//   final _subs = CompositeSubscription();
//   _subs.add(stream.listen(handler));
//   _subs.add(otherStream.listen(otherHandler));
//   // In dispose():
//   await _subs.cancel();

import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'CompositeSubscription';

/// Holds a collection of [StreamSubscription]s and cancels them atomically.
///
/// Modelled after RxDart's `CompositeSubscription` / RxJava's
/// `CompositeDisposable` — a common pattern in reactive Flutter code.
class CompositeSubscription {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _isDisposed = false;

  /// Whether [cancel] has already been called on this composite.
  bool get isDisposed => _isDisposed;

  /// Adds [subscription] to the composite.
  ///
  /// If the composite is already disposed the subscription is immediately
  /// cancelled and a warning is logged.
  void add(StreamSubscription<dynamic> subscription) {
    if (_isDisposed) {
      AppLogger.warn(
        _tag,
        'add() called on a disposed CompositeSubscription — cancelling immediately',
      );
      subscription.cancel();
      return;
    }
    _subscriptions.add(subscription);
  }

  /// Pauses all managed subscriptions.
  void pauseAll([Future<void>? resumeSignal]) {
    for (final sub in _subscriptions) {
      sub.pause(resumeSignal);
    }
  }

  /// Resumes all managed subscriptions.
  void resumeAll() {
    for (final sub in _subscriptions) {
      sub.resume();
    }
  }

  /// Cancels and removes all subscriptions.
  ///
  /// After this call [isDisposed] is [true] and further [add] calls will
  /// immediately cancel the supplied subscription.
  Future<void> cancel() async {
    if (_isDisposed) return;
    _isDisposed = true;
    final toCancel = List<StreamSubscription<dynamic>>.from(_subscriptions);
    _subscriptions.clear();
    await Future.wait(toCancel.map((s) => s.cancel()));
    AppLogger.debug(_tag, 'Cancelled ${toCancel.length} subscriptions');
  }

  /// Cancels all subscriptions and resets the disposed flag so the composite
  /// can be reused (e.g., across multiple session initialisations).
  Future<void> reset() async {
    await cancel();
    _isDisposed = false;
  }

  /// Number of currently tracked subscriptions.
  int get length => _subscriptions.length;
}

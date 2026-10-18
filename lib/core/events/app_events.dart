import 'dart:async';
import 'package:flutter/foundation.dart';

/// Base class for application events dispatched through [EventBus].
/// Any object or subclass of [AppEvent] can be fired on the event bus.
abstract class AppEvent {
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  AppEvent({
    DateTime? timestamp,
    this.metadata,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() => '$runtimeType(timestamp: $timestamp, metadata: $metadata)';
}

/// A generic application event carrying a string identifier and payload.
class GenericAppEvent extends AppEvent {
  final String name;
  final dynamic payload;

  GenericAppEvent(this.name, [this.payload, Map<String, dynamic>? metadata])
      : super(metadata: metadata);

  @override
  String toString() => 'GenericAppEvent(name: $name, payload: $payload)';
}

/// Singleton EventBus providing a decoupled publish-subscribe pattern across the app.
///
/// Uses a broadcast [StreamController] to allow multiple listeners to subscribe
/// to typed events.
///
/// Example:
/// ```dart
/// // Listen for a specific event type:
/// EventBus.instance.on<MyCustomEvent>().listen((event) {
///   print(event);
/// });
///
/// // Fire an event:
/// EventBus.instance.fire(MyCustomEvent());
/// ```
class EventBus {
  static final EventBus _instance = EventBus._internal();

  /// Returns the singleton instance of [EventBus].
  static EventBus get instance => _instance;

  /// Factory constructor returning the singleton instance.
  factory EventBus() => _instance;

  StreamController<dynamic> _streamController;

  EventBus._internal()
      : _streamController = StreamController<dynamic>.broadcast();

  /// Exposes the underlying broadcast stream of events.
  Stream<dynamic> get stream => _streamController.stream;

  /// Whether the event bus has been closed.
  bool get isClosed => _streamController.isClosed;

  /// Fires a new [event] to all active subscribers.
  ///
  /// Any object can be published as an event.
  void fire(dynamic event) {
    if (!_streamController.isClosed) {
      _streamController.add(event);
    }
  }

  /// Returns a [Stream] filtered to events of type [T].
  ///
  /// If [T] is `dynamic`, returns the unfiltered broadcast stream.
  Stream<T> on<T>() {
    if (T == dynamic) {
      return _streamController.stream.cast<T>();
    }
    return _streamController.stream.where((event) => event is T).cast<T>();
  }

  /// Closes the underlying stream controller.
  void destroy() {
    if (!_streamController.isClosed) {
      _streamController.close();
    }
  }

  /// Resets the internal stream controller.
  /// Primarily intended for unit tests to clear stream state.
  @visibleForTesting
  void reset() {
    if (!_streamController.isClosed) {
      _streamController.close();
    }
    _streamController = StreamController<dynamic>.broadcast();
  }
}

import 'dart:async';

import 'package:anime_waifu/services/app_log.dart' show LogLevel;
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ---------------------------------------------------------------------------
// C53 — Observability & Production Debugging
// FeatureEventBus provides a typed broadcast stream for cross-feature events.
// ---------------------------------------------------------------------------

const _kMaxRecentEvents = 100;

// ── Base Event ───────────────────────────────────────────────────────────────

/// Base class for all application feature events.
abstract class FeatureEvent {
  final String name;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  FeatureEvent({
    required this.name,
    required this.metadata,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() =>
      '[$name @ ${timestamp.toIso8601String()}] '
      '${SecureLog.redactFields(Map<String, Object?>.from(metadata))}';
}

// ── Concrete Event Types ─────────────────────────────────────────────────────

/// Fired whenever the AI generates and returns a response.
class AiResponseEvent extends FeatureEvent {
  final String responsePreview;
  final int latencyMs;

  AiResponseEvent({
    required this.responsePreview,
    required this.latencyMs,
    Map<String, dynamic> metadata = const {},
  }) : super(
          name: 'ai_response',
          metadata: {
            'preview': responsePreview,
            'latencyMs': latencyMs,
            ...metadata,
          },
          timestamp: DateTime.now(),
        );
}

/// Fired on every named route navigation.
class NavigationEvent extends FeatureEvent {
  final String fromRoute;
  final String toRoute;

  NavigationEvent({
    required this.fromRoute,
    required this.toRoute,
    Map<String, dynamic> metadata = const {},
  }) : super(
          name: 'navigation',
          metadata: {
            'from': fromRoute,
            'to': toRoute,
            ...metadata,
          },
          timestamp: DateTime.now(),
        );
}

/// Fired when a recoverable or unrecoverable error occurs.
class ErrorEvent extends FeatureEvent {
  final String errorMessage;
  final bool fatal;

  ErrorEvent({
    required this.errorMessage,
    this.fatal = false,
    Map<String, dynamic> metadata = const {},
  }) : super(
          name: 'error',
          metadata: {
            'message': errorMessage,
            'fatal': fatal,
            ...metadata,
          },
          timestamp: DateTime.now(),
        );
}

/// Fired for performance measurements (render times, API latency, etc.).
class PerformanceEvent extends FeatureEvent {
  final String metric;
  final double value;
  final String unit;

  PerformanceEvent({
    required this.metric,
    required this.value,
    this.unit = 'ms',
    Map<String, dynamic> metadata = const {},
  }) : super(
          name: 'performance',
          metadata: {
            'metric': metric,
            'value': value,
            'unit': unit,
            ...metadata,
          },
          timestamp: DateTime.now(),
        );
}

// ── Bus ──────────────────────────────────────────────────────────────────────

/// C53 — Application-wide typed event bus using a broadcast stream.
///
/// Usage:
/// ```dart
/// // Emit:
/// FeatureEventBus.instance.emit(NavigationEvent(from: '/', to: '/chat'));
///
/// // Listen:
/// FeatureEventBus.instance.on<NavigationEvent>().listen((e) { ... });
/// ```
class FeatureEventBus {
  FeatureEventBus._();
  static final FeatureEventBus instance = FeatureEventBus._();

  final StreamController<FeatureEvent> _controller =
      StreamController<FeatureEvent>.broadcast();

  // Bounded ring buffer for recent event inspection.
  final List<FeatureEvent> _recent = [];

  // ── API ───────────────────────────────────────────────────────────────────

  /// Broadcasts [event] to all active listeners.
  void emit(FeatureEvent event) {
    _controller.add(event);

    // Record in ring buffer.
    _recent.add(event);
    if (_recent.length > _kMaxRecentEvents) {
      _recent.removeAt(0);
    }

    AppLogger.event(
      category: 'feature',
      name: event.name,
      level: LogLevel.info,
      fields: event.metadata,
    );
  }

  /// Returns a typed [Stream] for events of type [T].
  Stream<T> on<T extends FeatureEvent>() =>
      _controller.stream.where((e) => e is T).cast<T>();

  /// Returns the [n] most recent events (newest last).
  List<FeatureEvent> recentEvents(int n) {
    if (n >= _recent.length) return List.unmodifiable(_recent);
    return List.unmodifiable(_recent.sublist(_recent.length - n));
  }

  /// Disposes the stream controller.  Call on app shutdown.
  void dispose() {
    _controller.close();
  }
}

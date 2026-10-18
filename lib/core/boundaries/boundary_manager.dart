// C9 — Clear boundaries between core logic, platform integrations, and UI shell.
//
// BoundaryManager coordinates integration layers, enforcing isolation,
// safe execution, graceful fallbacks, and diagnostics across architectural layers.

library;

import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'BoundaryManager';

/// Architectural layers recognized by the boundary manager (Epic C9).
enum BoundaryLayer {
  /// Core domain logic, business services, and repositories.
  core,

  /// Platform-specific bridges, method channels, hardware, and OS integrations.
  platform,

  /// Presentation shell, UI widgets, dialogs, and navigation.
  ui,
}

/// Status of an individual boundary adapter or integration bridge.
enum BoundaryStatus {
  uninitialized,
  initializing,
  ready,
  degraded,
  failed,
  disposed,
}

/// Execution policies when crossing architectural boundaries.
enum BoundaryExecutionPolicy {
  /// Throws or rethrows exceptions when the boundary fails.
  strict,

  /// Attempts primary execution; on failure runs provided fallback handler or returns default.
  resilient,

  /// Logs errors, suppresses exceptions, and returns fallback or null.
  bestEffort,
}

/// Envelope representing a request dispatched across an architectural boundary.
class BoundaryRequest<T> {
  final String action;
  final BoundaryLayer source;
  final BoundaryLayer target;
  final Map<String, dynamic> payload;
  final Duration timeout;
  final BoundaryExecutionPolicy policy;
  final DateTime timestamp;

  BoundaryRequest({
    required this.action,
    required this.source,
    required this.target,
    this.payload = const {},
    this.timeout = const Duration(seconds: 10),
    this.policy = BoundaryExecutionPolicy.resilient,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() =>
      'BoundaryRequest(action: $action, ${source.name} -> ${target.name})';
}

/// Result envelope returned from a cross-boundary invocation.
class BoundaryResponse<T> {
  final bool isSuccess;
  final T? data;
  final Object? error;
  final StackTrace? stackTrace;
  final Duration executionDuration;
  final String action;

  const BoundaryResponse.success({
    required this.action,
    required this.data,
    required this.executionDuration,
  })  : isSuccess = true,
        error = null,
        stackTrace = null;

  const BoundaryResponse.failure({
    required this.action,
    required this.error,
    this.stackTrace,
    required this.executionDuration,
    this.data,
  }) : isSuccess = false;

  @override
  String toString() => isSuccess
      ? 'BoundaryResponse.success(action: $action, data: $data)'
      : 'BoundaryResponse.failure(action: $action, error: $error)';
}

/// Contract for boundary adapters that bridge communication between layers.
abstract class IBoundaryAdapter {
  /// Unique identifier of this adapter (e.g., 'platform_audio', 'device_sensors').
  String get id;

  /// The layer hosting this adapter.
  BoundaryLayer get layer;

  /// Supported destination layers this adapter can communicate with.
  Set<BoundaryLayer> get supportedTargets;

  /// Current operational status.
  BoundaryStatus get status;

  /// Initializes underlying native bridges or domain hooks.
  Future<void> initialize();

  /// Disposes of underlying channels or listeners.
  Future<void> dispose();

  /// Executes an operation handled by this adapter.
  Future<T> handle<T>(BoundaryRequest<T> request);
}

/// Event emitted whenever an integration boundary is crossed or state changes.
class BoundaryEvent {
  final String action;
  final BoundaryLayer source;
  final BoundaryLayer target;
  final bool success;
  final Duration latency;
  final Object? error;
  final DateTime timestamp;

  BoundaryEvent({
    required this.action,
    required this.source,
    required this.target,
    required this.success,
    required this.latency,
    this.error,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Diagnostics snapshot for an integration boundary.
class BoundaryMetrics {
  final int totalInvocations;
  final int successfulInvocations;
  final int failedInvocations;
  final int fallbackInvocations;
  final Duration totalLatency;

  const BoundaryMetrics({
    this.totalInvocations = 0,
    this.successfulInvocations = 0,
    this.failedInvocations = 0,
    this.fallbackInvocations = 0,
    this.totalLatency = Duration.zero,
  });

  double get averageLatencyMs => totalInvocations == 0
      ? 0.0
      : totalLatency.inMicroseconds / (totalInvocations * 1000.0);

  double get failureRate =>
      totalInvocations == 0 ? 0.0 : (failedInvocations / totalInvocations);

  BoundaryMetrics copyWith({
    int? totalInvocations,
    int? successfulInvocations,
    int? failedInvocations,
    int? fallbackInvocations,
    Duration? totalLatency,
  }) {
    return BoundaryMetrics(
      totalInvocations: totalInvocations ?? this.totalInvocations,
      successfulInvocations:
          successfulInvocations ?? this.successfulInvocations,
      failedInvocations: failedInvocations ?? this.failedInvocations,
      fallbackInvocations: fallbackInvocations ?? this.fallbackInvocations,
      totalLatency: totalLatency ?? this.totalLatency,
    );
  }
}

/// Central manager that enforces boundaries between core logic, platform integrations,
/// and the UI shell (Epic C9).
class BoundaryManager {
  BoundaryManager._();

  /// Singleton instance.
  static final BoundaryManager instance = BoundaryManager._();

  /// Factory constructor for DI or testing isolation.
  factory BoundaryManager.isolated() => BoundaryManager._();

  final Map<String, IBoundaryAdapter> _adapters = {};
  final StreamController<BoundaryEvent> _eventController =
      StreamController<BoundaryEvent>.broadcast();

  BoundaryMetrics _metrics = const BoundaryMetrics();
  bool _initialized = false;

  /// Broadcast stream of cross-boundary execution events for observability.
  Stream<BoundaryEvent> get events => _eventController.stream;

  /// Current metrics snapshot.
  BoundaryMetrics get metrics => _metrics;

  /// Whether the boundary manager has been initialized.
  bool get isInitialized => _initialized;

  /// Registers an adapter bridging specific layers.
  void registerAdapter(IBoundaryAdapter adapter) {
    if (_adapters.containsKey(adapter.id)) {
      AppLogger.warn(
        _tag,
        'Overwriting existing boundary adapter: ${adapter.id}',
      );
    }
    _adapters[adapter.id] = adapter;
    AppLogger.debug(
      _tag,
      'Registered adapter "${adapter.id}" for layer ${adapter.layer.name}',
    );
  }

  /// Unregisters an adapter by its ID.
  Future<void> unregisterAdapter(String adapterId) async {
    final adapter = _adapters.remove(adapterId);
    if (adapter != null) {
      try {
        await adapter.dispose();
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Error disposing adapter $adapterId during unregister',
          e,
          st,
        );
      }
    }
  }

  /// Retrieves a registered adapter, if present.
  IBoundaryAdapter? getAdapter(String adapterId) => _adapters[adapterId];

  /// Checks if an adapter is currently registered.
  bool hasAdapter(String adapterId) => _adapters.containsKey(adapterId);

  /// Returns all registered adapter IDs.
  List<String> get registeredAdapterIds => _adapters.keys.toList();

  /// Initializes all registered adapters.
  Future<void> initializeAll() async {
    if (_initialized) return;
    AppLogger.info(_tag, 'Initializing ${_adapters.length} boundary adapters...');

    for (final entry in _adapters.entries) {
      try {
        await entry.value.initialize();
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Failed to initialize adapter "${entry.key}"',
          e,
          st,
        );
      }
    }

    _initialized = true;
  }

  /// Disposes of all registered adapters and resets state.
  Future<void> disposeAll() async {
    for (final entry in _adapters.entries) {
      try {
        await entry.value.dispose();
      } catch (e, st) {
        AppLogger.error(
          _tag,
          'Failed to dispose adapter "${entry.key}"',
          e,
          st,
        );
      }
    }
    _adapters.clear();
    _initialized = false;
  }

  /// Checks if platform layer adapters are operational.
  bool get isPlatformReady {
    final platformAdapters = _adapters.values
        .where((a) => a.layer == BoundaryLayer.platform)
        .toList();
    if (platformAdapters.isEmpty) return true;
    return platformAdapters.every(
      (a) =>
          a.status == BoundaryStatus.ready ||
          a.status == BoundaryStatus.degraded,
    );
  }

  /// Checks if core domain layer adapters are operational.
  bool get isCoreReady {
    final coreAdapters =
        _adapters.values.where((a) => a.layer == BoundaryLayer.core).toList();
    if (coreAdapters.isEmpty) return true;
    return coreAdapters.every(
      (a) =>
          a.status == BoundaryStatus.ready ||
          a.status == BoundaryStatus.degraded,
    );
  }

  /// Executes an operation crossing a boundary with full resilience and error isolation.
  ///
  /// Enforces that the request is routed through a registered adapter capable of
  /// reaching [request.target].
  Future<BoundaryResponse<T>> execute<T>(
    BoundaryRequest<T> request, {
    String? preferredAdapterId,
    T? fallbackValue,
    FutureOr<T> Function()? fallbackHandler,
  }) async {
    final stopwatch = Stopwatch()..start();

    // 1. Validate boundary separation
    if (request.source == request.target) {
      AppLogger.warn(
        _tag,
        'Cross-boundary request with identical source and target (${request.source.name})',
      );
    }

    // 2. Locate matching adapter
    IBoundaryAdapter? adapter;
    if (preferredAdapterId != null) {
      adapter = _adapters[preferredAdapterId];
    } else {
      adapter = _findAdapterFor(request.source, request.target);
    }

    if (adapter == null) {
      final error = StateError(
        'No registered boundary adapter found from ${request.source.name} to ${request.target.name}',
      );
      return _handleExecutionFailure<T>(
        request: request,
        error: error,
        stackTrace: StackTrace.current,
        stopwatch: stopwatch,
        fallbackValue: fallbackValue,
        fallbackHandler: fallbackHandler,
      );
    }

    // 3. Execute with timeout and error capture
    try {
      final result = await adapter
          .handle<T>(request)
          .timeout(request.timeout);
      stopwatch.stop();

      _recordSuccess(stopwatch.elapsed);
      _emitEvent(
        BoundaryEvent(
          action: request.action,
          source: request.source,
          target: request.target,
          success: true,
          latency: stopwatch.elapsed,
        ),
      );

      return BoundaryResponse<T>.success(
        action: request.action,
        data: result,
        executionDuration: stopwatch.elapsed,
      );
    } catch (error, stackTrace) {
      stopwatch.stop();
      return _handleExecutionFailure<T>(
        request: request,
        error: error,
        stackTrace: stackTrace,
        stopwatch: stopwatch,
        fallbackValue: fallbackValue,
        fallbackHandler: fallbackHandler,
      );
    }
  }

  /// Convenience wrapper to invoke platform integration capabilities from the UI or Core layer.
  Future<T?> invokePlatform<T>({
    required String action,
    required BoundaryLayer caller,
    Map<String, dynamic> payload = const {},
    Duration timeout = const Duration(seconds: 5),
    T? fallback,
    FutureOr<T> Function()? fallbackHandler,
  }) async {
    final response = await execute<T>(
      BoundaryRequest<T>(
        action: action,
        source: caller,
        target: BoundaryLayer.platform,
        payload: payload,
        timeout: timeout,
        policy: BoundaryExecutionPolicy.resilient,
      ),
      fallbackValue: fallback,
      fallbackHandler: fallbackHandler,
    );
    return response.data ?? fallback;
  }

  /// Convenience wrapper to invoke core domain logic from UI Shell or Platform bridges.
  Future<T?> invokeCore<T>({
    required String action,
    required BoundaryLayer caller,
    Map<String, dynamic> payload = const {},
    Duration timeout = const Duration(seconds: 8),
    T? fallback,
    FutureOr<T> Function()? fallbackHandler,
  }) async {
    final response = await execute<T>(
      BoundaryRequest<T>(
        action: action,
        source: caller,
        target: BoundaryLayer.core,
        payload: payload,
        timeout: timeout,
        policy: BoundaryExecutionPolicy.resilient,
      ),
      fallbackValue: fallback,
      fallbackHandler: fallbackHandler,
    );
    return response.data ?? fallback;
  }

  /// Convenience wrapper to send updates or events to the UI Shell from Core or Platform.
  Future<T?> invokeUi<T>({
    required String action,
    required BoundaryLayer caller,
    Map<String, dynamic> payload = const {},
    Duration timeout = const Duration(seconds: 3),
    T? fallback,
  }) async {
    final response = await execute<T>(
      BoundaryRequest<T>(
        action: action,
        source: caller,
        target: BoundaryLayer.ui,
        payload: payload,
        timeout: timeout,
        policy: BoundaryExecutionPolicy.bestEffort,
      ),
      fallbackValue: fallback,
    );
    return response.data ?? fallback;
  }

  /// Resets internal telemetry counters.
  void resetMetrics() {
    _metrics = const BoundaryMetrics();
  }

  IBoundaryAdapter? _findAdapterFor(
    BoundaryLayer source,
    BoundaryLayer target,
  ) {
    for (final adapter in _adapters.values) {
      if (adapter.layer == source &&
          adapter.supportedTargets.contains(target)) {
        return adapter;
      }
    }
    // Also allow bidirectional adapters hosted at the target layer
    for (final adapter in _adapters.values) {
      if (adapter.layer == target &&
          adapter.supportedTargets.contains(source)) {
        return adapter;
      }
    }
    return null;
  }

  Future<BoundaryResponse<T>> _handleExecutionFailure<T>({
    required BoundaryRequest<T> request,
    required Object error,
    required StackTrace stackTrace,
    required Stopwatch stopwatch,
    required T? fallbackValue,
    required FutureOr<T> Function()? fallbackHandler,
  }) async {
    AppLogger.error(
      _tag,
      'Boundary execution error: ${request.action} (${request.source.name} -> ${request.target.name})',
      error,
      stackTrace,
    );

    _recordFailure(stopwatch.elapsed);
    _emitEvent(
      BoundaryEvent(
        action: request.action,
        source: request.source,
        target: request.target,
        success: false,
        latency: stopwatch.elapsed,
        error: error,
      ),
    );

    if (request.policy == BoundaryExecutionPolicy.strict) {
      return BoundaryResponse<T>.failure(
        action: request.action,
        error: error,
        stackTrace: stackTrace,
        executionDuration: stopwatch.elapsed,
      );
    }

    // Try fallback handler
    if (fallbackHandler != null) {
      try {
        final fallbackResult = await fallbackHandler();
        _recordFallback();
        return BoundaryResponse<T>.success(
          action: request.action,
          data: fallbackResult,
          executionDuration: stopwatch.elapsed,
        );
      } catch (fallbackErr, fallbackSt) {
        AppLogger.error(
          _tag,
          'Fallback handler failed for ${request.action}',
          fallbackErr,
          fallbackSt,
        );
      }
    }

    // Fall back to default value
    if (fallbackValue != null) {
      _recordFallback();
      return BoundaryResponse<T>.success(
        action: request.action,
        data: fallbackValue,
        executionDuration: stopwatch.elapsed,
      );
    }

    return BoundaryResponse<T>.failure(
      action: request.action,
      error: error,
      stackTrace: stackTrace,
      executionDuration: stopwatch.elapsed,
      data: null,
    );
  }

  void _recordSuccess(Duration latency) {
    _metrics = _metrics.copyWith(
      totalInvocations: _metrics.totalInvocations + 1,
      successfulInvocations: _metrics.successfulInvocations + 1,
      totalLatency: _metrics.totalLatency + latency,
    );
  }

  void _recordFailure(Duration latency) {
    _metrics = _metrics.copyWith(
      totalInvocations: _metrics.totalInvocations + 1,
      failedInvocations: _metrics.failedInvocations + 1,
      totalLatency: _metrics.totalLatency + latency,
    );
  }

  void _recordFallback() {
    _metrics = _metrics.copyWith(
      fallbackInvocations: _metrics.fallbackInvocations + 1,
    );
  }

  void _emitEvent(BoundaryEvent event) {
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }
}

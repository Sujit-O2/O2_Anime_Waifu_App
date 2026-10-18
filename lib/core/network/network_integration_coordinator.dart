import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Network connection quality level (NET-007, NET-015).
enum NetworkQuality {
  offline,
  degraded, // 2G, high latency, packet loss
  cellular, // 3G/4G/5G
  wifi,
  unknown,
}

/// Overall network service status (NET-007).
enum NetworkServiceStatus {
  online,
  degraded,
  offline,
  serviceUnavailable,
}

/// Structured network error classification (NET-002, NET-012).
enum NetworkErrorType {
  timeout,
  offline,
  unauthorized,
  forbidden,
  notFound,
  serverError,
  serviceUnavailable,
  malformedPayload,
  platformBridgeError,
  cancelled,
  rateLimited,
  partialFailure,
  unknown,
}

/// Structured network error representation (NET-002, NET-010, NET-012).
class NetworkError {
  final NetworkErrorType type;
  final int? statusCode;
  final String message;
  final String endpoint;
  final DateTime timestamp;
  final bool isRetryable;
  final dynamic originalError;

  NetworkError({
    required this.type,
    this.statusCode,
    required this.message,
    this.endpoint = '',
    DateTime? timestamp,
    this.isRetryable = false,
    this.originalError,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() =>
      'NetworkError(type: $type, status: $statusCode, endpoint: $endpoint, message: $message)';
}

/// Result envelope for network operations, ensuring no unhandled crashes (NET-017).
class NetworkResult<T> {
  final bool isSuccess;
  final T? data;
  final NetworkError? error;
  final bool isDegraded;
  final bool isFallback;
  final int latencyMs;

  const NetworkResult._({
    required this.isSuccess,
    this.data,
    this.error,
    this.isDegraded = false,
    this.isFallback = false,
    this.latencyMs = 0,
  });

  factory NetworkResult.success(T data, {bool isDegraded = false, int latencyMs = 0}) {
    return NetworkResult._(
      isSuccess: true,
      data: data,
      isDegraded: isDegraded,
      latencyMs: latencyMs,
    );
  }

  factory NetworkResult.fallback(T fallbackData, {NetworkError? originalError, int latencyMs = 0}) {
    return NetworkResult._(
      isSuccess: true,
      data: fallbackData,
      error: originalError,
      isDegraded: true,
      isFallback: true,
      latencyMs: latencyMs,
    );
  }

  factory NetworkResult.failure(NetworkError error, {int latencyMs = 0}) {
    return NetworkResult._(
      isSuccess: false,
      error: error,
      latencyMs: latencyMs,
    );
  }
}

/// Cancellation token for long-running network operations (NET-009).
class NetworkCancellationToken {
  bool _isCancelled = false;
  String? _cancelReason;

  bool get isCancelled => _isCancelled;
  String? get cancelReason => _cancelReason;

  void cancel([String reason = 'Operation cancelled by caller']) {
    _isCancelled = true;
    _cancelReason = reason;
  }

  void throwIfCancelled() {
    if (_isCancelled) {
      throw NetworkCancelledException(_cancelReason ?? 'Operation cancelled');
    }
  }
}

/// Exception thrown when a network call is cancelled (NET-009).
class NetworkCancelledException implements Exception {
  final String message;
  const NetworkCancelledException(this.message);

  @override
  String toString() => 'NetworkCancelledException: $message';
}

/// Retry policy with exponential backoff and jitter (NET-001, NET-004).
class RetryPolicy {
  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  final double jitterFactor;
  final Set<int> retryableStatusCodes;

  const RetryPolicy({
    this.maxRetries = 3,
    this.initialDelay = const Duration(milliseconds: 200),
    this.maxDelay = const Duration(milliseconds: 3000),
    this.jitterFactor = 0.2,
    this.retryableStatusCodes = const {408, 429, 500, 502, 503, 504},
  });

  Duration calculateDelay(int attempt) {
    if (attempt <= 0) return Duration.zero;
    final exponentialMs = initialDelay.inMilliseconds * pow(2, attempt - 1);
    final cappedMs = min(exponentialMs.toDouble(), maxDelay.inMilliseconds.toDouble());
    final jitter = (Random().nextDouble() * 2 - 1) * jitterFactor * cappedMs;
    final finalMs = max(0, (cappedMs + jitter).toInt());
    return Duration(milliseconds: finalMs);
  }

  bool isStatusCodeRetryable(int? statusCode) {
    if (statusCode == null) return true; // Socket / timeout errors are retryable
    return retryableStatusCodes.contains(statusCode);
  }
}

/// Background sync execution priority (NET-019).
enum SyncPriority {
  critical, // auth, payment, security
  high,     // chat messages, immediate user intent
  normal,   // preferences, stats
  background, // bulk history, prefetching
}

/// Conflict resolution strategy for background sync payloads (NET-019).
enum ConflictResolutionStrategy {
  clientWins,
  serverWins,
  timestampWins, // Last Write Wins (LWW)
  mergeCustom,
}

/// Sync payload record for background queues (NET-005, NET-019).
class SyncPayloadItem {
  final String id;
  final String jobId;
  final SyncPriority priority;
  final DateTime timestamp;
  final int version;
  final Map<String, dynamic> data;

  const SyncPayloadItem({
    required this.id,
    required this.jobId,
    required this.priority,
    required this.timestamp,
    this.version = 1,
    required this.data,
  });

  SyncPayloadItem copyWith({
    String? id,
    String? jobId,
    SyncPriority? priority,
    DateTime? timestamp,
    int? version,
    Map<String, dynamic>? data,
  }) {
    return SyncPayloadItem(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      priority: priority ?? this.priority,
      timestamp: timestamp ?? this.timestamp,
      version: version ?? this.version,
      data: data ?? this.data,
    );
  }
}

/// Structured network log entry (NET-010).
class NetworkLogEntry {
  final DateTime timestamp;
  final String method;
  final String url;
  final int? statusCode;
  final int durationMs;
  final String? error;
  final bool isDegraded;
  final int payloadSizeBytes;

  const NetworkLogEntry({
    required this.timestamp,
    required this.method,
    required this.url,
    this.statusCode,
    required this.durationMs,
    this.error,
    this.isDegraded = false,
    this.payloadSizeBytes = 0,
  });

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.toIso8601String(),
        'method': method,
        'url': url,
        'statusCode': statusCode,
        'durationMs': durationMs,
        'error': error,
        'isDegraded': isDegraded,
        'payloadSizeBytes': payloadSizeBytes,
      };
}

/// Coordinator for all network operations, error translation, sync deduplication,
/// resilience, and fallback handling (NET-001 through NET-020).
class NetworkIntegrationCoordinator {
  NetworkIntegrationCoordinator._();
  static final NetworkIntegrationCoordinator instance = NetworkIntegrationCoordinator._();

  static const String _tag = 'NetworkIntegrationCoordinator';

  // Network quality & status
  NetworkQuality _networkQuality = NetworkQuality.wifi;
  NetworkQuality get networkQuality => _networkQuality;

  NetworkServiceStatus _manualServiceStatus = NetworkServiceStatus.online;

  NetworkServiceStatus get serviceStatus {
    if (_networkQuality == NetworkQuality.offline) {
      return NetworkServiceStatus.offline;
    }
    if (_networkQuality == NetworkQuality.degraded) {
      return NetworkServiceStatus.degraded;
    }
    return _manualServiceStatus;
  }

  void updateNetworkQuality(NetworkQuality quality) {
    _networkQuality = quality;
    AppLogger.info(_tag, 'Network quality updated: $quality');
  }

  void updateServiceStatus(NetworkServiceStatus status) {
    _manualServiceStatus = status;
    AppLogger.info(_tag, 'Network service status updated: $status');
  }

  // NET-005 & NET-006: In-flight sync jobs and coalescing locks
  final Map<String, Future<dynamic>> _inflightSyncTasks = {};
  final Set<String> _activeSyncJobLocks = {};

  // NET-008: Status polling circuit breaker
  final Map<String, int> _consecutiveUnchangedPolls = {};
  final Map<String, dynamic> _lastPollValues = {};
  final Set<String> _trippedPollCircuitBreakers = {};

  // NET-010: Ring buffer of network logs
  static const int _maxLogs = 100;
  final List<NetworkLogEntry> _networkLogs = [];
  List<NetworkLogEntry> get networkLogs => List.unmodifiable(_networkLogs);

  // NET-011: Token refresh mutex
  Completer<String>? _tokenRefreshCompleter;

  // NET-018: Registered fallbacks
  final Map<String, dynamic> _fallbackRegistry = {};

  // NET-020: Deprecated endpoints routing & dead code path tracking
  final Map<String, String> _deprecatedEndpointRedirects = {};
  final Set<String> _deprecatedAccessedEndpoints = {};

  /// Reset internal state for test teardown.
  void reset() {
    _networkQuality = NetworkQuality.wifi;
    _manualServiceStatus = NetworkServiceStatus.online;
    _inflightSyncTasks.clear();
    _activeSyncJobLocks.clear();
    _consecutiveUnchangedPolls.clear();
    _lastPollValues.clear();
    _trippedPollCircuitBreakers.clear();
    _networkLogs.clear();
    _tokenRefreshCompleter = null;
    _fallbackRegistry.clear();
    _deprecatedEndpointRedirects.clear();
    _deprecatedAccessedEndpoints.clear();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-001 & NET-015: Timeout calculation based on connection quality & device
  // ───────────────────────────────────────────────────────────────────────────
  Duration getEffectiveTimeout({
    Duration requestedTimeout = const Duration(seconds: 15),
    bool isLowEndDevice = false,
  }) {
    if (_networkQuality == NetworkQuality.degraded || isLowEndDevice) {
      // Scale timeout for 2G/slower connections or older devices
      return Duration(milliseconds: (requestedTimeout.inMilliseconds * 2.5).toInt());
    }
    return requestedTimeout;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-002 & NET-012: Centralized error handling and status mapping
  // ───────────────────────────────────────────────────────────────────────────
  NetworkError handleError(
    dynamic error, {
    String endpoint = '',
    int? statusCode,
  }) {
    if (error is NetworkCancelledException) {
      return NetworkError(
        type: NetworkErrorType.cancelled,
        message: error.message,
        endpoint: endpoint,
        isRetryable: false,
        originalError: error,
      );
    }

    if (_networkQuality == NetworkQuality.offline) {
      return NetworkError(
        type: NetworkErrorType.offline,
        message: 'Device is offline',
        endpoint: endpoint,
        isRetryable: true,
        originalError: error,
      );
    }

    if (error is TimeoutException) {
      return NetworkError(
        type: NetworkErrorType.timeout,
        statusCode: 408,
        message: 'Request timed out: ${error.message}',
        endpoint: endpoint,
        isRetryable: true,
        originalError: error,
      );
    }

    if (error is FormatException) {
      return NetworkError(
        type: NetworkErrorType.malformedPayload,
        message: 'Malformed response payload: ${error.message}',
        endpoint: endpoint,
        isRetryable: false,
        originalError: error,
      );
    }

    if (error is PlatformException) {
      return NetworkError(
        type: NetworkErrorType.platformBridgeError,
        message: 'Platform bridge error: ${error.code} - ${error.message}',
        endpoint: endpoint,
        isRetryable: false,
        originalError: error,
      );
    }

    if (statusCode != null) {
      final type = switch (statusCode) {
        401 => NetworkErrorType.unauthorized,
        403 => NetworkErrorType.forbidden,
        404 => NetworkErrorType.notFound,
        408 => NetworkErrorType.timeout,
        429 => NetworkErrorType.rateLimited,
        503 => NetworkErrorType.serviceUnavailable,
        >= 500 && < 600 => NetworkErrorType.serverError,
        _ => NetworkErrorType.unknown,
      };

      final isRetryable = const {408, 429, 500, 502, 503, 504}.contains(statusCode);

      return NetworkError(
        type: type,
        statusCode: statusCode,
        message: 'HTTP error $statusCode: ${error.toString()}',
        endpoint: endpoint,
        isRetryable: isRetryable,
        originalError: error,
      );
    }

    return NetworkError(
      type: NetworkErrorType.unknown,
      message: error.toString(),
      endpoint: endpoint,
      isRetryable: true,
      originalError: error,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-003 & NET-012: Guard API responses against malformed / partial data
  // ───────────────────────────────────────────────────────────────────────────
  NetworkResult<T> guardApiResponse<T>(
    dynamic rawBody, {
    required T Function(Map<String, dynamic> json) parser,
    T? fallback,
    String endpoint = '',
  }) {
    if (rawBody == null) {
      if (fallback != null) {
        return NetworkResult.fallback(
          fallback,
          originalError: NetworkError(
            type: NetworkErrorType.malformedPayload,
            message: 'Response body was null',
            endpoint: endpoint,
          ),
        );
      }
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.malformedPayload,
          message: 'Response body was null',
          endpoint: endpoint,
        ),
      );
    }

    Map<String, dynamic>? parsedMap;

    try {
      if (rawBody is Map<String, dynamic>) {
        parsedMap = rawBody;
      } else if (rawBody is Map) {
        parsedMap = Map<String, dynamic>.from(rawBody);
      } else if (rawBody is String) {
        final trimmed = rawBody.trim();
        if (trimmed.isEmpty || trimmed.startsWith('<') || !trimmed.startsWith('{')) {
          throw const FormatException('Expected JSON object payload, got HTML or non-JSON string');
        }
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          parsedMap = Map<String, dynamic>.from(decoded);
        } else {
          throw const FormatException('Decoded payload is not a JSON object');
        }
      }
    } catch (e) {
      AppLogger.warn(_tag, 'Malformed response payload on $endpoint: $e');
      if (fallback != null) {
        return NetworkResult.fallback(
          fallback,
          originalError: NetworkError(
            type: NetworkErrorType.malformedPayload,
            message: e.toString(),
            endpoint: endpoint,
          ),
        );
      }
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.malformedPayload,
          message: e.toString(),
          endpoint: endpoint,
          originalError: e,
        ),
      );
    }

    if (parsedMap == null) {
      if (fallback != null) {
        return NetworkResult.fallback(fallback);
      }
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.malformedPayload,
          message: 'Unable to parse payload into map',
          endpoint: endpoint,
        ),
      );
    }

    try {
      final result = parser(parsedMap);
      return NetworkResult.success(result);
    } catch (e) {
      AppLogger.error(_tag, 'Parser failure on $endpoint', e);
      if (fallback != null) {
        return NetworkResult.fallback(
          fallback,
          originalError: NetworkError(
            type: NetworkErrorType.partialFailure,
            message: 'Parser error: $e',
            endpoint: endpoint,
          ),
        );
      }
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.partialFailure,
          message: 'Parser error: $e',
          endpoint: endpoint,
          originalError: e,
        ),
      );
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-013: Request payload sanitation
  // ───────────────────────────────────────────────────────────────────────────
  Map<String, dynamic> sanitizePayload(
    Map<String, dynamic> rawPayload, {
    int maxStringLength = 4000,
  }) {
    final clean = <String, dynamic>{};

    for (final entry in rawPayload.entries) {
      final key = entry.key.trim();
      final val = entry.value;

      if (val is String) {
        // Strip null bytes and XSS script tags, trim whitespace
        var sanitized = val
            .replaceAll('\x00', '')
            .replaceAll(RegExp(r'<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>', caseSensitive: false), '')
            .trim();
        if (sanitized.length > maxStringLength) {
          sanitized = sanitized.substring(0, maxStringLength);
        }
        clean[key] = sanitized;
      } else if (val is Map<String, dynamic>) {
        clean[key] = sanitizePayload(val, maxStringLength: maxStringLength);
      } else if (val is List) {
        clean[key] = val.map((item) {
          if (item is String) {
            return item.replaceAll('\x00', '').trim();
          } else if (item is Map<String, dynamic>) {
            return sanitizePayload(item, maxStringLength: maxStringLength);
          }
          return item;
        }).toList();
      } else {
        clean[key] = val;
      }
    }

    return clean;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-001, NET-004, NET-009, NET-017, NET-018: Resilient execution wrapper
  // ───────────────────────────────────────────────────────────────────────────
  Future<NetworkResult<T>> executeRequest<T>({
    required Future<T> Function() action,
    String endpoint = '',
    Duration? timeout,
    RetryPolicy retryPolicy = const RetryPolicy(),
    NetworkCancellationToken? cancellationToken,
    T? fallbackContent,
    bool isLowEndDevice = false,
  }) async {
    final effectiveEndpoint = resolveEndpoint(endpoint);
    final stopwatch = Stopwatch()..start();

    // NET-007 & NET-018: Offline check
    if (_networkQuality == NetworkQuality.offline) {
      final error = NetworkError(
        type: NetworkErrorType.offline,
        message: 'Device is offline',
        endpoint: effectiveEndpoint,
        isRetryable: true,
      );
      _recordLog(NetworkLogEntry(
        timestamp: DateTime.now(),
        method: 'EXEC',
        url: effectiveEndpoint,
        durationMs: stopwatch.elapsedMilliseconds,
        error: error.message,
        isDegraded: true,
      ));

      final fallback = fallbackContent ?? getFallback<T>(effectiveEndpoint);
      if (fallback != null) {
        return NetworkResult.fallback(fallback, originalError: error);
      }
      return NetworkResult.failure(error);
    }

    final effectiveTimeout = getEffectiveTimeout(
      requestedTimeout: timeout ?? const Duration(seconds: 15),
      isLowEndDevice: isLowEndDevice,
    );

    int attempt = 0;
    while (true) {
      attempt++;
      cancellationToken?.throwIfCancelled();

      try {
        final resultFuture = action();
        final response = await resultFuture.timeout(effectiveTimeout);
        stopwatch.stop();

        _recordLog(NetworkLogEntry(
          timestamp: DateTime.now(),
          method: 'EXEC',
          url: effectiveEndpoint,
          statusCode: 200,
          durationMs: stopwatch.elapsedMilliseconds,
          isDegraded: _networkQuality == NetworkQuality.degraded,
        ));

        return NetworkResult.success(
          response,
          isDegraded: _networkQuality == NetworkQuality.degraded,
          latencyMs: stopwatch.elapsedMilliseconds,
        );
      } catch (e) {
        if (e is NetworkCancelledException) {
          final error = NetworkError(
            type: NetworkErrorType.cancelled,
            message: e.message,
            endpoint: effectiveEndpoint,
          );
          return NetworkResult.failure(error, latencyMs: stopwatch.elapsedMilliseconds);
        }

        final netError = handleError(e, endpoint: effectiveEndpoint);

        final canRetry = attempt <= retryPolicy.maxRetries && netError.isRetryable;
        if (canRetry) {
          final delay = retryPolicy.calculateDelay(attempt);
          AppLogger.warn(_tag, 'Retry attempt $attempt for $effectiveEndpoint after ${delay.inMilliseconds}ms due to: ${netError.message}');
          await Future.delayed(delay);
          continue;
        }

        stopwatch.stop();
        _recordLog(NetworkLogEntry(
          timestamp: DateTime.now(),
          method: 'EXEC',
          url: effectiveEndpoint,
          statusCode: netError.statusCode,
          durationMs: stopwatch.elapsedMilliseconds,
          error: netError.message,
          isDegraded: true,
        ));

        // NET-018: Provide fallback if available
        final fallback = fallbackContent ?? getFallback<T>(effectiveEndpoint);
        if (fallback != null) {
          return NetworkResult.fallback(
            fallback,
            originalError: netError,
            latencyMs: stopwatch.elapsedMilliseconds,
          );
        }

        return NetworkResult.failure(netError, latencyMs: stopwatch.elapsedMilliseconds);
      }
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-016: Non-blocking execution to keep main UI unblocked
  // ───────────────────────────────────────────────────────────────────────────
  void executeNonBlocking<T>({
    required Future<T> Function() action,
    void Function(NetworkResult<T> result)? onComplete,
    String endpoint = '',
    T? fallback,
  }) {
    unawaited(
      executeRequest<T>(
        action: action,
        endpoint: endpoint,
        fallbackContent: fallback,
      ).then((result) {
        onComplete?.call(result);
      }).catchError((e) {
        final err = handleError(e, endpoint: endpoint);
        onComplete?.call(NetworkResult.failure(err));
      }),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-005, NET-006: Sync job deduplication and race condition coalescing
  // ───────────────────────────────────────────────────────────────────────────
  Future<NetworkResult<T>> executeSyncJob<T>({
    required String jobId,
    required Future<T> Function() syncTask,
    SyncPriority priority = SyncPriority.normal,
  }) async {
    // NET-006: Coalesce duplicate in-flight executions
    if (_inflightSyncTasks.containsKey(jobId)) {
      AppLogger.info(_tag, 'Coalescing in-flight sync task for jobId: $jobId');
      final existingFuture = _inflightSyncTasks[jobId]! as Future<NetworkResult<T>>;
      return existingFuture;
    }

    // NET-005: Mutex lock to prevent duplicate execution across queues
    if (_activeSyncJobLocks.contains(jobId)) {
      AppLogger.warn(_tag, 'Sync job lock already acquired for $jobId, skipping duplicate execution');
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.unknown,
          message: 'Sync job $jobId is already running',
          endpoint: jobId,
        ),
      );
    }

    _activeSyncJobLocks.add(jobId);

    final future = executeRequest<T>(
      action: syncTask,
      endpoint: 'sync://$jobId',
    );

    _inflightSyncTasks[jobId] = future;

    try {
      final result = await future;
      return result;
    } finally {
      unawaited(_inflightSyncTasks.remove(jobId));
      _activeSyncJobLocks.remove(jobId);
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-008: Circuit breaker preventing polling sync loops
  // ───────────────────────────────────────────────────────────────────────────
  Future<NetworkResult<T>> pollStatus<T>({
    required String pollKey,
    required Future<T> Function() fetchStatus,
    required bool Function(T status) hasChanged,
    int maxConsecutiveUnchanged = 5,
  }) async {
    if (_trippedPollCircuitBreakers.contains(pollKey)) {
      return NetworkResult.failure(
        NetworkError(
          type: NetworkErrorType.rateLimited,
          message: 'Polling circuit breaker tripped for $pollKey due to repeated unchanged status',
          endpoint: pollKey,
          isRetryable: false,
        ),
      );
    }

    final result = await executeRequest<T>(
      action: fetchStatus,
      endpoint: 'poll://$pollKey',
    );

    if (result.isSuccess && result.data != null) {
      final data = result.data as T;
      final changed = hasChanged(data);

      if (!changed) {
        final currentCount = (_consecutiveUnchangedPolls[pollKey] ?? 0) + 1;
        _consecutiveUnchangedPolls[pollKey] = currentCount;

        if (currentCount >= maxConsecutiveUnchanged) {
          _trippedPollCircuitBreakers.add(pollKey);
          AppLogger.warn(_tag, 'Polling loop prevented: circuit breaker tripped for $pollKey after $currentCount unchanged polls');
        }
      } else {
        _consecutiveUnchangedPolls[pollKey] = 0;
        _lastPollValues[pollKey] = data;
      }
    }

    return result;
  }

  void resetPollCircuitBreaker(String pollKey) {
    _consecutiveUnchangedPolls.remove(pollKey);
    _trippedPollCircuitBreakers.remove(pollKey);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-011: Mutex-protected token refresh and session renewal
  // ───────────────────────────────────────────────────────────────────────────
  Future<String> refreshTokenMutex({
    required Future<String> Function() refreshAction,
  }) async {
    // If a refresh is already in flight, all waiting requests await the same operation
    if (_tokenRefreshCompleter != null && !_tokenRefreshCompleter!.isCompleted) {
      AppLogger.info(_tag, 'Awaiting in-flight token refresh stampede');
      return _tokenRefreshCompleter!.future;
    }

    final completer = Completer<String>();
    _tokenRefreshCompleter = completer;

    try {
      final newToken = await refreshAction();
      completer.complete(newToken);
      return newToken;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _tokenRefreshCompleter = null;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-014: Platform bridge integration reliability guard
  // ───────────────────────────────────────────────────────────────────────────
  Future<T?> invokePlatformBridge<T>({
    required MethodChannel channel,
    required String method,
    dynamic arguments,
    Duration timeout = const Duration(seconds: 5),
    T? fallback,
  }) async {
    try {
      final result = await channel.invokeMethod<T>(method, arguments).timeout(timeout);
      return result ?? fallback;
    } on MissingPluginException catch (e) {
      AppLogger.warn(_tag, 'Platform bridge plugin missing for $method: $e');
      return fallback;
    } on PlatformException catch (e) {
      AppLogger.error(_tag, 'Platform bridge call failed: ${e.code} - ${e.message}', e);
      return fallback;
    } catch (e) {
      AppLogger.error(_tag, 'Unexpected platform bridge error during $method', e);
      return fallback;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-018: Fallback content registry
  // ───────────────────────────────────────────────────────────────────────────
  void registerFallback<T>(String endpointOrKey, T fallback) {
    _fallbackRegistry[endpointOrKey] = fallback;
  }

  T? getFallback<T>(String endpointOrKey) {
    final entry = _fallbackRegistry[endpointOrKey];
    if (entry is T) return entry;
    return null;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-019: Background sync payload ordering and conflict resolution
  // ───────────────────────────────────────────────────────────────────────────
  List<SyncPayloadItem> orderSyncPayloads(List<SyncPayloadItem> items) {
    final sorted = List<SyncPayloadItem>.from(items);
    sorted.sort((a, b) {
      // Sort first by priority index (critical -> high -> normal -> background)
      final priorityComparison = a.priority.index.compareTo(b.priority.index);
      if (priorityComparison != 0) return priorityComparison;
      // Then by timestamp ascending
      return a.timestamp.compareTo(b.timestamp);
    });
    return sorted;
  }

  SyncPayloadItem resolveConflict({
    required SyncPayloadItem clientItem,
    required SyncPayloadItem serverItem,
    ConflictResolutionStrategy strategy = ConflictResolutionStrategy.timestampWins,
    Map<String, dynamic> Function(SyncPayloadItem client, SyncPayloadItem server)? customMerge,
  }) {
    switch (strategy) {
      case ConflictResolutionStrategy.clientWins:
        return clientItem;
      case ConflictResolutionStrategy.serverWins:
        return serverItem;
      case ConflictResolutionStrategy.timestampWins:
        return clientItem.timestamp.isAfter(serverItem.timestamp) ? clientItem : serverItem;
      case ConflictResolutionStrategy.mergeCustom:
        if (customMerge != null) {
          final mergedData = customMerge(clientItem, serverItem);
          return clientItem.copyWith(
            data: mergedData,
            timestamp: DateTime.now(),
            version: max(clientItem.version, serverItem.version) + 1,
          );
        }
        return clientItem;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-020: Clean up unused / dead network paths & deprecation routing
  // ───────────────────────────────────────────────────────────────────────────
  void registerDeprecatedEndpoint(String oldEndpoint, {required String newEndpoint}) {
    _deprecatedEndpointRedirects[oldEndpoint] = newEndpoint;
  }

  String resolveEndpoint(String endpoint) {
    if (_deprecatedEndpointRedirects.containsKey(endpoint)) {
      final target = _deprecatedEndpointRedirects[endpoint]!;
      _deprecatedAccessedEndpoints.add(endpoint);
      AppLogger.warn(_tag, 'Route $endpoint is deprecated! Redirected to $target');
      return target;
    }
    return endpoint;
  }

  bool wasDeprecatedEndpointAccessed(String endpoint) {
    return _deprecatedAccessedEndpoints.contains(endpoint);
  }

  void cleanupStaleSyncSessions({Duration maxAge = const Duration(minutes: 30)}) {
    _activeSyncJobLocks.clear();
    _inflightSyncTasks.clear();
    AppLogger.info(_tag, 'Stale sync sessions cleaned up');
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NET-010: Logging & redaction
  // ───────────────────────────────────────────────────────────────────────────
  Map<String, String> redactHeaders(Map<String, String> headers) {
    final sanitized = <String, String>{};
    final sensitiveKeys = {'authorization', 'cookie', 'x-api-key', 'token', 'secret'};

    for (final entry in headers.entries) {
      if (sensitiveKeys.contains(entry.key.toLowerCase())) {
        sanitized[entry.key] = '[REDACTED]';
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  void _recordLog(NetworkLogEntry entry) {
    if (_networkLogs.length >= _maxLogs) {
      _networkLogs.removeAt(0);
    }
    _networkLogs.add(entry);
  }
}

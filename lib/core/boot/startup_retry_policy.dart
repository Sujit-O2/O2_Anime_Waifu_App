import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Timeout and exponential retry policy for remote and plugin startup dependencies (BOOT-005).
class StartupRetryPolicy {
  final Duration timeout;
  final int maxRetries;
  final Duration initialBackoff;
  final double backoffMultiplier;
  final String? serviceName;

  const StartupRetryPolicy({
    this.serviceName,
    this.timeout = const Duration(seconds: 4),
    this.maxRetries = 2,
    Duration? initialBackoff,
    Duration? initialDelay,
    this.backoffMultiplier = 1.5,
  }) : initialBackoff = initialDelay ?? initialBackoff ?? const Duration(milliseconds: 300);

  /// Executes with retry policy, timeout enforcement, and optional fallback.
  Future<T> execute<T>({
    Future<T> Function()? action,
    Future<T> Function()? task,
    Future<T> Function()? fallback,
    String? serviceName,
  }) async {
    final effectiveTask = action ?? task;
    if (effectiveTask == null) throw ArgumentError('action or task must be provided');
    return _executeInternal(
      name: serviceName ?? this.serviceName ?? 'unnamed_service',
      task: effectiveTask,
      fallback: fallback,
    );
  }

  /// Positional variant for backwards compatibility.
  Future<T> executeTask<T>(String serviceName, Future<T> Function() task) async {
    return _executeInternal(name: serviceName, task: task);
  }

  Future<T> _executeInternal<T>({
    required String name,
    required Future<T> Function() task,
    Future<T> Function()? fallback,
  }) async {
    int attempts = 0;
    Duration currentBackoff = initialBackoff;

    while (true) {
      attempts++;
      try {
        return await task().timeout(
          timeout,
          onTimeout: () => throw TimeoutException('Service "$name" timed out after $timeout'),
        );
      } catch (e, st) {
        if (attempts > maxRetries) {
          AppLogger.error('StartupRetryPolicy', 'Service "$name" exhausted all $maxRetries retries', e, st);
          if (fallback != null) {
            AppLogger.info('StartupRetryPolicy', 'Invoking fallback for service "$name"');
            return await fallback();
          }
          rethrow;
        }

        AppLogger.warn('StartupRetryPolicy', 'Service "$name" attempt $attempts failed ($e). Retrying in ${currentBackoff.inMilliseconds}ms');
        await Future.delayed(currentBackoff);
        currentBackoff = Duration(milliseconds: (currentBackoff.inMilliseconds * backoffMultiplier).round());
      }
    }
  }
}

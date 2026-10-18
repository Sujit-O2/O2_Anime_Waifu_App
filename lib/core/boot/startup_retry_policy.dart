import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Timeout and exponential retry policy for remote and plugin startup dependencies (BOOT-005).
class StartupRetryPolicy {
  final Duration timeout;
  final int maxRetries;
  final Duration initialBackoff;
  final double backoffMultiplier;

  const StartupRetryPolicy({
    this.timeout = const Duration(seconds: 4),
    this.maxRetries = 2,
    this.initialBackoff = const Duration(milliseconds: 300),
    this.backoffMultiplier = 1.5,
  });

  /// Executes [task] with retry policy and timeout enforcement.
  Future<T> execute<T>(String serviceName, Future<T> Function() task) async {
    int attempts = 0;
    Duration currentBackoff = initialBackoff;

    while (true) {
      attempts++;
      try {
        return await task().timeout(
          timeout,
          onTimeout: () => throw TimeoutException('Service "$serviceName" timed out after $timeout'),
        );
      } catch (e, st) {
        if (attempts > maxRetries) {
          AppLogger.error('StartupRetryPolicy', 'Service "$serviceName" exhausted all $maxRetries retries', e, st);
          rethrow;
        }

        AppLogger.warn('StartupRetryPolicy', 'Service "$serviceName" attempt $attempts failed ($e). Retrying in ${currentBackoff.inMilliseconds}ms');
        await Future.delayed(currentBackoff);
        currentBackoff = Duration(milliseconds: (currentBackoff.inMilliseconds * backoffMultiplier).round());
      }
    }
  }
}

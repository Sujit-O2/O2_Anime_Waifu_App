/// AL19 + AL20 + AL41 — Safe fire-and-forget and service-call wrappers.
///
/// * [safeUnawaited] (AL19): every `unawaited` fire-and-forget future must
///   route errors to [AppLogger]/Crashlytics instead of becoming an
///   unhandled async exception. Always captures [StackTrace] (AL41).
/// * [safeServiceCall] (AL20): wraps `SomeService.instance.foo()` calls with
///   try/catch + StackTrace so one failing service never crashes boot.
/// * [runGuarded] (AL41): sync/async guard returning a fallback value.
library;

import 'dart:async' show FutureOr, unawaited;

import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Fire-and-forget [future] with guaranteed error reporting (AL19).
///
/// Never use raw `unawaited(...)` for futures that can throw — route them
/// here so failures land in [ErrorHandler]/Crashlytics with a [StackTrace]
/// (AL41) instead of surfacing as unhandled async errors.
void safeUnawaited(
  Future<void> Function() future, {
  String context = 'FireAndForget',
}) {
  Future<void> task() async {
    try {
      await future();
    } catch (e, st) {
      ErrorHandler.report(e, st);
      AppLogger.warn(context, 'Background task failed: $e', e, st);
    }
  }

  unawaited(task());
}

/// Wraps a `Service.instance` call with try/catch + StackTrace (AL20).
///
/// Returns [fallback] on failure after reporting through [ErrorHandler].
/// Use for every non-critical `XService.instance.foo()` call, especially
/// during bootstrap where one bad service must not abort startup.
Future<T> safeServiceCall<T>(
  Future<T> Function() call, {
  required T fallback,
  String context = 'Service',
}) async {
  try {
    return await call();
  } catch (e, st) {
    ErrorHandler.report(e, st);
    AppLogger.warn(context, 'Service call failed, using fallback: $e', e, st);
    return fallback;
  }
}

/// Runs [body] guarded; returns [fallback] when it throws (AL41).
///
/// Both sync and async bodies are supported. The [StackTrace] is always
/// captured and reported — never write `catch (e, stackTrace)` without `, st`.
FutureOr<T> runGuarded<T>(
  FutureOr<T> Function() body, {
  required T fallback,
  String context = 'Guarded',
}) async {
  try {
    return await body();
  } catch (e, st) {
    ErrorHandler.report(e, st);
    AppLogger.warn(context, 'Guarded block failed: $e', e, st);
    return fallback;
  }
}

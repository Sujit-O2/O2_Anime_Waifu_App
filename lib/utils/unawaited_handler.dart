// lib/utils/unawaited_handler.dart
// AL19 — Safe fire-and-forget wrapper that logs errors instead of silently
//          discarding them.
//
// Replace bare `unawaited(someCall())` with `safeUnawaited(someCall(), context: 'tag')`
// to ensure errors surface in AppLogger and Crashlytics.

import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'SafeUnawaited';

/// Fires [future] without awaiting it, capturing any errors to [AppLogger].
///
/// [context] is a human-readable label for the log entry.
/// [onError] is an optional custom error handler called in addition to logging.
///
/// Usage:
/// ```dart
/// safeUnawaited(
///   myService.syncNow(),
///   context: 'ChatProvider.syncNow',
/// );
/// ```
void safeUnawaited<T>(
  Future<T> future, {
  required String context,
  void Function(Object error, StackTrace st)? onError,
}) {
  unawaited(
    future.then<void>(
      (_) {},
      onError: (Object error, StackTrace st) {
        AppLogger.error(_tag, 'Unhandled error in [$context]', error, st);
        onError?.call(error, st);
      },
    ),
  );
}

/// Convenience overload — fires a callback that returns a Future.
///
/// ```dart
/// safeUnawaitedFn(() => myService.syncNow(), context: 'sync');
/// ```
void safeUnawaitedFn<T>(
  Future<T> Function() fn, {
  required String context,
  void Function(Object error, StackTrace st)? onError,
}) {
  safeUnawaited(fn(), context: context, onError: onError);
}

/// Extension on [Future<void>] for a fluent API.
///
/// ```dart
/// myService.syncNow().ignoreErrors(context: 'sync');
/// ```
extension SafeUnawaitedExtension<T> on Future<T> {
  void ignoreErrors({required String context}) {
    safeUnawaited(this, context: context);
  }
}

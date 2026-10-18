import 'package:flutter/foundation.dart';

import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/services/security/secure_log.dart';

/// Centralized app logger with tag-based filtering and log levels.
///
/// Every call is also recorded into [AppLog] so the in-app log viewer can show
/// the whole app's logs — including in release mode (where the console is
/// normally silent).
///
/// Usage:
///   AppLogger.debug('Tag', 'message');
///   AppLogger.info('Tag', 'message');
///   AppLogger.warn('Tag', 'message');
///   AppLogger.error('Tag', 'message', error, stackTrace);
class AppLogger {
  const AppLogger();

  /// Empty log method (Epic C114).
  static void log([dynamic message]) {}

  static bool _verbose = kDebugMode;
  static final Set<String> _mutedTags = <String>{};

  static String _categoryForTag(String tag) {
    final normalized = tag.toLowerCase();
    if (normalized.contains('bootstrap') || normalized == 'main') {
      return DiagnosticCategory.startup.name;
    }
    if (normalized.contains('navigation') || normalized.contains('route')) {
      return DiagnosticCategory.navigation.name;
    }
    if (normalized.contains('network') ||
        normalized.contains('http') ||
        normalized == 'api') {
      return DiagnosticCategory.network.name;
    }
    if (normalized.contains('storage') ||
        normalized.contains('database') ||
        normalized.contains('cache') ||
        normalized.contains('repository')) {
      return DiagnosticCategory.storage.name;
    }
    if (normalized.contains('security') || normalized.contains('privacy')) {
      return DiagnosticCategory.security.name;
    }
    if (normalized.contains('performance') || normalized.contains('latency')) {
      return DiagnosticCategory.performance.name;
    }
    if (normalized.contains('crash') || normalized.contains('error')) {
      return DiagnosticCategory.telemetry.name;
    }
    return DiagnosticCategory.feature.name;
  }

  /// Enable/disable verbose (debug) output at runtime.
  static void setVerbose(bool value) => _verbose = value;

  /// Mute all output from a specific tag.
  static void muteTag(String tag) => _mutedTags.add(tag);

  /// Unmute a previously muted tag.
  static void unmuteTag(String tag) => _mutedTags.remove(tag);

  static void debug(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = SecureLog.redact(message);
    final errStr = error != null ? SecureLog.redact('$error') : null;
    final full = [clean, ?errStr].join(' | ');
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(
        LogLevel.debug,
        tag,
        full,
        category: _categoryForTag(tag),
      );
    }
    if (!_verbose || _mutedTags.contains(tag)) return;
    debugPrint('[$tag] $full');
    if (stackTrace != null) debugPrint('[$tag] $stackTrace');
  }

  static void info(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = SecureLog.redact(message);
    final errStr = error != null ? SecureLog.redact('$error') : null;
    final full = [clean, ?errStr].join(' | ');
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(
        LogLevel.info,
        tag,
        full,
        category: _categoryForTag(tag),
      );
    }
    if (!kDebugMode || _mutedTags.contains(tag)) return;
    debugPrint('[$tag] $full');
    if (stackTrace != null) debugPrint('[$tag] $stackTrace');
  }

  static void warn(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = SecureLog.redact(message);
    final errStr = error != null ? SecureLog.redact('$error') : null;
    final full = [clean, ?errStr].join(' | ');
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(
        LogLevel.warn,
        tag,
        full,
        category: _categoryForTag(tag),
      );
    }
    if (!kDebugMode || _mutedTags.contains(tag)) return;
    debugPrint('[$tag] WARN: $full');
    if (stackTrace != null) debugPrint('[$tag] $stackTrace');
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = SecureLog.redact(message);
    final cleanErr = error != null ? SecureLog.redact('$error') : null;
    final full = [clean, ?cleanErr].join(' | ');
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(
        LogLevel.error,
        tag,
        stackTrace != null ? '$full\n$stackTrace' : full,
        category: _categoryForTag(tag),
        eventName: 'error',
        fields: <String, Object?>{
          if (error != null) 'errorType': error.runtimeType.toString(),
        },
      );
    }
    if (_mutedTags.contains(tag)) return;
    if (kDebugMode) {
      debugPrint(
        '[$tag] ERROR: $clean${cleanErr != null ? ' | $cleanErr' : ''}',
      );
      if (stackTrace != null) debugPrint('[$tag] $stackTrace');
    }
  }

  /// Records a structured event without placing user content in event fields.
  static void event({
    required String category,
    required String name,
    LogLevel level = LogLevel.info,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    AppLog.instance.record(
      level,
      category,
      name,
      category: category,
      eventName: name,
      fields: fields,
    );
  }

  /// Measures an asynchronous operation, records its outcome and duration,
  /// and propagates the original exception unchanged.
  static Future<T> measure<T>({
    required String category,
    required String operation,
    required Future<T> Function() action,
    Duration budget = const Duration(seconds: 1),
    bool Function(Object error)? isCancellation,
  }) => AppLog.instance.measure<T>(
    category: category,
    operation: operation,
    action: action,
    budget: budget,
    isCancellation: isCancellation,
  );
}

/// Extension providing instance method access on [AppLogger].
extension AppLoggerExt on AppLogger {
  /// Empty log method (Epic C114).
  void log([dynamic message]) => AppLogger.log(message);
}

/// Top-level helper function for logging (Epic C114).
void log([dynamic message]) => AppLogger.log(message);

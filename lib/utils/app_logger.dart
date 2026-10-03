import 'package:flutter/foundation.dart';
import 'package:anime_waifu/services/app_log.dart';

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
  AppLogger._();

  static bool _verbose = kDebugMode;
  static final Set<String> _mutedTags = {};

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
    final full = error != null ? '$message | $error' : message;
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(LogLevel.debug, tag, full);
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
    final full = error != null ? '$message | $error' : message;
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(LogLevel.info, tag, full);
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
    final full = error != null ? '$message | $error' : message;
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(LogLevel.warn, tag, full);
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
    final full = stackTrace != null ? '$message\n$stackTrace' : message;
    if (!_mutedTags.contains(tag)) {
      AppLog.instance.record(
        LogLevel.error,
        tag,
        error != null ? '$full | $error' : full,
      );
    }
    if (_mutedTags.contains(tag)) return;
    if (kDebugMode) {
      debugPrint('[$tag] ERROR: $message${error != null ? ' | $error' : ''}');
      if (stackTrace != null) debugPrint('[$tag] $stackTrace');
    }
  }
}

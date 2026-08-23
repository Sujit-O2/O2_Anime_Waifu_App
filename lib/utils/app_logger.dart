import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Centralized app logger with tag-based filtering and log levels.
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

  static void debug(String tag, String message) {
    if (!_verbose) return;
    if (_mutedTags.contains(tag)) return;
    debugPrint('[$tag] $message');
  }

  static void info(String tag, String message) {
    if (!kDebugMode) return;
    if (_mutedTags.contains(tag)) return;
    debugPrint('[$tag] $message');
  }

  static void warn(String tag, String message) {
    if (!kDebugMode) return;
    if (_mutedTags.contains(tag)) return;
    debugPrint('[$tag] WARN: $message');
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    if (_mutedTags.contains(tag)) return;
    if (kDebugMode) {
      debugPrint('[$tag] ERROR: $message${error != null ? ' | $error' : ''}');
      if (stackTrace != null) {
        debugPrint('[$tag] $stackTrace');
      }
    }
  }
}

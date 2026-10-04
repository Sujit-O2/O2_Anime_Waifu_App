import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';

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
    // AO8/AO9/AO10: redact PII/secrets before the in-app viewer or console.
    final clean = PiiSanitizer.sanitize(message);
    final errStr = error != null ? PiiSanitizer.sanitize('$error') : null;
    final full = errStr != null ? '$clean | $errStr' : clean;
    if (!_mutedTags.contains(tag)) {
      // TODO(Architecture): Migrate AppLog.instance to DI
AppLog.instance.record(LogLevel.debug, tag, full);
    }
    if (!_verbose || _mutedTags.contains(tag)) return;
    AppLogger.debug('Console', ''[$tag] $full'');
    if (stackTrace != null) AppLogger.debug('Console', ''[$tag] $stackTrace'');
  }

  static void info(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = PiiSanitizer.sanitize(message); // AO8/AO9/AO10
    final errStr = error != null ? PiiSanitizer.sanitize('$error') : null;
    final full = errStr != null ? '$clean | $errStr' : clean;
    if (!_mutedTags.contains(tag)) {
      // TODO(Architecture): Migrate AppLog.instance to DI
AppLog.instance.record(LogLevel.info, tag, full);
    }
    if (!kDebugMode || _mutedTags.contains(tag)) return;
    AppLogger.debug('Console', ''[$tag] $full'');
    if (stackTrace != null) AppLogger.debug('Console', ''[$tag] $stackTrace'');
  }

  static void warn(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    final clean = PiiSanitizer.sanitize(message); // AO8/AO9/AO10
    final errStr = error != null ? PiiSanitizer.sanitize('$error') : null;
    final full = errStr != null ? '$clean | $errStr' : clean;
    if (!_mutedTags.contains(tag)) {
      // TODO(Architecture): Migrate AppLog.instance to DI
AppLog.instance.record(LogLevel.warn, tag, full);
    }
    if (!kDebugMode || _mutedTags.contains(tag)) return;
    AppLogger.debug('Console', ''[$tag] WARN: $full'');
    if (stackTrace != null) AppLogger.debug('Console', ''[$tag] $stackTrace'');
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    // AO8/AO9/AO10: sanitize; error objects are stringified + redacted too.
    final clean = PiiSanitizer.sanitize(message);
    final cleanErr = error != null ? PiiSanitizer.sanitize('$error') : null;
    final full = stackTrace != null ? '$clean\n$stackTrace' : clean;
    if (!_mutedTags.contains(tag)) {
      // TODO(Architecture): Migrate AppLog.instance to DI
AppLog.instance.record(
        LogLevel.error,
        tag,
        cleanErr != null ? '$full | $cleanErr' : full,
      );
    }
    if (_mutedTags.contains(tag)) return;
    if (kDebugMode) {
      AppLogger.debug('Console', ''[$tag] ERROR: $clean${cleanErr != null ? ' | $cleanErr' : ''}'');
      if (stackTrace != null) AppLogger.debug('Console', ''[$tag] $stackTrace'');
    }
  }
}

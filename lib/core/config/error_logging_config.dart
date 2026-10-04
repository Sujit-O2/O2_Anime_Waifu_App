import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/core/app_bootstrapper.dart';

class ErrorLoggingConfig {
  static final Set<String> _reportedFatalFingerprints = {};
  static final Set<String> _reportedLayoutSignatures = {};

  static String _fatalFingerprint(Object error, StackTrace stack) {
    final String head = stack.toString().split('\n').take(3).join('|');
    final String message = '$error';
    final String shortMessage =
        message.length > 500 ? message.substring(0, 500) : message;
    return '${error.runtimeType}|$shortMessage|$head';
  }

  static bool _markFatalReportedOnce(Object error, StackTrace stack) {
    final String key = _fatalFingerprint(error, stack);
    if (_reportedFatalFingerprints.contains(key)) return false;
    if (_reportedFatalFingerprints.length > 200) {
      _reportedFatalFingerprints.clear();
    }
    _reportedFatalFingerprints.add(key);
    return true;
  }

  static void reportFatalOnce(Object error, StackTrace stack, String source) {
    if (!_markFatalReportedOnce(error, stack)) return;
    _recordFatalToCrashlytics(error, stack, source);
  }

  static void _recordFatalToCrashlytics(
    Object error,
    StackTrace stack,
    String source,
  ) {
    AppLogger.error(source, '$error', error, stack);
    unawaited(
      FirebaseCrashlytics.instance
          .recordError(error, stack, reason: '[$source] $error', fatal: true)
          .then<void>(
            (_) {},
            onError: (Object e, StackTrace s) =>
                AppLogger.warn('Crashlytics', 'recordError failed: $e', e, s),
          ),
    );
  }

  static void installDedupedPlatformErrorHandler() {
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      final bool firstReport = _markFatalReportedOnce(error, stack);
      if (firstReport) {
        ErrorHandler.report(error, stack);
        _recordFatalToCrashlytics(error, stack, 'PlatformDispatcher');
      }
      return true;
    };
  }

  static bool _isLayoutError(FlutterErrorDetails details) {
    final String signature = details.exceptionAsString().split('\n').first;
    return details.library == 'rendering library' ||
        details.library == 'widgets library' ||
        signature.contains('opacity') ||
        signature.contains('overflow');
  }

  static void installCentralizedLayoutErrorHandler() {
    final previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (_isLayoutError(details)) {
        final String signature =
            details.exceptionAsString().split('\n').first;
        if (_reportedLayoutSignatures.add(signature)) {
          if (_reportedLayoutSignatures.length > 200) {
            _reportedLayoutSignatures
              ..clear()
              ..add(signature);
          }
          ErrorHandler.report(details.exception, details.stack);
        }
      }
      previous?.call(details);
    };
  }

  static void configure() {
    AppBootstrapper.disableRuntimeLogs();
    installDedupedPlatformErrorHandler();
    if (kDebugMode) {
      installCentralizedLayoutErrorHandler();
    }
  }
}

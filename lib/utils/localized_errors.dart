// lib/utils/localized_errors.dart
// AH5 — Maps exception types to localized error messages.
//
// Use in catch blocks and error snackbars to show user-friendly, translated
// messages instead of raw exception strings.

import 'package:flutter/material.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/utils/app_logger.dart';

const String _tag = 'LocalizedErrors';

/// Maps [Exception]/[Error] objects to user-facing localized strings.
///
/// Usage (in a catch block):
/// ```dart
/// } catch (e, st) {
///   AppLogger.error('MyWidget', 'Operation failed', e, st);
///   if (mounted) {
///     LocalizedErrors.showSnackBar(context, e);
///   }
/// }
/// ```
abstract class LocalizedErrors {
  LocalizedErrors._();

  /// Returns a user-friendly error message for [error].
  ///
  /// Falls back to a generic "Something went wrong" message for unknown types.
  static String getMessage(Object? error) {
    if (error == null) return 'An unexpected error occurred.';

    if (error is NetworkException) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (error is TimeoutException) {
      return 'The request timed out. Please try again.';
    }
    if (error is AppException) {
      return error.message.isNotEmpty
          ? error.message
          : 'An application error occurred.';
    }
    if (error is FormatException) {
      return 'Received unexpected data format.';
    }

    // Log unknown types so we can handle them later.
    AppLogger.warn(_tag, 'Unhandled error type: ${error.runtimeType}');
    return 'Something went wrong. Please try again.';
  }

  /// Shows a [SnackBar] with a localized error message for [error].
  ///
  /// The snackbar includes a "Retry" action if [onRetry] is provided.
  static void showSnackBar(
    BuildContext context,
    Object? error, {
    VoidCallback? onRetry,
    Duration duration = const Duration(seconds: 4),
  }) {
    if (!context.mounted) return;
    final message = getMessage(error);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        behavior: SnackBarBehavior.floating,
        action: onRetry != null
            ? SnackBarAction(label: 'Retry', onPressed: onRetry)
            : null,
      ),
    );
  }

  /// Shows a localized error [Dialog] for [error].
  static Future<void> showDialog(
    BuildContext context,
    Object? error, {
    String? title,
    VoidCallback? onRetry,
  }) {
    return showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title ?? 'Error'),
        content: Text(getMessage(error)),
        actions: [
          if (onRetry != null)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onRetry();
              },
              child: const Text('Retry'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

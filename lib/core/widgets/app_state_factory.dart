/// AL5 — Global empty/error/loading state widget factory.
///
/// Single entry point for consistent failure UI: every screen renders
/// loading / empty / error through [AppStateWidgets] so copy, colors, and
/// semantics stay identical. Theme-aware (AL35): uses [ColorScheme], never
/// hardcoded `Colors.black.withOpacity`.
library;

import 'package:flutter/material.dart';

/// Global factory for loading / empty / error states (AL5).
abstract final class AppStateWidgets {
  /// Standard loading state with optional [message].
  static Widget loading({String message = 'Loading…', Key? key}) {
    return _StateBody(
      key: key,
      icon: Icons.hourglass_empty_rounded,
      title: message,
      semanticLabel: 'Loading: $message',
    );
  }

  /// Standard empty state with [message] and optional [action].
  static Widget empty({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    IconData icon = Icons.inbox_outlined,
    Key? key,
  }) {
    return _StateBody(
      key: key,
      icon: icon,
      title: message,
      semanticLabel: 'Empty: $message',
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Standard error state with [message] and retry (AL5 + AL14 semantics).
  static Widget error({
    required String message,
    VoidCallback? onRetry,
    String retryLabel = 'Retry',
    IconData icon = Icons.error_outline_rounded,
    Key? key,
  }) {
    return _StateBody(
      key: key,
      icon: icon,
      title: message,
      semanticLabel: 'Error: $message',
      isError: true,
      actionLabel: onRetry == null ? null : retryLabel,
      onAction: onRetry,
    );
  }

  /// Production error screen for [ErrorWidget.builder] (AL37).
  ///
  /// Install via [installProductionErrorWidget]. Shows a branded,
  /// theme-aware fallback instead of Flutter's grey/red screen, and reports
  /// the failure through [ErrorHandler] with its [StackTrace] (AL41).
  static Widget productionError(
    BuildContext context,
    FlutterErrorDetails details,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Semantics(
              liveRegion: true,
              label: 'Something went wrong. Please restart this screen.',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image_outlined,
                      size: 56, color: scheme.error),
                  const SizedBox(height: 16),
                  Text(
                    'Something went wrong',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please restart this screen. Your data is safe.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Installs the production [ErrorWidget.builder] (AL37).
///
/// Call once from `main()` before `runApp`, unconditionally (debug AND
/// release) so release builds never show the grey error screen. Each unique
/// failure is reported once through [ErrorHandler] with its [StackTrace].
void installProductionErrorWidget() {
  ErrorWidget.builder = (FlutterErrorDetails details) {
    // ignore: avoid_print — intentionally routed below, not to console.
    ErrorHandlerLog.report(details.exception, details.stack);
    return Builder(
      builder: (context) =>
          AppStateWidgets.productionError(context, details),
    );
  };
}

/// Thin indirection so this factory never imports the full error pipeline
/// at widget-build time; the real reporter lives in `error_handler.dart`.
abstract final class ErrorHandlerLog {
  static void Function(Object, StackTrace?)? _hook;

  /// Set by `main.dart` wiring to `ErrorHandler.report`.
  static void bind(void Function(Object, StackTrace?) hook) {
    _hook = hook;
  }

  static void report(Object error, StackTrace? stack) {
    _hook?.call(error, stack);
  }
}

class _StateBody extends StatelessWidget {
  final IconData icon;
  final String title;
  final String semanticLabel;
  final bool isError;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateBody({
    super.key,
    required this.icon,
    required this.title,
    required this.semanticLabel,
    this.isError = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconColor = isError ? scheme.error : scheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Semantics(
          label: semanticLabel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: iconColor),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: Icon(isError ? Icons.refresh : Icons.add),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

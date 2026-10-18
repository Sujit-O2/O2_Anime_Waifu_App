import 'package:flutter/material.dart';

/// Retains actionable diagnostic context after startup errors or recovery (BOOT-009).
class StartupDiagnosticContext {
  final String serviceId;
  final Object error;
  final String? stackTrace;
  final DateTime timestamp;
  final String phase;
  final List<String> breadcrumbs;
  final Map<String, dynamic> metadata;

  StartupDiagnosticContext({
    required this.serviceId,
    required this.error,
    this.stackTrace,
    DateTime? timestamp,
    this.phase = 'startup',
    this.breadcrumbs = const [],
    this.metadata = const {},
  }) : timestamp = timestamp ?? DateTime.now();

  String get failedService => serviceId;

  Map<String, dynamic> toJson() => {
    'serviceId': serviceId,
    'failedService': failedService,
    'error': error.toString(),
    'phase': phase,
    'timestamp': timestamp.toIso8601String(),
    'breadcrumbs': breadcrumbs,
    'metadata': metadata,
  };
}

/// Fallback and recovery coordinator when a required startup dependency cannot initialize (BOOT-002, BOOT-009).
class StartupRecoveryCoordinator {
  static final StartupRecoveryCoordinator instance = StartupRecoveryCoordinator();

  final List<StartupDiagnosticContext> _failures = [];

  bool get hasFailure => _failures.isNotEmpty;
  StartupDiagnosticContext? get primaryFailure => _failures.isNotEmpty ? _failures.first : null;
  List<StartupDiagnosticContext> get allFailures => List.unmodifiable(_failures);

  void recordFailure(StartupDiagnosticContext context) {
    _failures.add(context);
  }

  void reset() {
    _failures.clear();
  }
}

/// Alias for backwards compatibility.
typedef StartupRecoveryManager = StartupRecoveryCoordinator;

/// A recoverable user-facing error UI shown when a required startup dependency fails (BOOT-002).
class StartupRecoveryScreen extends StatelessWidget {
  final StartupDiagnosticContext? diagnostic;
  final StartupDiagnosticContext? contextInfo;
  final VoidCallback onRetry;
  final VoidCallback? onSafeMode;

  const StartupRecoveryScreen({
    super.key,
    this.diagnostic,
    this.contextInfo,
    required this.onRetry,
    this.onSafeMode,
  });

  StartupDiagnosticContext get info => diagnostic ?? contextInfo ?? StartupDiagnosticContext(
    serviceId: 'unknown',
    error: 'An unknown startup error occurred',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Startup Recovery'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Initialization Failed',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Required service "${info.serviceId}" failed during ${info.phase}:',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  info.error.toString(),
                  style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry Startup'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
              if (onSafeMode != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onSafeMode,
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text('Launch in Safe Mode'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

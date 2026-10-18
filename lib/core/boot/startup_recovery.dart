import 'package:flutter/material.dart';

/// Retains actionable diagnostic context after startup errors or recovery (BOOT-009).
class StartupDiagnosticContext {
  final String failedService;
  final Object error;
  final StackTrace? stackTrace;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  StartupDiagnosticContext({
    required this.failedService,
    required this.error,
    this.stackTrace,
    DateTime? timestamp,
    this.metadata = const {},
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'failedService': failedService,
    'error': error.toString(),
    'timestamp': timestamp.toIso8601String(),
    'metadata': metadata,
  };
}

/// Fallback and recovery manager when a required startup dependency cannot initialize (BOOT-002, BOOT-009).
class StartupRecoveryManager {
  StartupRecoveryManager._();
  static final StartupRecoveryManager instance = StartupRecoveryManager._();

  StartupDiagnosticContext? _lastError;
  StartupDiagnosticContext? get lastError => _lastError;

  void recordFailure(StartupDiagnosticContext context) {
    _lastError = context;
  }

  void clear() {
    _lastError = null;
  }
}

/// A recoverable user-facing error UI shown when a required startup dependency fails (BOOT-002).
class StartupRecoveryScreen extends StatelessWidget {
  final StartupDiagnosticContext contextInfo;
  final VoidCallback onRetry;
  final VoidCallback onSafeMode;

  const StartupRecoveryScreen({
    super.key,
    required this.contextInfo,
    required this.onRetry,
    required this.onSafeMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0F0B1E),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 64,
                  color: Color(0xFFFF5252),
                ),
                const SizedBox(height: 24),
                Text(
                  'Initialization Notice',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'The service "${contextInfo.failedService}" encountered an issue during startup. You can retry or proceed in Safe Mode.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry Startup'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onSafeMode,
                  icon: const Icon(Icons.shield_outlined),
                  label: const Text('Start in Safe Mode'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white24),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

/// A global error boundary that catches widget build errors and renders
/// a recovery screen instead of crashing the entire app.
class ErrorBoundary extends StatefulWidget {
  final Widget child;

  const ErrorBoundary({super.key, required this.child});

  @override
  State<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<ErrorBoundary> {
  Object? _error;
  StackTrace? _stackTrace;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  // Save the previous handler so we can chain to it and restore on dispose.
  void Function(FlutterErrorDetails)? _previousHandler;

  @override
  void initState() {
    super.initState();
    _previousHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      _previousHandler?.call(details);
      if (!kDebugMode) {
        AppLogger.debug('Auto', '[ErrorBoundary] Widget build error (isolated): ${details.exceptionAsString()}');
      }
    };
  }

  /// Escalate to the full-screen recovery UI on purpose (e.g. from a caught
  /// exception in app-init code). Widget build errors intentionally do NOT
  /// call this — they stay isolated to their own subtree.
  void reportError(Object error, [StackTrace? stack]) {
    if (mounted) {
      setState(() {
        _error = error;
        _stackTrace = stack;
      });
    }
  }

  @override
  void dispose() {
    // Restore the previous handler so we don't break other error handling.
    FlutterError.onError = _previousHandler;
    super.dispose();
  }

  void _reset() async {
    if (_retryCount >= _maxRetries) {
      // Auto-recovery: add delay to prevent rapid error loops
      await Future.delayed(const Duration(milliseconds: 500));
      _retryCount = 0;
      _error = null;
      _stackTrace = null;
      if (mounted) setState(() {});
      return;
    }
    _retryCount++;
    setState(() {
      _error = null;
      _stackTrace = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _ErrorRecoveryScreen(
        error: _error!,
        stackTrace: _stackTrace,
        onReset: _reset,
        retriesRemaining: _maxRetries - _retryCount,
      );
    }
    return widget.child;
  }
}

class _ErrorRecoveryScreen extends StatelessWidget {
  final Object error;
  final StackTrace? stackTrace;
  final VoidCallback onReset;
  final int retriesRemaining;

  const _ErrorRecoveryScreen({
    required this.error,
    this.stackTrace,
    required this.onReset,
    required this.retriesRemaining,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LauncherColors.surfaceDark, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'Error',
                    child: const Text('💔', style: TextStyle(fontSize: 64)),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Oops, something went wrong',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Don\'t worry ${WaifuProfiles.currentPetName}, even I stumble sometimes~',
                    style: GoogleFonts.outfit(
                      color: Colors.white54,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                    if (kDebugMode) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 150),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            '$error',
                            style: GoogleFonts.firaCode(
                              color: Colors.redAccent,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (retriesRemaining > 0)
                      Text(
                        '$retriesRemaining ${retriesRemaining == 1 ? 'attempt' : 'attempts'} remaining',
                        style: GoogleFonts.outfit(
                          color: Colors.white38,
                          fontSize: 11,
                        ),
                      )
                    else
                      Text(
                        'Auto-recovering...',
                        style: GoogleFonts.outfit(
                          color: Colors.white38,
                          fontSize: 11,
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (retriesRemaining > 0)
                      GestureDetector(
                        onTap: onReset,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [tokens.glowColor, tokens.tertiary],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Try Again ($retriesRemaining left)',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: onReset,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [tokens.glowColor, tokens.tertiary],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Auto-Recover',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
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

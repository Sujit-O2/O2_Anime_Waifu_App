import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
      // IMPORTANT: we deliberately do NOT take over the whole app when a
      // single widget throws during build. Escalating one bad subtree to a
      // full-screen recovery screen — which then rebuilds into the same throw —
      // produces an endless 💔 loop that takes down the entire launcher.
      //
      // Instead we just log it here. Flutter renders a compact inline
      // ErrorWidget (customised in main.dart) for ONLY the broken subtree, so
      // the rest of the UI keeps working. The full-screen recovery path below
      // is reserved for errors reported explicitly via reportError().
      if (kDebugMode) {
        debugPrint(
            '[ErrorBoundary] Widget build error (isolated): ${details.exceptionAsString()}');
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF08000F),
      ),
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF08000F), Color(0xFF1A0030)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('💔', style: TextStyle(fontSize: 64)),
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
                      'Don\'t worry darling, even I stumble sometimes~',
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
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF0057), Color(0xFFAA00FF)],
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
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF0057), Color(0xFFAA00FF)],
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
      ),
    );
  }
}

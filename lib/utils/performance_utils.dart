import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Cached text styles to avoid expensive GoogleFonts rebuilds
class AppTextStyles {
  // #265: lazily build each style on first read instead of eagerly
  // constructing every GoogleFonts instance at class-load time (which forced
  // the font engine to resolve all 15 variants before any were used).
  static TextStyle outfit12w500 = _lazy(12, FontWeight.w500);
  static TextStyle outfit12w600 = _lazy(12, FontWeight.w600);
  static TextStyle outfit12w700 = _lazy(12, FontWeight.w700);
  static TextStyle outfit13w600 = _lazy(13, FontWeight.w600);
  static TextStyle outfit14w400 = _lazy(14, FontWeight.w400);
  static TextStyle outfit14w600 = _lazy(14, FontWeight.w600);
  static TextStyle outfit14w800 = _lazy(14, FontWeight.w800);
  static TextStyle outfit16w600 = _lazy(16, FontWeight.w600);
  static TextStyle outfit16w800 = _lazy(16, FontWeight.w800);
  static TextStyle outfit18w700 = _lazy(18, FontWeight.w700);
  static TextStyle outfit20w900 = _lazy(20, FontWeight.w900);
  static TextStyle outfit22w900 = _lazy(22, FontWeight.w900);
  static TextStyle outfit52w800 = _lazy(52, FontWeight.w800, letterSpacing: -2);

  static TextStyle _lazy(
    double size,
    FontWeight weight, {
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.outfit(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );

  // Color variants
  static TextStyle outfit14White = GoogleFonts.outfit(
    color: Colors.white,
    fontSize: 14,
  );
  static TextStyle outfit12White70 = GoogleFonts.outfit(
    color: Colors.white70,
    fontSize: 12,
  );
  static TextStyle outfit12White54 = GoogleFonts.outfit(
    color: Colors.white54,
    fontSize: 12,
  );
  static TextStyle outfit16White600 = GoogleFonts.outfit(
    color: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  static TextStyle outfit18White700 = GoogleFonts.outfit(
    color: Colors.white,
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );
}

/// Performance monitoring helper
class PerformanceMonitor {
  static final Map<String, Stopwatch> _timers = {};
  static const int _maxTimers = 100;

  static void start(String label) {
    if (_timers.length >= _maxTimers) return;
    _timers[label] = Stopwatch()..start();
  }

  static void stop(String label) {
    final timer = _timers.remove(label);
    if (timer != null) {
      timer.stop();
      if (timer.elapsedMilliseconds > 16) {
        // Jank threshold (16ms for 60fps)
        AppLogger.warn(
          'Perf',
          'JANK: $label took ${timer.elapsedMilliseconds}ms',
        );
      }
    }
  }

  /// #283: clear all tracked timers (e.g. on app teardown or between tests)
  /// so the map can't grow unbounded across sessions.
  static void reset() => _timers.clear();
}

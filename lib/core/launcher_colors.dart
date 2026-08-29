// TODO(#295) Hardcoded colors — 100+ Color(0xFF...) instances scattered.
// This file centralizes launcher/O2 design tokens. New code MUST use
// LauncherColors (or AppColors alias) instead of inline `Color(0xFF...)`.
// Migration is incremental — grep for `Color(0x` and replace where feasible.
// See also o2_launcher_home.dart, now_card.dart, launcher_greeting_hero.dart.

import 'package:flutter/material.dart';

/// Centralized color tokens for O2 launcher / ZERO TWO OS.
///
/// All premium glass / neon / surface colors live here — single source of truth.
/// Prefer `LauncherColors.accent`, `LauncherColors.secondary`, etc. over
/// hard-coded `Color(0xFF...)` literals. Alias [AppColors] is provided for
/// cross-cutting usage outside launcher.
class LauncherColors {
  LauncherColors._();

  // ── Brand ────────────────────────────────────────────────────────────────
  static const Color accent = Color(0xFFFF2D6F);
  static const Color accentSoft = Color(0xFFFF6B9D);
  static const Color secondary = Color(0xFF8B5CF6);
  static const Color secondaryDeep = Color(0xFF6B21A8);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color gold = Color(0xFFF59E0B);
  static const Color orange = Color(0xFFFF8C00);
  static const Color green = Color(0xFF00E676);
  static const Color red = Color(0xFFEF4444);
  static const Color surface = Color(0xFF1A1025);
  static const Color surfaceDark = Color(0xFF08000F);
  static const Color surfaceLight = Color(0xFF2A1025);

  // ── Neutrals / glass helpers tied to design system ─────────────────────
  // Previously scattered as Colors.white.withValues(alpha: 0.xx) and
  // Colors.black.withValues(alpha: 0.xx) — now documented here. Prefer
  // LauncherColors.* helpers but keep white/black shorthands for glass.
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF); // 70% white
  static const Color darkSurface = Color(0xFF160B22); // avatar ring
  static const Color avatarFallback = Color(0xFF2A1440);
  static const Color chipGray = Color(0xFF6B7280); // late-night icon

  static Color glass(Color c) => c.withValues(alpha: 0.10);
  static Color glassStrong(Color c) => c.withValues(alpha: 0.20);
  static Color text(Color c) => c.withValues(alpha: 0.82);
  static Color textMuted(Color c) => c.withValues(alpha: 0.48);

  static const sectionText = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    // ignore: use_full_hex_values_for_flutter_colors
    color: Color(0x99FFFFFF),
  );

  static const sectionHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
    // ignore: use_full_hex_values_for_flutter_colors
    color: Color(0xB3FFFFFF),
  );

  static LinearGradient accentGradient = const LinearGradient(
    colors: [accent, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.white.withValues(alpha: 0.05),
      Colors.white.withValues(alpha: 0.035),
    ],
  );

  static List<BoxShadow> glassShadow(Color accent, {double opacity = 0.07}) => [
    BoxShadow(
      color: accent.withValues(alpha: opacity),
      blurRadius: 18,
      spreadRadius: -10,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.30),
      blurRadius: 18,
      spreadRadius: -12,
      offset: const Offset(0, 10),
    ),
  ];
}

/// Backwards-compatible alias — prefer [LauncherColors] in launcher,
/// but [AppColors] is the cross-cutting entry point requested by #295.
typedef AppColors = LauncherColors;

import 'package:flutter/material.dart';

class LauncherColors {
  LauncherColors._();

  static const Color accent = Color(0xFFFF2D6F);
  static const Color accentSoft = Color(0xFFFF6B9D);
  static const Color secondary = Color(0xFF8B5CF6);
  static const Color secondaryDeep = Color(0xFF6B21A8);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color gold = Color(0xFFF59E0B);
  static const Color green = Color(0xFF00E676);
  static const Color red = Color(0xFFEF4444);
  static const Color surface = Color(0xFF1A1025);
  static const Color surfaceDark = Color(0xFF08000F);
  static const Color surfaceLight = Color(0xFF2A1025);

  static Color glass(Color c) => c.withValues(alpha: 0.08);
  static Color glassStrong(Color c) => c.withValues(alpha: 0.15);
  static Color text(Color c) => c.withValues(alpha: 0.7);
  static Color textMuted(Color c) => c.withValues(alpha: 0.3);

  static const sectionText = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.5,
    color: Color(0x4DFFFFFF),
  );

  static const sectionHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    color: Color(0x80FFFFFF),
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
      Colors.white.withValues(alpha: 0.02),
    ],
  );

  static List<BoxShadow> glassShadow(Color accent, {double opacity = 0.04}) => [
    BoxShadow(
      color: accent.withValues(alpha: opacity),
      blurRadius: 16,
      spreadRadius: -4,
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.2),
      blurRadius: 12,
      spreadRadius: -4,
    ),
  ];
}

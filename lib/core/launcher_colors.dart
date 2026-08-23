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

  static Color glass(Color c) => c.withValues(alpha: 0.10);
  static Color glassStrong(Color c) => c.withValues(alpha: 0.20);
  static Color text(Color c) => c.withValues(alpha: 0.82);
  static Color textMuted(Color c) => c.withValues(alpha: 0.48);

  static const sectionText = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: Color(0x99FFFFFF),
  );

  static const sectionHeader = TextStyle(
    fontFamily: 'Outfit',
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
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

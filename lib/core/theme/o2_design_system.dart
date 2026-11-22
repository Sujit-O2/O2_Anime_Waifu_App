/// Canonical Zero Two OS Design System Foundation.
///
/// Single source of truth for semantic color tokens, spacing scales,
/// corner radii, typography hierarchy, dimension constraints, elevation,
/// and motion presets (T09-T13, T15).
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_palette.dart';

/// T09 — Canonical semantic color tokens for Zero Two OS.
///
/// Uses [AppPalette] raw hex definitions.
abstract final class O2Colors {
  // ── Background & Surfaces ────────────────────────────────────────────────
  /// Deep black-purple background (scaffolds, full screens).
  static const Color background = AppPalette.cFF08000F;

  /// Default calm surface for cards, panels, bottom sheets.
  static const Color surface = AppPalette.cFF1A1025;

  /// Slightly elevated surface for dialogs, selected cards, menus.
  static const Color surfaceElevated = AppPalette.cFF2A1025;

  /// Muted/recessed surface for background tracks, inputs, chips.
  static const Color surfaceMuted = AppPalette.cFF0D0018;

  // ── Brand & Accents ──────────────────────────────────────────────────────
  /// Controlled neon pink accent — reserved for primary actions, active indicators.
  static const Color primaryAccent = AppPalette.cFFFF2D6F;

  /// Soft pink variant for subtle glows and hover states.
  static const Color accentSoft = AppPalette.cFFFF6B9D;

  /// Muted purple/violet secondary accent.
  static const Color secondaryAccent = AppPalette.cFF8B5CF6;

  /// Deep secondary accent for subtle accents and backgrounds.
  static const Color secondaryDeep = AppPalette.cFF6B21A8;

  /// Tech/cyan accent for data, stats, telemetry.
  static const Color cyan = AppPalette.cFF06B6D4;

  /// Gold/amber accent for streaks, achievements, warnings.
  static const Color gold = AppPalette.cFFF59E0B;

  // ── Feedback Semantics ───────────────────────────────────────────────────
  /// Soft green for connected status, successful validations.
  static const Color success = AppPalette.cFF00E676;

  /// Muted amber for warnings, idle states.
  static const Color warning = AppPalette.cFFF59E0B;

  /// Crimson/red for errors, destructive actions, offline states.
  static const Color error = AppPalette.cFFEF4444;

  // ── Text & Content ───────────────────────────────────────────────────────
  /// Soft white (100%) for primary text, active icons.
  static const Color textPrimary = AppPalette.cFFFFFFFF;

  /// Muted white (~70%) for secondary descriptions, subtitles.
  static const Color textSecondary = AppPalette.cB3FFFFFF;

  /// Subtle white (~60%) for captions, timestamps, inactive states.
  static const Color textMuted = AppPalette.c99FFFFFF;

  /// Faint white (~40%) for disabled elements, placeholder text.
  static const Color textDisabled = AppPalette.c66FFFFFF;

  static const Color disabledSurface = AppPalette.cFF1A1025;
  static const Color disabledOutline = AppPalette.cFF6B7280;
  static const Color disabledAccent = AppPalette.cFF6B7280;

  // ── Borders & Outlines ───────────────────────────────────────────────────
  /// Default subtle outline (~10% white) for calm containers.
  static const Color outline = AppPalette.c1AFFFFFF;

  /// High-contrast outline (~20% white) for focused/selected containers.
  static const Color outlineStrong = AppPalette.c33FFFFFF;

  /// Top-edge sheen highlight for glass surfaces.
  static const Color glassSheen = AppPalette.c0AFFFFFF;

  // ── Gradients ────────────────────────────────────────────────────────────
  /// Canonical Zero Two primary gradient (neon pink to muted violet).
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primaryAccent, secondaryAccent],
  );

  /// Subtle dark glass surface gradient.
  static const LinearGradient glassSurfaceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x1AFFFFFF),
      Color(0x0AFFFFFF),
    ],
  );
}

/// T10 — Standardized 4dp/8dp spacing scale.
abstract final class O2Spacing {
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;

  // ── Convenience Insets ───────────────────────────────────────────────────
  /// Standard screen horizontal padding.
  static const EdgeInsets screenH = EdgeInsets.symmetric(horizontal: md);

  /// Standard card internal padding.
  static const EdgeInsets cardPad = EdgeInsets.all(md);

  /// Large card / hero section internal padding.
  static const EdgeInsets cardPadLg = EdgeInsets.all(lg);

  /// Compact tile / list item internal padding.
  static const EdgeInsets tilePad = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );

  /// Bottom safe spacing for scrollable lists above navigation bar.
  static const EdgeInsets listBottom = EdgeInsets.fromLTRB(md, 0, md, xxl);

  /// Dialog internal padding.
  static const EdgeInsets dialogPad = EdgeInsets.all(xl);
}

/// T10 — Standardized corner radius scale.
abstract final class O2Radii {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 999.0;

  // ── Convenience BorderRadius ─────────────────────────────────────────────
  static const BorderRadius buttonRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius tileRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius dialogRadius = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius sheetRadius = BorderRadius.vertical(top: Radius.circular(xxl));
}

/// T11 — Standardized typography hierarchy with Outfit font family.
abstract final class O2Typography {
  static TextStyle display({Color? color}) => GoogleFonts.outfit(
    fontSize: 32.0,
    fontWeight: FontWeight.w800,
    height: 1.2,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle headline({Color? color}) => GoogleFonts.outfit(
    fontSize: 24.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle title({Color? color}) => GoogleFonts.outfit(
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle section({Color? color}) => GoogleFonts.outfit(
    fontSize: 16.0,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle body({Color? color}) => GoogleFonts.outfit(
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle bodyMedium({Color? color}) => GoogleFonts.outfit(
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    height: 1.45,
    color: color ?? O2Colors.textPrimary,
  );

  static TextStyle caption({Color? color}) => GoogleFonts.outfit(
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    height: 1.4,
    color: color ?? O2Colors.textSecondary,
  );

  static TextStyle overline({Color? color}) => GoogleFonts.outfit(
    fontSize: 10.0,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: 1.2,
    color: color ?? O2Colors.textMuted,
  );
}

/// T12 — Standardized icon and button dimensions with touch-safety.
abstract final class O2Dimensions {
  // ── Icon Sizes ───────────────────────────────────────────────────────────
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double iconXl = 28.0;

  // ── Button Heights ───────────────────────────────────────────────────────
  static const double buttonHeightSm = 48.0;
  static const double buttonHeightMd = 56.0;
  static const double buttonHeightLg = 64.0;

  // ── Minimum Touch Target (WCAG 2.5.5) ────────────────────────────────────
  static const double minTouchTarget = 48.0;

  // ── Avatar Diameters ─────────────────────────────────────────────────────
  static const double avatarSm = 32.0;
  static const double avatarMd = 40.0;
  static const double avatarLg = 56.0;
  static const double avatarXl = 72.0;

  // ── Header / App Bar ─────────────────────────────────────────────────────
  static const double headerHeight = 60.0;
}

/// T12 — Approved button variants with consistent sizing and states.
abstract final class O2Buttons {
  static ButtonStyle primary(ColorScheme scheme) => ElevatedButton.styleFrom(
    minimumSize: const Size.fromHeight(O2Dimensions.buttonHeightMd),
    padding: const EdgeInsets.symmetric(horizontal: O2Spacing.lg),
    backgroundColor: scheme.primary,
    foregroundColor: scheme.onPrimary,
    disabledBackgroundColor: O2Colors.disabledSurface,
    disabledForegroundColor: O2Colors.textDisabled,
    shape: const RoundedRectangleBorder(borderRadius: O2Radii.buttonRadius),
    elevation: 0,
    textStyle: O2Typography.bodyMedium(),
  );

  static ButtonStyle secondary(ColorScheme scheme) => OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(O2Dimensions.buttonHeightMd),
    padding: const EdgeInsets.symmetric(horizontal: O2Spacing.lg),
    foregroundColor: scheme.onSurface,
    disabledForegroundColor: O2Colors.textDisabled,
    side: const BorderSide(color: O2Colors.outlineStrong, width: 1),
    shape: const RoundedRectangleBorder(borderRadius: O2Radii.buttonRadius),
    elevation: 0,
    textStyle: O2Typography.bodyMedium(),
  );

  static ButtonStyle text(ColorScheme scheme) => TextButton.styleFrom(
    minimumSize: const Size.fromHeight(O2Dimensions.buttonHeightMd),
    padding: const EdgeInsets.symmetric(horizontal: O2Spacing.md),
    foregroundColor: scheme.primary,
    disabledForegroundColor: O2Colors.textDisabled,
    shape: const RoundedRectangleBorder(borderRadius: O2Radii.buttonRadius),
    textStyle: O2Typography.bodyMedium(),
  );
}

/// T13 — Calm-by-default card and divider rules.
abstract final class O2CardRules {
  static BoxDecoration calm({
    required Color surface,
    required Color outline,
    bool elevated = false,
  }) {
    return BoxDecoration(
      color: elevated ? O2Colors.surfaceElevated : surface,
      borderRadius: O2Radii.cardRadius,
      border: Border.all(color: outline, width: 1),
      boxShadow: O2Elevation.subtle(Colors.black),
    );
  }

  static BoxDecoration active({
    required Color surface,
    required Color accent,
  }) {
    return BoxDecoration(
      color: surface,
      borderRadius: O2Radii.cardRadius,
      border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.5),
      boxShadow: O2Elevation.activeGlow(accent),
    );
  }

  static Divider horizontal(ColorScheme scheme) => Divider(
    color: scheme.outline,
    height: 1,
    thickness: 1,
  );
}

/// T13, T15 — Elevation and shadow presets.
abstract final class O2Elevation {
  /// Subtle card lift for calm surfaces.
  static List<BoxShadow> subtle(Color base) => [
    BoxShadow(
      color: base.withValues(alpha: 0.08),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  /// Standard raised elevation for floating buttons or highlighted cards.
  static List<BoxShadow> raised(Color base) => [
    BoxShadow(
      color: base.withValues(alpha: 0.16),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> card(Color base) => subtle(base);

  static List<BoxShadow> elevated(Color base) => raised(base);

  /// Overlay elevation for dialogs and modal bottom sheets.
  static List<BoxShadow> overlay(Color base) => [
    BoxShadow(
      color: base.withValues(alpha: 0.24),
      blurRadius: 24,
      spreadRadius: -4,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.40),
      blurRadius: 16,
      spreadRadius: -6,
      offset: const Offset(0, 6),
    ),
  ];

  /// Controlled accent glow — reserved for active, selected, or interactive elements.
  static List<BoxShadow> activeGlow(Color accent, {double alpha = 0.35}) => [
    BoxShadow(
      color: accent.withValues(alpha: alpha),
      blurRadius: 16,
      spreadRadius: 2,
    ),
  ];

  /// Glass container shadow with ambient depth.
  static List<BoxShadow> glass(Color base) => [
    BoxShadow(
      color: base.withValues(alpha: 0.10),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}

/// T15 — Approved motion curves and duration presets.
abstract final class O2Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration entrance = Duration(milliseconds: 350);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasis = Curves.easeInOutCubic;
  static const Curve decelerate = Curves.decelerate;
  static const Curve spring = Curves.elasticOut;
}

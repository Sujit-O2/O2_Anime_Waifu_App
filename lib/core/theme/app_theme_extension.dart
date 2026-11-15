/// AD4 — Structured ThemeExtension holding all custom design tokens.
///
/// [AppThemeTokens] is a typed companion to Flutter's [ColorScheme] that
/// carries the extra tokens the O2-Waifu design system needs (glow radii,
/// animation durations, glass opacities, etc.) without polluting the global
/// namespace with loose constants.
///
/// Usage:
/// ```dart
/// final tok = Theme.of(context).extension<AppThemeTokens>()!;
/// Container(color: tok.glowColor);
/// // or via the BuildContext shorthand (AD1):
/// Container(color: context.appTokens.glowColor);
/// ```
///
/// AD5 — `copyWith` and `lerp` are both fully implemented so
/// Flutter's theme-animation machinery interpolates tokens smoothly when
/// the user switches themes.
library;

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';

/// Full set of custom design tokens for the O2-Waifu theme system (AD4).
///
/// This is intentionally kept parallel to [AppDesignTokens] in
/// `lib/config/app_themes.dart`: that class is the compile-time / seed
/// definition; this extension is the runtime-injectable counterpart that
/// Flutter's [ThemeData.extensions] machinery can lerp between themes.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    // ── Surface / background tokens ───────────────────────────────────────
    required this.panel,
    required this.panelElevated,
    required this.panelMuted,
    // ── Border tokens ─────────────────────────────────────────────────────
    required this.outline,
    required this.outlineStrong,
    // ── Text tokens ───────────────────────────────────────────────────────
    required this.textMuted,
    required this.textSoft,
    required this.onSurface,
    // ── Accent / brand tokens ─────────────────────────────────────────────
    required this.tertiary,
    required this.glowColor,
    required this.shadowColor,
    // ── Gradient tokens ───────────────────────────────────────────────────
    required this.heroGradient,
    required this.glassGradient,
    // ── Shape / spacing tokens (AD5: included in copyWith) ────────────────
    this.radiusCard = 20,
    this.radiusButton = 16,
    this.radiusTile = 14,
    this.radiusSmall = 12,
    this.padCard = 20,
    this.padTile = 16,
    this.padButtonV = 13,
    this.gapIcon = 10,
    this.spaceSection = 12,
    // ── Glass / blur tokens ───────────────────────────────────────────────
    /// Sigma for `BackdropFilter.blur` on glass surfaces.
    this.glassSigma = 18,

    /// Alpha for the top glass sheen highlight strip.
    this.glassShineAlpha = 0.16,
    // ── Animation duration tokens ─────────────────────────────────────────
    this.animFast = const Duration(milliseconds: 150),
    this.animNormal = const Duration(milliseconds: 300),
    this.animSlow = const Duration(milliseconds: 500),
  });

  // ── Surface ──────────────────────────────────────────────────────────────
  final Color panel;
  final Color panelElevated;
  final Color panelMuted;

  // ── Borders ──────────────────────────────────────────────────────────────
  final Color outline;
  final Color outlineStrong;

  // ── Text ─────────────────────────────────────────────────────────────────
  final Color textMuted;
  final Color textSoft;
  final Color onSurface;

  // ── Accents ──────────────────────────────────────────────────────────────
  final Color tertiary;
  final Color glowColor;
  final Color shadowColor;

  // ── Gradients ────────────────────────────────────────────────────────────
  final LinearGradient heroGradient;
  final LinearGradient glassGradient;

  // ── Shape / spacing ──────────────────────────────────────────────────────
  final double radiusCard;
  final double radiusButton;
  final double radiusTile;
  final double radiusSmall;
  final double padCard;
  final double padTile;
  final double padButtonV;
  final double gapIcon;
  final double spaceSection;

  // ── Glass ─────────────────────────────────────────────────────────────────
  final double glassSigma;
  final double glassShineAlpha;

  // ── Animations ───────────────────────────────────────────────────────────
  final Duration animFast;
  final Duration animNormal;
  final Duration animSlow;

  // ── Fallback factory ─────────────────────────────────────────────────────

  /// Safe fallback when [ThemeData.extensions] has not been populated yet
  /// (e.g. before [MaterialApp] mounts).
  factory AppThemeTokens.fallback() => const AppThemeTokens(
    panel: AppPalette.cFF1A0025,
    panelElevated: AppPalette.cFF2A0035,
    panelMuted: AppPalette.cFF0D0018,
    outline: AppPalette.c33FF0057,
    outlineStrong: AppPalette.c66FF0057,
    textMuted: AppPalette.c99FFFFFF,
    textSoft: AppPalette.cCCFFFFFF,
    onSurface: AppPalette.cFFFFFFFF,
    tertiary: AppPalette.cFFAA00FF,
    glowColor: AppPalette.cFFFF0057,
    shadowColor: AppPalette.c66000000,
    heroGradient: LinearGradient(
      colors: [AppPalette.cFFFF0057, AppPalette.cFFAA00FF],
    ),
    glassGradient: LinearGradient(
      colors: [AppPalette.c22FF0057, AppPalette.c11AA00FF],
    ),
  );

  // ── AD5: copyWith ─────────────────────────────────────────────────────────

  @override
  AppThemeTokens copyWith({
    Color? panel,
    Color? panelElevated,
    Color? panelMuted,
    Color? outline,
    Color? outlineStrong,
    Color? textMuted,
    Color? textSoft,
    Color? onSurface,
    Color? tertiary,
    Color? glowColor,
    Color? shadowColor,
    LinearGradient? heroGradient,
    LinearGradient? glassGradient,
    double? radiusCard,
    double? radiusButton,
    double? radiusTile,
    double? radiusSmall,
    double? padCard,
    double? padTile,
    double? padButtonV,
    double? gapIcon,
    double? spaceSection,
    double? glassSigma,
    double? glassShineAlpha,
    Duration? animFast,
    Duration? animNormal,
    Duration? animSlow,
  }) {
    return AppThemeTokens(
      panel: panel ?? this.panel,
      panelElevated: panelElevated ?? this.panelElevated,
      panelMuted: panelMuted ?? this.panelMuted,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      textMuted: textMuted ?? this.textMuted,
      textSoft: textSoft ?? this.textSoft,
      onSurface: onSurface ?? this.onSurface,
      tertiary: tertiary ?? this.tertiary,
      glowColor: glowColor ?? this.glowColor,
      shadowColor: shadowColor ?? this.shadowColor,
      heroGradient: heroGradient ?? this.heroGradient,
      glassGradient: glassGradient ?? this.glassGradient,
      radiusCard: radiusCard ?? this.radiusCard,
      radiusButton: radiusButton ?? this.radiusButton,
      radiusTile: radiusTile ?? this.radiusTile,
      radiusSmall: radiusSmall ?? this.radiusSmall,
      padCard: padCard ?? this.padCard,
      padTile: padTile ?? this.padTile,
      padButtonV: padButtonV ?? this.padButtonV,
      gapIcon: gapIcon ?? this.gapIcon,
      spaceSection: spaceSection ?? this.spaceSection,
      glassSigma: glassSigma ?? this.glassSigma,
      glassShineAlpha: glassShineAlpha ?? this.glassShineAlpha,
      animFast: animFast ?? this.animFast,
      animNormal: animNormal ?? this.animNormal,
      animSlow: animSlow ?? this.animSlow,
    );
  }

  // ── AD5: lerp — smooth interpolation between two token sets ──────────────

  @override
  AppThemeTokens lerp(
    covariant ThemeExtension<AppThemeTokens>? other,
    double t,
  ) {
    if (other is! AppThemeTokens) return this;

    Color _lerpColor(Color a, Color b) =>
        Color.lerp(a, b, t) ?? (t < 0.5 ? a : b);
    double _lerpDouble(double a, double b) => a + (b - a) * t;

    LinearGradient _lerpGradient(LinearGradient a, LinearGradient b) {
      final len = a.colors.length;
      return LinearGradient(
        begin: a.begin,
        end: a.end,
        colors: List<Color>.generate(len, (i) {
          final bi = i < b.colors.length ? i : b.colors.length - 1;
          return _lerpColor(a.colors[i], b.colors[bi]);
        }),
      );
    }

    return AppThemeTokens(
      panel: _lerpColor(panel, other.panel),
      panelElevated: _lerpColor(panelElevated, other.panelElevated),
      panelMuted: _lerpColor(panelMuted, other.panelMuted),
      outline: _lerpColor(outline, other.outline),
      outlineStrong: _lerpColor(outlineStrong, other.outlineStrong),
      textMuted: _lerpColor(textMuted, other.textMuted),
      textSoft: _lerpColor(textSoft, other.textSoft),
      onSurface: _lerpColor(onSurface, other.onSurface),
      tertiary: _lerpColor(tertiary, other.tertiary),
      glowColor: _lerpColor(glowColor, other.glowColor),
      shadowColor: _lerpColor(shadowColor, other.shadowColor),
      heroGradient: _lerpGradient(heroGradient, other.heroGradient),
      glassGradient: _lerpGradient(glassGradient, other.glassGradient),
      radiusCard: _lerpDouble(radiusCard, other.radiusCard),
      radiusButton: _lerpDouble(radiusButton, other.radiusButton),
      radiusTile: _lerpDouble(radiusTile, other.radiusTile),
      radiusSmall: _lerpDouble(radiusSmall, other.radiusSmall),
      padCard: _lerpDouble(padCard, other.padCard),
      padTile: _lerpDouble(padTile, other.padTile),
      padButtonV: _lerpDouble(padButtonV, other.padButtonV),
      gapIcon: _lerpDouble(gapIcon, other.gapIcon),
      spaceSection: _lerpDouble(spaceSection, other.spaceSection),
      glassSigma: _lerpDouble(glassSigma, other.glassSigma),
      glassShineAlpha: _lerpDouble(glassShineAlpha, other.glassShineAlpha),
      animFast: t < 0.5 ? animFast : other.animFast,
      animNormal: t < 0.5 ? animNormal : other.animNormal,
      animSlow: t < 0.5 ? animSlow : other.animSlow,
    );
  }
}

/// BuildContext shorthand for [AppThemeTokens] (mirrors the [AppDesignTokens]
/// `appTokens` extension in `lib/config/app_themes.dart`).
extension AppThemeTokensContext on BuildContext {
  /// Retrieve [AppThemeTokens] from the nearest [Theme], falling back to
  /// [AppThemeTokens.fallback] when the extension is not registered.
  AppThemeTokens get themeTokens {
    try {
      final tok = Theme.of(this).extension<AppThemeTokens>();
      if (tok != null) return tok;
    } on FlutterError {
      // Theme not ready — fall back quietly.
    }
    return AppThemeTokens.fallback();
  }
}

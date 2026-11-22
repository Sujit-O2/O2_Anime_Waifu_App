/// T14 — Unified token access facade (`context.o2`).
///
/// Bridges the static [O2Colors], [O2Spacing], [O2Radii], [O2Typography]
/// tokens with the dynamic, theme-interpolated [AppDesignTokens] and [ColorScheme].
///
/// Usage:
/// ```dart
/// import 'package:anime_waifu/core/theme/o2_theme_facade.dart';
///
/// final o2 = context.o2;
/// Container(
///   color: o2.surface,
///   padding: O2Spacing.cardPad,
///   child: Text('Zero Two', style: O2Typography.title(color: o2.textPrimary)),
/// );
/// ```
library;

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/theme/o2_design_system.dart';

export 'package:anime_waifu/core/theme/o2_design_system.dart';

/// Facade combining dynamic theme tokens and color scheme.
class O2Facade {
  const O2Facade._(this._tokens, this._scheme, this._isDark, this._background);

  final AppDesignTokens _tokens;
  final ColorScheme _scheme;
  final bool _isDark;
  final Color _background;

  // ── Dynamic Themed Surfaces ──────────────────────────────────────────────
  Color get background => _background;
  Color get surface => _tokens.panel;
  Color get surfaceElevated => _tokens.panelElevated;
  Color get surfaceMuted => _tokens.panelMuted;
  Color get panel => surface;
  Color get panelElevated => surfaceElevated;
  Color get panelMuted => surfaceMuted;

  // ── Dynamic Themed Accents ───────────────────────────────────────────────
  Color get primaryAccent => _scheme.primary;
  Color get secondaryAccent => _scheme.secondary;
  Color get tertiary => _tokens.tertiary;
  Color get glowColor => _tokens.glowColor;
  Color get shadowColor => _tokens.shadowColor;

  // ── Dynamic Feedback Semantics ───────────────────────────────────────────
  Color get success => O2Colors.success;
  Color get warning => O2Colors.warning;
  Color get error => _scheme.error;

  // ── Dynamic Themed Text ──────────────────────────────────────────────────
  Color get textPrimary => _tokens.onSurface;
  Color get textSecondary => _tokens.textSoft;
  Color get textMuted => _tokens.textMuted;
  Color get textSoft => textSecondary;
  Color get onSurface => textPrimary;
  Color get textDisabled => O2Colors.textDisabled;
  Color get disabledSurface => O2Colors.disabledSurface;
  Color get disabledOutline => O2Colors.disabledOutline;
  Color get disabledAccent => O2Colors.disabledAccent;

  // ── Dynamic Outlines & Glass ─────────────────────────────────────────────
  Color get outline => _tokens.outline;
  Color get outlineStrong => _tokens.outlineStrong;
  LinearGradient get heroGradient => _tokens.heroGradient;
  LinearGradient get glassGradient => _tokens.glassGradient;

  // ── Shapes from ThemeExtension ───────────────────────────────────────────
  double get radiusCard => _tokens.radiusCard;
  double get radiusButton => _tokens.radiusButton;
  double get radiusTile => _tokens.radiusTile;
  double get radiusSmall => _tokens.radiusSmall;
  double get padCard => _tokens.padCard;
  double get padTile => _tokens.padTile;
  double get padButtonV => _tokens.padButtonV;
  double get gapIcon => _tokens.gapIcon;
  double get spaceSection => _tokens.spaceSection;

  // ── Animations ───────────────────────────────────────────────────────────
  Duration get animFast => O2Motion.fast;
  Duration get animNormal => O2Motion.normal;
  Duration get animSlow => O2Motion.slow;
  Duration get motionFast => O2Motion.fast;
  Duration get motionNormal => O2Motion.normal;
  Duration get motionSlow => O2Motion.slow;
  Duration get motionEntrance => O2Motion.entrance;
  Curve get curveStandard => O2Motion.standard;
  Curve get curveEmphasis => O2Motion.emphasis;
  Curve get curveDecelerate => O2Motion.decelerate;
  Curve get curveSpring => O2Motion.spring;

  // ── State Checks ─────────────────────────────────────────────────────────
  bool get isDark => _isDark;
  ColorScheme get scheme => _scheme;
  AppDesignTokens get tokens => _tokens;
}

/// Shorthand extension on [BuildContext] to access [O2Facade].
extension O2FacadeContext on BuildContext {
  /// Access the unified [O2Facade] for the current theme context.
  O2Facade get o2 {
    ThemeData theme;
    try {
      theme = Theme.of(this);
    } on FlutterError {
      theme = ThemeData.fallback();
    }
    final tokens = theme.extension<AppDesignTokens>() ?? AppDesignTokens.fallback();
    return O2Facade._(
      tokens,
      theme.colorScheme,
      theme.brightness == Brightness.dark,
      theme.scaffoldBackgroundColor,
    );
  }
}

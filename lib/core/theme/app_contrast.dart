/// AL28 + AL35 — Contrast helpers and theme-aware overlays.
///
/// * [AppContrast] verifies WCAG AA contrast (4.5:1 text, 3:1 large/graphic)
///   and picks a readable foreground for any background (AL28).
/// * [ThemeAwareOverlay] replaces hardcoded `Colors.black.withOpacity(x)`
///   scrims with scheme-derived colors that stay correct in light/dark and
///   custom persona themes (AL35).
library;

import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';

import 'package:flutter/material.dart';

/// WCAG contrast utilities (AL28).
abstract final class AppContrast {
  /// Minimum ratio for normal text (WCAG AA).
  static const double aaText = 4.5;

  /// Minimum ratio for large text (≥18pt / 14pt bold) and UI graphics.
  static const double aaLarge = 3.0;

  /// Relative luminance of [color] per WCAG 2.1.
  static double luminance(Color color) {
    double channel(double c) {
      c /= 255.0;
      return c <= 0.03928
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = channel(color.r * 255.0);
    final g = channel(color.g * 255.0);
    final b = channel(color.b * 255.0);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Contrast ratio between [a] and [b] (1.0–21.0).
  static double ratio(Color a, Color b) {
    final l1 = luminance(a);
    final l2 = luminance(b);
    final brightest = l1 > l2 ? l1 : l2;
    final darkest = l1 > l2 ? l2 : l1;
    return (brightest + 0.05) / (darkest + 0.05);
  }

  /// Composites a translucent [foreground] over an opaque [background].
  static Color composite(Color foreground, Color background) {
    final double fgAlpha = foreground.a.clamp(0.0, 1.0);
    final double bgAlpha = background.a.clamp(0.0, 1.0);
    final double outAlpha = fgAlpha + bgAlpha * (1.0 - fgAlpha);
    if (outAlpha == 0.0) return const Color(0x00000000);

    double channel(double fg, double bg) =>
        ((fg * fgAlpha) + (bg * bgAlpha * (1.0 - fgAlpha))) / outAlpha;
    int outChannel(double fg, double bg) =>
        (channel(fg, bg) * 255.0).round().clamp(0, 255).toInt();

    return Color.fromRGBO(
      outChannel(foreground.r, background.r),
      outChannel(foreground.g, background.g),
      outChannel(foreground.b, background.b),
      outAlpha,
    );
  }

  /// Contrast ratio after alpha-compositing [foreground] over [background].
  static double effectiveRatio(Color foreground, Color background) =>
      ratio(composite(foreground, background), background);

  /// AA check that accounts for alpha-composited text colors.
  static bool meetsEffectiveAA(
    Color foreground,
    Color background, {
    double minRatio = aaText,
  }) => effectiveRatio(foreground, background) >= minRatio;

  /// True when [foreground] on [background] meets [minRatio].
  static bool meetsAA(
    Color foreground,
    Color background, {
    double minRatio = aaText,
  }) => ratio(foreground, background) >= minRatio;

  /// Returns black or white, whichever meets AA on [background] (AL28).
  static Color readableOn(Color background) {
    const black = AppPalette.cFF000000;
    const white = AppPalette.cFFFFFFFF;
    return ratio(white, background) >= ratio(black, background) ? white : black;
  }

  /// Null-safe [Color.lerp] (AD2).
  ///
  /// `Color.lerp` returns null when either operand has an undefined color space
  /// (wide-gamut inputs) which made `Color.lerp(a, b, t)!` throw at runtime.
  /// This helper falls back to [b] (or [a] at the extremes) instead of crashing.
  static Color lerpOr(Color a, Color b, double t, {Color? fallback}) {
    return Color.lerp(a, b, t) ?? fallback ?? (t < 0.5 ? a : b);
  }

  /// Audits every semantic color of a theme's [ColorScheme] against its
  /// container, reporting pairs below WCAG AA (AD8).
  ///
  /// Returns a map of `"roleOnRole"` to the measured ratio for the failures, so
  /// a theme can be validated in a unit test rather than by eye.
  static Map<String, double> auditScheme(ColorScheme scheme) {
    final pairs = <String, (Color, Color)>{
      'onSurfaceOnSurface': (scheme.onSurface, scheme.surface),
      'onSurfaceVariantOnSurface': (scheme.onSurfaceVariant, scheme.surface),
      'onPrimaryOnPrimary': (scheme.onPrimary, scheme.primary),
      'onPrimaryContainerOnPrimaryContainer': (
        scheme.onPrimaryContainer,
        scheme.primaryContainer,
      ),
      'onSecondaryOnSecondary': (scheme.onSecondary, scheme.secondary),
      'onSecondaryContainerOnSecondaryContainer': (
        scheme.onSecondaryContainer,
        scheme.secondaryContainer,
      ),
      'onErrorOnError': (scheme.onError, scheme.error),
      'onErrorContainerOnErrorContainer': (
        scheme.onErrorContainer,
        scheme.errorContainer,
      ),
      'tertiaryOnSurface': (scheme.tertiary, scheme.surface),
      'errorOnSurface': (scheme.error, scheme.surface),
    };
    final failures = <String, double>{};
    pairs.forEach((key, pair) {
      final r = effectiveRatio(pair.$1, pair.$2);
      if (r < aaText) failures[key] = r;
    });
    return failures;
  }
}

/// Theme-aware overlay/scrim colors replacing hardcoded black opacities.
///
/// ```dart
/// // Before (AL35 violation): Colors.black.withOpacity(0.5)
/// // After:
/// color: context.scrim(0.5),
/// ```
extension ThemeAwareOverlay on BuildContext {
  /// Scrim derived from the scheme's [ColorScheme.scrim] (AL35).
  Color scrim(double alpha) =>
      Theme.of(this).colorScheme.scrim.withValues(alpha: alpha);

  /// Muted veil over surfaces (dialogs, sheets).
  Color surfaceVeil(double alpha) =>
      Theme.of(this).colorScheme.onSurface.withValues(alpha: alpha);
}

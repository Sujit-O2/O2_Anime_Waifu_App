import 'dart:math';
import 'package:flutter/material.dart';

/// Layout inspection finding for widgets (LAUNCH-015).
class WidgetLayoutFinding {
  final String widgetName;
  final String issue;
  final bool isSevere;

  const WidgetLayoutFinding({
    required this.widgetName,
    required this.issue,
    this.isSevere = false,
  });

  @override
  String toString() => 'WidgetLayoutFinding($widgetName: $issue, severe: $isSevere)';
}

/// LAUNCH-012, LAUNCH-015: Typography, legibility, and layout audit helpers for widgets.
class WidgetTypographyLegibility {
  static const double minFontScale = 0.85;
  static const double maxFontScale = 1.30;

  /// Clamps device text scale factor to prevent text overflow or microscopic text (LAUNCH-012).
  static double clampTextScale(double systemTextScale) {
    return systemTextScale.clamp(minFontScale, maxFontScale);
  }

  /// Calculates relative luminance according to WCAG 2.1 specs.
  static double _luminance(Color color) {
    double transform(double val) {
      return val <= 0.03928 ? val / 12.92 : pow((val + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = transform(color.red / 255.0);
    final g = transform(color.green / 255.0);
    final b = transform(color.blue / 255.0);

    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  /// Computes contrast ratio between text color and background color (LAUNCH-012).
  static double contrastRatio(Color foreground, Color background) {
    final l1 = _luminance(foreground);
    final l2 = _luminance(background);

    final lighter = max(l1, l2);
    final darker = min(l1, l2);

    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Checks if contrast ratio meets WCAG AA standard (4.5:1 for normal text, 3:1 for large text).
  static bool meetsContrastStandards(Color text, Color bg, {bool isLargeText = false}) {
    final ratio = contrastRatio(text, bg);
    return isLargeText ? ratio >= 3.0 : ratio >= 4.5;
  }

  /// Resolves optimal high-contrast text color for a given launcher surface color (LAUNCH-012).
  static Color resolveHighContrastTextColor(Color backgroundColor) {
    final contrastWithWhite = contrastRatio(Colors.white, backgroundColor);
    final contrastWithBlack = contrastRatio(Colors.black, backgroundColor);

    return contrastWithWhite >= contrastWithBlack ? Colors.white : Colors.black;
  }

  /// Audits a widget's dimensions, text length, and contrast (LAUNCH-015).
  static List<WidgetLayoutFinding> auditWidgetLayout({
    required String widgetName,
    required double width,
    required double height,
    required String text,
    required Color textColor,
    required Color backgroundColor,
  }) {
    final findings = <WidgetLayoutFinding>[];

    // Check minimum touch size
    if (width < 48 || height < 48) {
      findings.add(WidgetLayoutFinding(
        widgetName: widgetName,
        issue: 'Widget dimensions (${width}x$height) smaller than minimum touch size (48x48).',
        isSevere: true,
      ));
    }

    // Check contrast
    if (!meetsContrastStandards(textColor, backgroundColor, isLargeText: true)) {
      findings.add(WidgetLayoutFinding(
        widgetName: widgetName,
        issue: 'Text contrast ratio (${contrastRatio(textColor, backgroundColor).toStringAsFixed(2)}:1) fails WCAG AA standard.',
        isSevere: false,
      ));
    }

    // Check text length against widget size
    if (width < 120 && text.length > 25) {
      findings.add(WidgetLayoutFinding(
        widgetName: widgetName,
        issue: 'Text length (${text.length} chars) may clip on compact widget width ($width).',
        isSevere: false,
      ));
    }

    return findings;
  }
}

import 'package:flutter/material.dart';

export 'package:anime_waifu/widgets/accessible_widgets.dart'
    show AccessibleButton, AccessibleTextField;

class AccessibilityService {
  static const _minContrastRatio = 4.5;

  /// Minimum tappable padding for accessible buttons (WCAG target size).
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 12,
  );

  /// Corner radius shared by accessible controls.
  static const double controlBorderRadius = 8;

  static double calculateContrastRatio(Color foreground, Color background) {
    final luminance1 = foreground.computeLuminance();
    final luminance2 = background.computeLuminance();
    final lighter = luminance1 > luminance2 ? luminance1 : luminance2;
    final darker = luminance1 > luminance2 ? luminance2 : luminance1;
    return (lighter + 0.05) / (darker + 0.05);
  }

  static bool meetsContrastRatio(Color foreground, Color background) {
    return calculateContrastRatio(foreground, background) >= _minContrastRatio;
  }

  static Color ensureAccessibleColor(Color color, Color background) {
    if (meetsContrastRatio(color, background)) return color;
    return color.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  }
}

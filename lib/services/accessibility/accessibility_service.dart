import 'package:flutter/material.dart';

class AccessibilityService {
  static const _minContrastRatio = 4.5;
  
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

class AccessibleButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  final Color? backgroundColor;
  final double? fontSize;

  const AccessibleButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.backgroundColor,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? Theme.of(context).primaryColor;
    
    return Semantics(
      button: true,
      label: text,
      child: ExcludeSemantics(
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: effectiveBg,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(text),
        ),
      ),
    );
  }
}

class AccessibleTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final bool obscureText;

  const AccessibleTextField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.hintText,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      textField: true,
      label: labelText,
      hint: hintText,
      child: ExcludeSemantics(
        child: TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
          ),
        ),
      ),
    );
  }
}
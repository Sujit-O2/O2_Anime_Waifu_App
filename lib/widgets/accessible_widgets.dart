import 'package:flutter/material.dart';
import 'package:anime_waifu/services/accessibility/accessibility_service.dart';

/// Accessible controls — presentation layer for [AccessibilityService].
///
/// Moved out of `lib/services/accessibility/accessibility_service.dart`
/// per TODO #133 so the services layer stays pure logic. The service file
/// re-exports these widgets for backward compatibility.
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
    // Use ensureAccessibleColor so text remains readable on any background (#157)
    final accessibleFg = AccessibilityService.ensureAccessibleColor(
      Colors.white,
      effectiveBg,
    );
    return Semantics(
      button: true,
      label: text,
      child: ExcludeSemantics(
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: effectiveBg,
            foregroundColor: accessibleFg,
            padding: AccessibilityService.buttonPadding,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                AccessibilityService.controlBorderRadius,
              ),
            ),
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

  /// Caller-owned focus node for keyboard navigation (AL13).
  final FocusNode? focusNode;

  /// Platform autofill hints for password managers (AL27).
  final Iterable<String>? autofillHints;

  const AccessibleTextField({
    super.key,
    required this.controller,
    required this.labelText,
    required this.hintText,
    this.obscureText = false,
    this.focusNode,
    this.autofillHints,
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
          focusNode: focusNode,
          obscureText: obscureText,
          // AL27: secure entry never suggests/autocorrects; autofill hints
          // let password managers fill credentials.
          enableSuggestions: !obscureText,
          autocorrect: !obscureText,
          autofillHints: autofillHints,
          keyboardType: obscureText
              ? TextInputType.visiblePassword
              : TextInputType.text,
          decoration: InputDecoration(
            labelText: labelText,
            hintText: hintText,
          ),
        ),
      ),
    );
  }
}

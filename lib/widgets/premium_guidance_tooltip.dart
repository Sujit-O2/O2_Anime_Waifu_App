import 'package:flutter/material.dart';

/// A basic guidance tooltip for premium/advanced features.
class PremiumGuidanceTooltip extends StatelessWidget {
  final Widget? child;

  const PremiumGuidanceTooltip({
    super.key,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Welcome to advanced mode!',
      child: child,
    );
  }
}

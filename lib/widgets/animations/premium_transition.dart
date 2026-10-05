import 'package:flutter/material.dart';

/// Epic C35 — Animations, Transitions & Micro-Interactions
class PremiumTransition extends StatelessWidget {
  final Widget? child;

  const PremiumTransition({super.key, this.child});

  /// Basic empty buildTransition method.
  Widget buildTransition() {
    return child ?? const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return buildTransition();
  }
}

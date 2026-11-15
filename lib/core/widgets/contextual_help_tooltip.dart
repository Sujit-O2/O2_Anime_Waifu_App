import 'package:flutter/material.dart';

class ContextualHelpTooltip extends StatelessWidget {
  final Widget child;
  final String message;
  final Duration? showDuration;
  final Duration? waitDuration;

  const ContextualHelpTooltip({
    super.key,
    required this.child,
    required this.message,
    this.showDuration,
    this.waitDuration,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: message,
      showDuration: showDuration,
      waitDuration: waitDuration,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary,
        borderRadius: BorderRadius.circular(8.0),
      ),
      textStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSecondary,
      ),
      child: child,
    );
  }
}

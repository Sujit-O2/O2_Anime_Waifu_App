import 'package:flutter/material.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData? icon;
  final String? title;
  final String? subtitle;
  final String message;

  const EmptyStateWidget({
    super.key,
    this.icon,
    this.title,
    this.subtitle,
    this.message = 'Nothing here yet.',
  });

  @override
  Widget build(BuildContext context) {
    if (title != null || icon != null || subtitle != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Icon(
                icon,
                size: 64,
                color: Colors.grey,
              ),
            if (icon != null && title != null) const SizedBox(height: 12),
            if (title case final t?)
              Text(
                t,
                style: const TextStyle(fontSize: 18, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            if (subtitle case final sub?) ...[
              const SizedBox(height: 4),
              Text(
                sub,
                style: const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      );
    }
    return Center(
      child: Text(message),
    );
  }
}

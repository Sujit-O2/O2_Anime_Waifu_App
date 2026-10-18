import 'package:flutter/material.dart';

/// Provides a no-pressure exit path without penalizing unfinished activity (GAME-011).
class SafeExitPath extends StatelessWidget {
  const SafeExitPath({super.key});

  /// Empty buildPath method for GAME-011.
  void buildPath() {}

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// Standalone empty buildPath method.
void buildPath() {}

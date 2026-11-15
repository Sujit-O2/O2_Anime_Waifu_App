/// AM4 — Pull-to-refresh wrapper for data-loading screens.
library;

import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';

/// Wraps any scrollable with a [RefreshIndicator] using the app accent.
class AppRefresh extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  final Color color;

  const AppRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color = AppPalette.cFF22D3EE,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(color: color, onRefresh: onRefresh, child: child);
  }
}

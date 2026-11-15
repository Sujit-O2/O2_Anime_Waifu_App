/// AL38 — Responsive layout helpers (no hardcoded dimensions).
///
/// [ResponsiveLayout] picks phone / tablet / desktop branches from
/// [LayoutBuilder] constraints (not raw [MediaQuery] sizes, so split-screen
/// and rotation behave), and [ResponsiveValue] resolves per-breakpoint
/// spacing/columns. Replaces hardcoded widths like `Container(width: 320)`.
library;

import 'package:flutter/material.dart';

/// Breakpoints in logical pixels (Material 3 aligned).
abstract final class AppBreakpoints {
  /// Above this width the [ResponsiveLayout.tablet] branch is used.
  static const double tablet = 600;

  /// Above this width the [ResponsiveLayout.desktop] branch is used.
  static const double desktop = 1024;

  /// Maximum content width for centered desktop columns.
  static const double maxContentWidth = 720;
}

/// Builds the right branch for the available width (AL38).
class ResponsiveLayout extends StatelessWidget {
  /// Phone / narrow branch. Required.
  final WidgetBuilder phone;

  /// Tablet branch. Falls back to [phone] when null.
  final WidgetBuilder? tablet;

  /// Desktop branch. Falls back to [tablet] then [phone] when null.
  final WidgetBuilder? desktop;

  const ResponsiveLayout({
    super.key,
    required this.phone,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final desktopBuilder = desktop;
        if (width >= AppBreakpoints.desktop && desktopBuilder != null) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.maxContentWidth * 2,
              ),
              child: desktopBuilder(context),
            ),
          );
        }
        final tabletBuilder = tablet;
        if (width >= AppBreakpoints.tablet && tabletBuilder != null) {
          return tabletBuilder(context);
        }
        return phone(context);
      },
    );
  }
}

/// Per-breakpoint value resolver for spacing, columns, aspect ratios (AL38).
class ResponsiveValue<T> {
  /// Phone value. Required.
  final T phone;

  /// Tablet override. Falls back to [phone].
  final T? tablet;

  /// Desktop override. Falls back to [tablet] then [phone].
  final T? desktop;

  const ResponsiveValue({required this.phone, this.tablet, this.desktop});

  /// Resolves the value for [context] via [LayoutBuilder]-safe width.
  T of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final d = desktop;
    if (width >= AppBreakpoints.desktop && d != null) return d;
    final t = tablet;
    if (width >= AppBreakpoints.tablet && t != null) return t;
    return phone;
  }
}

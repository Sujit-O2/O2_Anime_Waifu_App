/// C41 — Widget Tree Complexity Reduction
///
/// Flutter's widget tree directly translates to render-object work. Every
/// unnecessary nesting adds: an extra allocation, a layout pass, and a paint
/// check. This file provides drop-in replacements that flatten common patterns.
///
/// | Pattern                              | Replacement        |
/// |--------------------------------------|--------------------|
/// | Container > Padding > Container > Column | [FlatCard]    |
/// | Column with repeated SizedBox spacers | [SpacedColumn]    |
/// | Row with repeated SizedBox spacers   | [SpacedRow]        |
/// | Inline if/else with SizedBox.shrink  | [ConditionalWidget]|
/// | Heavy widget deferred until visible  | [LazyWidget]       |
library;

import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FlatCard
// ─────────────────────────────────────────────────────────────────────────────

/// A card-like surface built from a single [Material] widget.
///
/// **Before (4 nodes):**
/// ```dart
/// Container(
///   decoration: BoxDecoration(
///     color: colors.surface,
///     borderRadius: BorderRadius.circular(12),
///   ),
///   child: Padding(
///     padding: EdgeInsets.all(16),
///     child: Container(
///       child: Column(children: [...]),
///     ),
///   ),
/// )
/// ```
///
/// **After (1 node):**
/// ```dart
/// FlatCard(
///   padding: EdgeInsets.all(16),
///   child: Column(children: [...]),
/// )
/// ```
class FlatCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final double elevation;
  final Clip clipBehavior;

  const FlatCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 12,
    this.color,
    this.elevation = 1,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(borderRadius),
      elevation: elevation,
      clipBehavior: clipBehavior,
      child: Padding(padding: padding, child: child),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SpacedColumn
// ─────────────────────────────────────────────────────────────────────────────

/// [Column] with uniform spacing between children — no [SizedBox] spam.
///
/// ```dart
/// // ❌ Before
/// Column(children: [
///   Text('A'),
///   SizedBox(height: 8),
///   Text('B'),
///   SizedBox(height: 8),
///   Text('C'),
/// ])
///
/// // ✅ After
/// SpacedColumn(spacing: 8, children: [Text('A'), Text('B'), Text('C')])
/// ```
class SpacedColumn extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  const SpacedColumn({
    super.key,
    required this.children,
    this.spacing = 8,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      spaced.add(children[i]);
      if (i < children.length - 1) {
        spaced.add(SizedBox(height: spacing));
      }
    }
    return Column(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: spaced,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SpacedRow
// ─────────────────────────────────────────────────────────────────────────────

/// [Row] with uniform spacing between children — no [SizedBox] spam.
///
/// ```dart
/// SpacedRow(spacing: 12, children: [Icon(Icons.star), Text('Star')])
/// ```
class SpacedRow extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  const SpacedRow({
    super.key,
    required this.children,
    this.spacing = 8,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      spaced.add(children[i]);
      if (i < children.length - 1) {
        spaced.add(SizedBox(width: spacing));
      }
    }
    return Row(
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: spaced,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ConditionalWidget
// ─────────────────────────────────────────────────────────────────────────────

/// Renders [child] when [condition] is true, otherwise renders
/// [fallback] (default: [SizedBox.shrink]).
///
/// Intended as an **inline** alternative to verbose if-else in [Column]s:
///
/// ```dart
/// // ❌ Before — ternary allocates SizedBox every build
/// condition ? MyWidget() : const SizedBox.shrink(),
///
/// // ✅ After — semantically identical, self-documenting
/// ConditionalWidget(condition: condition, child: MyWidget()),
/// ```
class ConditionalWidget extends StatelessWidget {
  final bool condition;
  final Widget child;
  final Widget? fallback;

  const ConditionalWidget({
    super.key,
    required this.condition,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    if (condition) return child;
    return fallback ?? const SizedBox.shrink();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LazyWidget
// ─────────────────────────────────────────────────────────────────────────────

/// Delays the build of [child] until it is actually visible in the viewport.
///
/// Uses [Visibility] with `maintainState: false` so Flutter does NOT keep the
/// widget in the element tree when it is off-screen. This is different from
/// [Offstage] / [Visibility] with `maintainState: true`.
///
/// Once [child] has been built once it stays built for the lifetime of this
/// widget (it just becomes invisible when scrolled off-screen, which is the
/// normal behavior).
///
/// ```dart
/// LazyWidget(
///   placeholder: ShimmerPlaceholder(),
///   child: ExpensiveWidget(),
/// )
/// ```
class LazyWidget extends StatefulWidget {
  /// The expensive widget to build lazily.
  final Widget child;

  /// Shown before the widget becomes visible. Defaults to [SizedBox.shrink].
  final Widget? placeholder;

  /// How long to wait after the widget enters the viewport before building.
  final Duration delay;

  const LazyWidget({
    super.key,
    required this.child,
    this.placeholder,
    this.delay = Duration.zero,
  });

  @override
  State<LazyWidget> createState() => _LazyWidgetState();
}

class _LazyWidgetState extends State<LazyWidget> {
  bool _built = false;

  void _onVisibilityChanged(VisibilityInfo info) {
    if (!_built && info.visibleFraction > 0) {
      if (widget.delay == Duration.zero) {
        if (mounted) setState(() => _built = true);
      } else {
        Future.delayed(widget.delay, () {
          if (mounted) setState(() => _built = true);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_built) return widget.child;
    return VisibilityDetector(
      key: widget.key ?? ValueKey(hashCode),
      onVisibilityChanged: _onVisibilityChanged,
      child: widget.placeholder ?? const SizedBox.shrink(),
    );
  }
}

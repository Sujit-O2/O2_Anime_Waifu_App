/// C39 — Scroll Performance
///
/// Optimized list-view wrappers that apply the correct combination of
/// [ListView] performance flags out of the box.
///
/// Key decisions:
///   • `addRepaintBoundaries: false` — most app items use `const` widgets;
///     adding extra boundaries does more harm than good on simple lists.
///   • `addAutomaticKeepAlives: false` — off for streaming/chat lists where
///     old items should not be kept alive.
///   • `cacheExtent` from [PerformanceConfig] — pre-renders just enough off-
///     screen items to avoid jank without wasting memory.
///   • `keyboardDismissBehavior: onDrag` — every list dismisses the keyboard
///     when the user starts scrolling.
library;

import 'package:flutter/material.dart';

import 'package:anime_waifu/config/optimized_performance.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PerformanceListView
// ─────────────────────────────────────────────────────────────────────────────

/// Drop-in replacement for [ListView.builder] with performance defaults baked
/// in.
///
/// Use [addRepaintBoundaries] / [addAutomaticKeepAlives] overrides only when
/// you know items are expensive painters (photos grid → set boundaries `true`)
/// or contain form fields that must stay alive (set keepAlives `true`).
class PerformanceListView extends StatelessWidget {
  final int? itemCount;
  final Widget? Function(BuildContext, int) itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final bool reverse;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  /// Set to `true` for image-heavy lists where RepaintBoundary per item pays
  /// off. Default `false` (simple text lists).
  final bool addRepaintBoundaries;

  /// Set to `true` for lists containing form fields. Default `false`.
  final bool addAutomaticKeepAlives;

  const PerformanceListView({
    super.key,
    this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.padding,
    this.reverse = false,
    this.shrinkWrap = false,
    this.physics,
    this.addRepaintBoundaries = false,
    this.addAutomaticKeepAlives = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      padding: padding,
      reverse: reverse,
      shrinkWrap: shrinkWrap,
      physics:
          physics ?? PerformanceConfig.getScrollPhysics(),
      cacheExtent: PerformanceConfig.listCacheExtent,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      addRepaintBoundaries: addRepaintBoundaries,
      addAutomaticKeepAlives: addAutomaticKeepAlives,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PerformanceSliverList
// ─────────────────────────────────────────────────────────────────────────────

/// [SliverList.builder] wrapper equivalent to [PerformanceListView].
///
/// Use inside a [CustomScrollView] that already sets `cacheExtent` and
/// `keyboardDismissBehavior` at the scroll-view level.
class PerformanceSliverList extends StatelessWidget {
  final int itemCount;
  final Widget? Function(BuildContext, int) itemBuilder;
  final bool addRepaintBoundaries;
  final bool addAutomaticKeepAlives;

  const PerformanceSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.addRepaintBoundaries = false,
    this.addAutomaticKeepAlives = false,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      addRepaintBoundaries: addRepaintBoundaries,
      addAutomaticKeepAlives: addAutomaticKeepAlives,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ChatListView
// ─────────────────────────────────────────────────────────────────────────────

/// Specialized list view for chat message feeds.
///
/// Differences from [PerformanceListView]:
///   • `reverse: true` — newest messages appear at the bottom.
///   • Lighter `cacheExtent` (80 dp) — chat renders many complex bubbles; we
///     pre-render fewer off-screen items to save GPU memory.
///   • `addRepaintBoundaries: true` — each bubble has a gradient/shadow that
///     benefits from its own layer.
class ChatListView extends StatelessWidget {
  final int? itemCount;
  final Widget? Function(BuildContext, int) itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;

  const ChatListView({
    super.key,
    required this.itemBuilder,
    this.itemCount,
    this.controller,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      padding: padding,
      reverse: true,
      physics: PerformanceConfig.getScrollPhysics(),
      // Smaller cache extent than the default for chat to reduce GPU pressure.
      cacheExtent: 80.0,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      // Each chat bubble has per-bubble painting (gradient, shadow) — isolate.
      addRepaintBoundaries: true,
      addAutomaticKeepAlives: false,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

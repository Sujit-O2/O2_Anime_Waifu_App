/// AM3 + AM8 — Safe bottom padding + keyboard-aware scroll wrapper.
///
/// Wrap scrollable screen bodies so content never hides behind system
/// gesture bars (AM3) and the keyboard never covers inputs (AM8) by adding
/// `MediaQuery.viewInsets.bottom` padding.
library;

import 'package:anime_waifu/utils/app_ui_constants.dart';
import 'package:flutter/material.dart';

/// Adds SafeArea bottom inset + extra scroll breathing room + keyboard inset.
class SafeBottomScroll extends StatelessWidget {
  final Widget child;
  final double extraBottom;
  final bool keyboardAware;

  const SafeBottomScroll({
    super.key,
    required this.child,
    this.extraBottom = AppSpacing.scrollBottomExtra,
    this.keyboardAware = true,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final bottom = mq.padding.bottom + extraBottom;
    final kb = keyboardAware ? mq.viewInsets.bottom : 0.0;
    return SafeArea(
      top: false,
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: bottom + kb + (kb > 0 ? AppSpacing.keyboardPaddingExtra : 0),
        ),
        child: child,
      ),
    );
  }
}

/// Sliver-adapter: bottom padding for CustomScrollView / ListView usage.
class ScrollBottomPadding extends StatelessWidget {
  final double height;
  const ScrollBottomPadding({
    super.key,
    this.height = AppSpacing.scrollBottomExtra,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: SizedBox(height: height + MediaQuery.paddingOf(context).bottom),
    );
  }
}

/// AM6 — Keep-alive wrapper for TabBarView children with form fields.
///
/// TabBarView lazily disposes off-screen tabs, wiping typed input. Wrap each
/// tab child in [KeepAliveTab] (or mix [KeepAliveTabMixin] into its State)
/// so form state survives tab switches.
library;

import 'package:flutter/material.dart';

/// Wraps [child] so it is kept alive inside TabBarView / PageView.
class KeepAliveTab extends StatefulWidget {
  final Widget child;
  const KeepAliveTab({super.key, required this.child});

  @override
  State<KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Mixin alternative: apply alongside [AutomaticKeepAliveClientMixin] and
/// call `super.build(context)` in `build`.
/// ```dart
/// class _MyTabState extends State<MyTab>
///     with AutomaticKeepAliveClientMixin, KeepAliveTabMixin {
///   @override
///   Widget build(BuildContext context) {
///     super.build(context);
///     return ...;
///   }
/// }
/// ```
mixin KeepAliveTabMixin<T extends StatefulWidget> on State<T> {
  /// Tabs using this mixin always want to stay alive.
  bool get keepTabAlive => true;
}

/// AM15 — Deep-link-safe back navigation scaffold.
///
/// When a screen is the *only* route (opened via deep link / notification),
/// `Navigator.pop` would close the app with a black screen. This wrapper uses
/// [PopScope] + `Navigator.canPop`: if nothing can pop, it routes home
/// (`/` or [fallbackRoute]) instead of popping.
///
/// Also dismisses the keyboard first so back-gesture doesn't leave it open.
library;

import 'package:flutter/material.dart';

class DeepLinkSafeScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final String fallbackRoute;
  final Future<bool> Function()? onBack;

  const DeepLinkSafeScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.backgroundColor,
    this.fallbackRoute = '/',
    this.onBack,
  });

  Future<bool> _handleBack(BuildContext context) async {
    // TODO(Architecture): Migrate FocusManager.instance to DI
FocusManager.instance.primaryFocus?.unfocus();
    if (onBack != null && !(await onBack!())) return false;
    if (!context.mounted) return false;
    if (Navigator.canPop(context)) return true;
    Navigator.of(context).pushReplacementNamed(fallbackRoute);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        appBar: appBar,
        backgroundColor: backgroundColor,
        body: body,
      ),
    );
  }
}

/// Helper for `leading` close buttons on deep-link-safe pages.
Future<void> deepLinkSafePop(BuildContext context,
    {String fallbackRoute = '/'}) async {
  // TODO(Architecture): Migrate FocusManager.instance to DI
FocusManager.instance.primaryFocus?.unfocus();
  if (Navigator.canPop(context)) {
    Navigator.of(context).pop();
  } else {
    Navigator.of(context).pushReplacementNamed(fallbackRoute);
  }
}

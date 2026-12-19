// Copyright (c) 2026 Sujit (Sujit-O2). All Rights Reserved.
// Use of this source code is strictly governed by the proprietary
// license found in the LICENSE file at the root of this repository.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/router/app_router_go.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;
import 'package:anime_waifu/core/widgets/global_safe_area.dart';
import 'package:anime_waifu/core/widgets/status_bar_scrim.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'package:anime_waifu/services/security_privacy/app_lock_service.dart';
import 'package:anime_waifu/widgets/error_boundary.dart';

/// B8: InheritedWidget wrapper that owns the [AppLockWrapper] GlobalKey.
class AppLockScope extends StatefulWidget {
  const AppLockScope({super.key, required this.child});

  final Widget child;

  static AppLockScopeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScopeData>();

  static GlobalKey<AppLockWrapperState> keyOf(BuildContext context) {
    final AppLockScopeData? data = maybeOf(context);
    if (data == null) {
      throw FlutterError(
        'AppLockScope.keyOf() called with a context that does not have an '
        'AppLockScope ancestor.\n'
        'Wrap the subtree that uses the app lock in an AppLockScope.',
      );
    }
    return data.lockKey;
  }

  @override
  State<AppLockScope> createState() => _AppLockScopeState();
}

class _AppLockScopeState extends State<AppLockScope> {
  late final GlobalKey<AppLockWrapperState> _lockKey =
      GlobalKey<AppLockWrapperState>(debugLabel: 'AppLockWrapper');

  // FEAT-SEC-004: persists the concealed flag on backgrounding; the
  // biometric challenge UI itself stays with AppLockWrapper (which already
  // observes resume and calls authenticate()).
  final AppLockLifecycleTracker _lockTracker = AppLockLifecycleTracker();

  @override
  void initState() {
    super.initState();
    _lockTracker.attach();
  }

  @override
  void dispose() {
    _lockTracker.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppLockScopeData(
    lockKey: _lockKey,
    child: AppLockWrapper(key: _lockKey, child: widget.child),
  );
}

class AppLockScopeData extends InheritedWidget {
  const AppLockScopeData({
    super.key,
    required this.lockKey,
    required super.child,
  });

  final GlobalKey<AppLockWrapperState> lockKey;

  @override
  bool updateShouldNotify(covariant AppLockScopeData oldWidget) =>
      oldWidget.lockKey != lockKey;
}

class VoiceAiApp extends StatefulWidget {
  const VoiceAiApp({super.key});

  @override
  State<VoiceAiApp> createState() => _VoiceAiAppState();
}

class _VoiceAiAppState extends State<VoiceAiApp> with WidgetsBindingObserver {
  late final _router = buildAppRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService().attachRouter(_router);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyImmersiveMode();
    });
  }

  @override
  void dispose() {
    NotificationService().attachRouter(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _applyImmersiveMode();
    }
  }

  void _applyImmersiveMode() {
    final keyboardOpen = (View.maybeOf(context)?.viewInsets.bottom ?? 0) > 0;
    unawaited(
      keyboardOpen
          ? StatusBarScrim.applyKeyboardOpenMode()
          : StatusBarScrim.applyImmersiveMode(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();

    if (themeNotifier.value != themeProv.mode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        themeNotifier.value = themeProv.mode;
      });
    }

    return ErrorBoundary(
      child: MaterialApp.router(
        restorationScopeId: 'o2_app',
        onGenerateTitle: (context) => AppLocalizations.of(context).zeroTwo,
        debugShowCheckedModeBanner: false,
        showPerformanceOverlay: false,
        showSemanticsDebugger: false,
        builder: (context, child) {
          // Clamp system font scaling so maxed-out display/font sizes cannot
          // squeeze layouts until words break into stacked letters.
          final mediaQuery = MediaQuery.of(context);
          final clamped = mediaQuery.copyWith(
            textScaler: mediaQuery.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.3,
            ),
          );
          return MediaQuery(
            data: clamped,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: StatusBarScrim.overlayStyle,
              child: DefaultTextStyle(
                style: (DefaultTextStyle.of(context).style).copyWith(
                  decoration: TextDecoration.none,
                  decorationColor: Colors.transparent,
                ),
                child: AppLockScope(
                  child: GlobalSafeArea(
                    top: false,
                    child: StatusBarScrim(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        themeMode: themeProv.materialThemeMode,
        theme: AppThemes.getLightTheme(themeProv.mode),
        darkTheme: AppThemes.getDarkTheme(themeProv.mode),
        routerConfig: _router,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/widgets/global_safe_area.dart';
import 'package:anime_waifu/core/observability/observability_navigator_observer.dart';
import 'package:anime_waifu/screens/chat/chat_home_page.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';
import 'package:anime_waifu/screens/utilities/animated_splash_screen.dart';
import 'package:anime_waifu/screens/auth/auth_guard_screen.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/widgets/error_boundary.dart';

final _observabilityNavigatorObserver = ObservabilityNavigatorObserver();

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

  @override
  Widget build(BuildContext context) =>
      AppLockScopeData(lockKey: _lockKey, child: widget.child);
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

class _VoiceAiAppState extends State<VoiceAiApp> {
  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();

    if (themeNotifier.value != themeProv.mode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        themeNotifier.value = themeProv.mode;
      });
    }

    return ErrorBoundary(
      child: MaterialApp(
        restorationScopeId: 'o2_app',
        onGenerateTitle: (context) => AppLocalizations.of(context).zeroTwo,
        debugShowCheckedModeBanner: false,
        showPerformanceOverlay: false,
        showSemanticsDebugger: false,
        builder: (context, child) =>
            // The launcher runs immersiveSticky and paints its hero behind
            // the top edge; page headers apply their own safe insets as needed.
            GlobalSafeArea(top: false, child: child ?? const SizedBox.shrink()),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        themeMode: themeProv.materialThemeMode,
        theme: AppThemes.getLightTheme(themeProv.mode),
        darkTheme: AppThemes.getDarkTheme(themeProv.mode),
        routes: AppRouter.routes,
        onGenerateRoute: AppRouter.onGenerateRoute,
        navigatorObservers: <NavigatorObserver>[
          _observabilityNavigatorObserver,
        ],
        home: AnimatedSplashScreen(
          nextScreen: AppLockScope(
            child: Builder(
              builder: (BuildContext scopeContext) => AuthGuardScreen(
                child: AppLockWrapper(
                  key: AppLockScope.keyOf(scopeContext),
                  child: Selector<VoiceProvider, bool>(
                    selector: (_, voiceProv) =>
                        voiceProv.isManualMicSession ||
                        voiceProv.isAutoListening,
                    builder: (context, isListening, _) {
                      return LauncherShell(
                        isListening: isListening,
                        chatWidget: const ChatHomePage(),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

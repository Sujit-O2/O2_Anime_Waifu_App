import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/app_bootstrapper.dart';
import 'dart:async';
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/providers/app_providers.dart';
import 'package:anime_waifu/core/providers/auth_gate_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/services/integrations/ai_receptionist_service.dart';
import 'package:anime_waifu/screens/utilities/animated_splash_screen.dart';
// Screens now registered in AppRouter — only keep direct references
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';
// Additional screen imports for part files
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
// Voice call screen removed per user request
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/widgets/gesture_control_overlay.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:provider/provider.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';

import 'package:anime_waifu/screens/utilities/profile_setup_page.dart';

import 'widgets/error_boundary.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;

import 'package:anime_waifu/screens/chat/chat_home_page.dart';

bool _firebaseInitFailed = false;
bool get firebaseInitFailed => _firebaseInitFailed;

/// B1: Single-flight guard so the same fatal crash is never reported twice
/// when both `runZonedGuarded` and `PlatformDispatcher.instance.onError`
/// observe it. The first handler to see a fingerprint reports it via the
/// centralized logger; the second is a no-op.
final Set<String> _reportedFatalFingerprints = {};

String _fatalFingerprint(Object error, StackTrace stack) {
  final String head = stack.toString().split('\n').take(3).join('|');
  final String message = '$error';
  final String shortMessage =
      message.length > 500 ? message.substring(0, 500) : message;
  return '${error.runtimeType}|$shortMessage|$head';
}

/// Returns true the first time an error fingerprint is seen.
bool _markFatalReportedOnce(Object error, StackTrace stack) {
  final String key = _fatalFingerprint(error, stack);
  if (_reportedFatalFingerprints.contains(key)) return false;
  if (_reportedFatalFingerprints.length > 200) {
    _reportedFatalFingerprints.clear();
  }
  _reportedFatalFingerprints.add(key);
  return true;
}

/// Central fatal reporter used by both the zone handler and the
/// `PlatformDispatcher` hook (B1). Keeps the previous behaviour of logging
/// to the in-app viewer (via [AppLogger]) and Crashlytics with `fatal: true`.
/// The dedupe guard is applied by the caller so the same fatal crash is never
/// reported twice (B11: the `PlatformDispatcher` hook also forwards the first
/// sighting to [ErrorHandler]).
void _reportFatalOnce(Object error, StackTrace stack, String source) {
  if (!_markFatalReportedOnce(error, stack)) return;
  _recordFatalToCrashlytics(error, stack, source);
}

/// Logs to the in-app viewer and records the error on Crashlytics as fatal.
/// Kept separate from the dedupe guard so the two entry points
/// ([_reportFatalOnce] and the `PlatformDispatcher` hook) can share it.
void _recordFatalToCrashlytics(
  Object error,
  StackTrace stack,
  String source,
) {
  AppLogger.error(source, '$error', error, stack);
  unawaited(
    FirebaseCrashlytics.instance
        .recordError(error, stack, reason: '[$source] $error', fatal: true)
        .then<void>((_) {}, onError: (Object e, StackTrace s) {}),
  );
}

/// B1: `PlatformDispatcher` hook sharing the same dedupe guard as the zone
/// handler. Installed after [AppBootstrapper.disableRuntimeLogs] so it wraps
/// (rather than being overwritten by) the release handler, with identical
/// reporting semantics plus the guard.
/// B11: the hook is a fatal reporter, so it stays guarded by
/// [_markFatalReportedOnce]; every distinct crash that passes the guard is
/// additionally routed through the centralized [ErrorHandler] (non-fatal,
/// PII-sanitized) instead of being logged only in-process.
void _installDedupedPlatformErrorHandler() {
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    final bool firstReport = _markFatalReportedOnce(error, stack);
    if (firstReport) {
      ErrorHandler.report(error, stack);
      _recordFatalToCrashlytics(error, stack, 'PlatformDispatcher');
    }
    return true;
  };
}

/// B2: Prioritized startup queue — critical services first, deferred work
/// staggered after the first frame. Fire-and-forget so `runApp` is never
/// blocked; the critical group runs concurrently via `Future.wait` so one
/// slow service cannot head-of-line block the others. The deferred group is
/// [AppBootstrapper.bootstrapAllServices], still scheduled from the
/// post-frame callback in [main] to preserve boot ordering.
void _scheduleStartupServices() {
  // Group 0 (critical, concurrent).
  unawaited(() async {
    try {
      await Future.wait(<Future<void>>[
        AiReceptionistService.instance.initialize(),
      ], eagerError: false);
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Bootstrap', 'Critical startup group failed: $e\n$st');
      }
    }
  }());
  // Group 1 (deferred, staggered): currently no extra pre-run tasks. Future
  // non-critical pre-run work belongs here, staggered with a short
  // `Future.delayed` to avoid an I/O thundering herd before the first frame.
}

/// B3: Layout/rendering errors routed through the centralized handler
/// ([ErrorHandler]/[AppLogger] + Crashlytics) instead of a manual
/// `FlutterError.dumpErrorToConsole` dump. Chains to the previous
/// `FlutterError.onError` so framework diagnostics still render.
final Set<String> _reportedLayoutSignatures = {};

bool _isLayoutError(FlutterErrorDetails details) {
  final String signature = details.exceptionAsString().split('\n').first;
  return details.library == 'rendering library' ||
      details.library == 'widgets library' ||
      signature.contains('opacity') ||
      signature.contains('overflow');
}

void _installCentralizedLayoutErrorHandler() {
  final previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (_isLayoutError(details)) {
      final String signature =
          details.exceptionAsString().split('\n').first;
      if (_reportedLayoutSignatures.add(signature)) {
        if (_reportedLayoutSignatures.length > 200) {
          _reportedLayoutSignatures
            ..clear()
            ..add(signature);
        }
        ErrorHandler.report(details.exception, details.stack);
      }
    }
    previous?.call(details);
  };
}


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  AppLog.instance.init();
  _scheduleStartupServices();
  if (kDebugMode) {
    _installCentralizedLayoutErrorHandler();
    AppLogger.debug('Auto', 'O2TRACE: main start');
  }
  try {
    await Firebase.initializeApp();
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase ok');
  } catch (e) {
    _firebaseInitFailed = true;
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase failed: $e');
    if (kDebugMode) AppLogger.debug('Firebase', 'Firebase init failed: $e');
  }
  AppBootstrapper.disableRuntimeLogs();
  _installDedupedPlatformErrorHandler();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: logs disabled');

  // ⚡ PERFORMANCE: Load env + theme FIRST (fast, needed for UI)
  await AppBootstrapper.loadEnvSafely();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: env loaded');
  await AppBootstrapper.restoreThemePreferences();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: theme restored');

  // ⚡ CACHE SharedPreferences once — avoids repeated disk reads across all services
  await PrefsCache.ensureInitialized();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: prefs cached');

  try {
    final packageInfo = await PackageInfo.fromPlatform();
    sl<AppConfig>().appVersion = 'v${packageInfo.version}';
  } catch (e, st) {
    AppLogger.error('Main', 'Caught: $e', e, st);
  }

  // Timezone DB — needed for the World Clock to show correct DST-aware times.
  try {
    tzdata.initializeTimeZones();
  } catch (e, st) {
    AppLogger.error('Timezone', 'initializeTimeZones failed: $e', e, st);
  }

  // ⚡ PERFORMANCE: Run app immediately — don't block on heavy services.
  // B1: kept inside `runZonedGuarded`; the zone handler shares the
  // single-flight guard with the `PlatformDispatcher` hook so a fatal
  // crash is reported once, not twice.
  runZonedGuarded(
    () {
      runApp(
        const AppProviders(child: GestureControlOverlay(child: VoiceAiApp())),
      );
      if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: runApp called');

      // 🔄 DEFERRED: Bootstrap everything else after first frame renders.
      // B10: FCM (`NotificationService.initialize`) moved in here too — it is
      // not needed for the auth gate, so it no longer blocks first paint.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppBootstrapper.bootstrapAllServices().catchError((e, st) {
          if (kDebugMode)
            AppLogger.debug('Bootstrap', 'Service bootstrap failed: $e\n$st');
        });
      });
    },
    (Object error, StackTrace stack) {
      _reportFatalOnce(error, stack, 'Zone');
    },
  );
}

/// B8: InheritedWidget wrapper that owns the [AppLockWrapper] GlobalKey.
///
/// The key used to live in a top-level global, which made the lock widget
/// impossible to swap in tests and forced every consumer to import
/// `main.dart`. It is now created and owned here, so the only way to reach
/// [AppLockWrapperState] is through [AppLockScope.keyOf] — which also allows a
/// different key to be injected by wrapping a subtree in another
/// [AppLockScope].
///
/// Must be placed ABOVE [AppLockWrapper] in the tree (see [_VoiceAiAppState]).
class AppLockScope extends StatefulWidget {
  const AppLockScope({super.key, required this.child});

  final Widget child;

  static AppLockScopeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScopeData>();

  /// The GlobalKey owned by the nearest [AppLockScope] ancestor. Throws when
  /// no scope is above [context] — previously this silently fell back to the
  /// removed top-level global key.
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
  /// `late final` so the key instance is created once and never changes across
  /// rebuilds (which would move the [AppLockWrapper] state).
  late final GlobalKey<AppLockWrapperState> _lockKey =
      GlobalKey<AppLockWrapperState>(debugLabel: 'AppLockWrapper');

  @override
  Widget build(BuildContext context) =>
      AppLockScopeData(lockKey: _lockKey, child: widget.child);
}

/// B8: payload published by [AppLockScope] to its subtree. This is the
/// [InheritedWidget] that carries the GlobalKey.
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
            onGenerateTitle: (context) => AppLocalizations.of(context).zeroTwo,
            debugShowCheckedModeBanner: false,
            showPerformanceOverlay: false,
            showSemanticsDebugger: false,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            themeMode: themeProv.materialThemeMode,
            theme: AppThemes.getLightTheme(themeProv.mode),
            darkTheme: AppThemes.getDarkTheme(themeProv.mode),
            routes: AppRouter.routes,
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: AnimatedSplashScreen(
              // B8: the scope owns the AppLockWrapper GlobalKey and sits above
              // the wrapper and every consumer of it (e.g. ChatHomePage). The
              // Builder gives a context *below* the scope so the key can be
              // resolved while building; AnimatedSplashScreen still swaps its
              // own direct child as before.
              nextScreen: AppLockScope(
                child: Builder(
                  builder: (BuildContext scopeContext) => _FirstLaunchGate(
                    child: AppLockWrapper(
                      key: AppLockScope.keyOf(scopeContext),
                      child: Consumer<VoiceProvider>(
                        builder: (context, voiceProv, _) {
                          return LauncherShell(
                            isListening:
                                voiceProv.isManualMicSession ||
                                voiceProv.isAutoListening,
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

/// B6: shows LoginScreen if user is not authenticated.
/// After login, [AuthGateProvider] flips to [AuthGateState.ready] so subsequent
/// launches go straight to the app. This widget only owns the notifier
/// instance (exposed to its subtree via `ChangeNotifierProvider.value`); every
/// gate decision lives in the provider, so this is a pure renderer for
/// [AuthGateState].
class _FirstLaunchGate extends StatefulWidget {
  final Widget child;
  const _FirstLaunchGate({required this.child});
  @override
  State<_FirstLaunchGate> createState() => _FirstLaunchGateState();
}

class _FirstLaunchGateState extends State<_FirstLaunchGate> {
  late final AuthGateProvider _authGate;

  @override
  void initState() {
    super.initState();
    // `context.read` does not register a dependency, so it is safe in
    // `initState`: SettingsProvider is provided above MaterialApp by
    // AppProviders.
    _authGate = AuthGateProvider(
      settingsProvider: context.read<SettingsProvider>(),
    )..start();
  }

  @override
  void dispose() {
    _authGate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthGateProvider>.value(
      value: _authGate,
      child: Consumer<AuthGateProvider>(
        builder: (context, gate, _) => _buildForState(context, gate.state),
      ),
    );
  }

  Widget _buildForState(BuildContext context, AuthGateState state) {
    switch (state) {
      // #23: Use theme scaffoldBackgroundColor (context available) instead of hardcoded Color(0xFF08000F)/LauncherColors.surfaceDark.
      // LauncherColors.surfaceDark is kept as fallback for non-BuildContext usage (see launcher_colors.dart:29).
      case AuthGateState.loading:
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Center(
            child: CircularProgressIndicator(
              color: WaifuProfiles.current.accentColor,
            ),
          ),
        );
      case AuthGateState.unauthenticated:
        return LoginScreen(onDone: _authGate.onLoginComplete);
      case AuthGateState.onboarding:
        return OnboardingFlow(onComplete: _authGate.onOnboardingComplete);
      case AuthGateState.profileSetup:
        return ProfileSetupPage(onComplete: _authGate.onProfileSetupComplete);
      case AuthGateState.personaSelection:
        return CompanionSelectionPage(
          isStandalone: false,
          onComplete: _authGate.onPersonaComplete,
        );
      case AuthGateState.ready:
        return _buildChild(context);
    }
  }

  Widget _buildChild(BuildContext context) {
    try {
      return widget.child;
    } catch (e, st) {
      AppLogger.info('General', 'FirstLaunchGate child error: $e\n$st');
      return Scaffold(
        // #23: Use Theme instead of hardcoded surfaceDark
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                color: WaifuProfiles.current.accentColor,
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'Something went wrong',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
  }
}

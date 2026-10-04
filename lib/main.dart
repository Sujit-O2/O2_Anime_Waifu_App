import 'package:anime_waifu/core/app_bootstrapper.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'dart:async';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/providers/app_providers.dart';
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
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:provider/provider.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';

import 'package:anime_waifu/screens/utilities/profile_setup_page.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';

import 'widgets/error_boundary.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;

import 'package:anime_waifu/screens/chat/chat_home_page.dart';

bool _firebaseInitFailed = false;
bool get firebaseInitFailed => _firebaseInitFailed;


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  AppLog.instance.init();
  unawaited(AiReceptionistService.instance.initialize());
  if (kDebugMode) {
    AppBootstrapper.installLayoutErrorDump();
    AppLogger.debug('Auto', 'O2TRACE: main start');
  }
  try {
    await Firebase.initializeApp();
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase ok');
    try {
      await NotificationService().initialize();
      if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: FCM initialized');
    } catch (fcmError) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'O2TRACE: FCM init failed: $fcmError');
    }
  } catch (e) {
    _firebaseInitFailed = true;
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase failed: $e');
    if (kDebugMode) AppLogger.debug('Firebase', 'Firebase init failed: $e');
  }
  AppBootstrapper.disableRuntimeLogs();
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
    AppConfig.instance.appVersion = 'v${packageInfo.version}';
  } catch (_) {}

  // Timezone DB — needed for the World Clock to show correct DST-aware times.
  try {
    tzdata.initializeTimeZones();
  } catch (_) {}

  // ⚡ PERFORMANCE: Run app immediately — don't block on heavy services
  runZonedGuarded(
    () {
      runApp(
        const AppProviders(child: GestureControlOverlay(child: VoiceAiApp())),
      );
      if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: runApp called');

      // 🔄 DEFERRED: Bootstrap everything else after first frame renders
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppBootstrapper.bootstrapAllServices().catchError((e, st) {
          if (kDebugMode)
            AppLogger.debug('Bootstrap', 'Service bootstrap failed: $e\n$st');
        });
      });
    },
    (error, stack) {
      // Catch async errors thrown inside the zone so they appear in the log
      // viewer (works in release mode too).
      AppLog.instance.record(LogLevel.error, 'Zone', '$error\n$stack');
    },
  );
}

final GlobalKey<AppLockWrapperState> appLockKey =
    GlobalKey<AppLockWrapperState>();

/// InheritedWidget wrapper for [AppLockWrapperState] — preferred over direct
/// GlobalKey access in new code. Allows Provider/testing injection.
class AppLockScope extends InheritedWidget {
  final GlobalKey<AppLockWrapperState> lockKey;
  const AppLockScope({super.key, required this.lockKey, required super.child});
  static AppLockScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScope>();
  static GlobalKey<AppLockWrapperState> keyOf(BuildContext context) =>
      maybeOf(context)?.lockKey ?? appLockKey;
  @override
  bool updateShouldNotify(covariant AppLockScope oldWidget) =>
      oldWidget.lockKey != lockKey;
}

class VoiceAiApp extends StatefulWidget {
  const VoiceAiApp({super.key});

  @override
  State<VoiceAiApp> createState() => _VoiceAiAppState();
}

class _VoiceAiAppState extends State<VoiceAiApp> {
  bool _themeSynced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncThemeNotifiers();
  }

  void _syncThemeNotifiers() {
    final themeProv = context.read<ThemeProvider>();
    final newMode = themeProv.mode;
    if (themeNotifier.value != newMode) themeNotifier.value = newMode;
    _themeSynced = true;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProv, _) {
        if (!_themeSynced) _syncThemeNotifiers();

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
              nextScreen: _FirstLaunchGate(
                child: AppLockWrapper(
                  key: appLockKey,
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
        );
      },
    );
  }
}

/// Shows LoginScreen if user is not authenticated.
/// After login, sets a flag so subsequent launches go straight to the app.
class _FirstLaunchGate extends StatefulWidget {
  final Widget child;
  const _FirstLaunchGate({required this.child});
  @override
  State<_FirstLaunchGate> createState() => _FirstLaunchGateState();
}

class _FirstLaunchGateState extends State<_FirstLaunchGate> {
  bool? _ready;
  bool _profileSetupChecked = false;
  bool _profileSetupNeeded = false;
  bool _onboardingChecked = false;
  bool _onboardingNeeded = false;
  bool _personaChecked = false;
  bool _needsPersona = false;
  StreamSubscription<User?>? _authSub;
  bool _checkingAuth = false;

  @override
  void initState() {
    super.initState();
    // Listen for auth state changes (sign in/sign out)
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted) return;
      _checkAuth();
    });
    _checkAuth();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    if (_checkingAuth) return;
    _checkingAuth = true;
    try {
      final user = FirebaseAuth.instance.currentUser;
      final settingsProv = context.read<SettingsProvider>();
      if (user == null) {
        if (mounted)
          setState(() {
            _ready = true;
            _profileSetupChecked = true;
            _profileSetupNeeded = false;
            _onboardingChecked = true;
            _onboardingNeeded = false;
            _personaChecked = true;
            _needsPersona = false;
          });
        return;
      }
      // Load profile from Firestore/local cache BEFORE checking setup status
      await UserProfileService.instance.load();
      // Check if profile setup is needed
      final setupComplete = await UserProfileService.instance.isSetupComplete();
      AppLogger.info(
        'Profile',
        'Profile setup complete: $setupComplete, name: "${UserProfileService.instance.name}"',
      );
      final onboardingDone = settingsProv.onboardingCompleted;
      // Check if a persona/companion has been selected
      final selectedPersona =
          PrefsCache.instance.getString(PrefsKeys.selectedPersona) ?? '';
      if (!mounted) return;
      setState(() {
        _ready = true;
        _profileSetupNeeded = !setupComplete;
        _profileSetupChecked = true;
        _onboardingNeeded = !onboardingDone;
        _onboardingChecked = true;
        _personaChecked = true;
        _needsPersona = selectedPersona.isEmpty;
      });
    } catch (e) {
      AppLogger.info('Auth', 'Auth check error: $e');
      if (mounted)
        setState(() {
          _ready = true;
          _profileSetupChecked = true;
          _onboardingChecked = true;
          _personaChecked = true;
        });
    } finally {
      _checkingAuth = false;
    }
  }

  void _onLoginDone() {
    if (!mounted) return;
    setState(() {});
  }

  void _onPersonaComplete() {
    if (mounted) setState(() => _needsPersona = false);
  }

  void _onOnboardingComplete() {
    final settingsProv = context.read<SettingsProvider>();
    settingsProv.completeOnboarding();
    if (mounted)
      setState(() {
        _onboardingNeeded = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    if (_ready != true) {
      // #23: Use theme scaffoldBackgroundColor (context available) instead of hardcoded Color(0xFF08000F)/LauncherColors.surfaceDark.
      // LauncherColors.surfaceDark is kept as fallback for non-BuildContext usage (see launcher_colors.dart:29).
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(
            color: WaifuProfiles.current.accentColor,
          ),
        ),
      );
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return LoginScreen(onDone: _onLoginDone);
    }
    // Show onboarding if needed
    if (_onboardingChecked && _onboardingNeeded) {
      return OnboardingFlow(onComplete: _onOnboardingComplete);
    }
    // Show profile setup if needed
    if (_profileSetupChecked && _profileSetupNeeded) {
      return ProfileSetupPage(
        onComplete: () {
          if (mounted) setState(() => _profileSetupNeeded = false);
        },
      );
    }
    // Show companion/persona selection if no persona chosen yet
    if (_personaChecked && _needsPersona) {
      return CompanionSelectionPage(
        isStandalone: false,
        onComplete: _onPersonaComplete,
      );
    }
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

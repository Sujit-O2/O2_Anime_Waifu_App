import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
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
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/utilities_core/geofencing_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/mega_powerful_services_orchestrator.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';

import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    show callbackDispatcher;
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/screens/home/launcher_shell.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';
import 'package:anime_waifu/services/utilities_core/geo_intelligence_service.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/widgets/gesture_control_overlay.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';

import 'package:anime_waifu/screens/utilities/profile_setup_page.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/lazy_service_loader.dart';

import 'widgets/error_boundary.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier, defaultThemeMode;
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

import 'package:anime_waifu/screens/chat/chat_home_page.dart';

bool _firebaseInitFailed = false;
bool get firebaseInitFailed => _firebaseInitFailed;

const Set<AppThemeMode> _activeThemeModes = {
  AppThemeMode.zeroTwo,
  AppThemeMode.cyberPhantom,
  AppThemeMode.velvetNoir,
  AppThemeMode.toxicVenom,
  AppThemeMode.astralDream,
  AppThemeMode.infernoCore,
  AppThemeMode.arcticBlade,
  AppThemeMode.goldenEmperor,
  AppThemeMode.phantomViolet,
  AppThemeMode.oceanAbyss,
};

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  AppLog.instance.init();
  unawaited(AiReceptionistService.instance.initialize());
  if (kDebugMode) {
    _installLayoutErrorDump();
    debugPrint('O2TRACE: main start');
  }
  try {
    await Firebase.initializeApp();
    if (kDebugMode) debugPrint('O2TRACE: firebase ok');
    try {
      await NotificationService().initialize();
      if (kDebugMode) debugPrint('O2TRACE: FCM initialized');
    } catch (fcmError) {
      if (kDebugMode) debugPrint('O2TRACE: FCM init failed: $fcmError');
    }
  } catch (e) {
    _firebaseInitFailed = true;
    if (kDebugMode) debugPrint('O2TRACE: firebase failed: $e');
    if (kDebugMode) AppLogger.debug('Firebase', 'Firebase init failed: $e');
  }
  _disableRuntimeLogs();
  if (kDebugMode) debugPrint('O2TRACE: logs disabled');

  // ⚡ PERFORMANCE: Load env + theme FIRST (fast, needed for UI)
  await _loadEnvSafely();
  if (kDebugMode) debugPrint('O2TRACE: env loaded');
  await _restoreThemePreferences();
  if (kDebugMode) debugPrint('O2TRACE: theme restored');

  // ⚡ CACHE SharedPreferences once — avoids repeated disk reads across all services
  await PrefsCache.ensureInitialized();
  if (kDebugMode) debugPrint('O2TRACE: prefs cached');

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
      runApp(const AppProviders(child: GestureControlOverlay(child: VoiceAiApp())));
      if (kDebugMode) debugPrint('O2TRACE: runApp called');

      // 🔄 DEFERRED: Bootstrap everything else after first frame renders
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _bootstrapAllServices().catchError((e, st) {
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

Future<void> _bootstrapAllServices() async {
  // Initialize get_it DI container first
  try {
    await di.initServiceLocator();
    if (kDebugMode) AppLogger.debug('Bootstrap', 'DI container initialized');
  } catch (e) {
    if (kDebugMode)
      AppLogger.debug('Bootstrap', 'DI container init failed: $e');
  }
  _registerLazyPlatformServices();
  await LazyServiceLoader.initCritical(
      const ['workmanager', 'smartNotification']);
  unawaited(proactive_worker.ensureProactiveBackgroundHealthy());
  unawaited(_runDailyStorageMaintenance());

  unawaited(
    HomeWidgetService.updateQuoteWidget(QuoteService.getDailyQuote())
        .catchError((Object e, StackTrace st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'Quote widget bootstrap failed: $e\n$st');
    }),
  );
  unawaited(
    _refreshAllWidgets().catchError((Object e, StackTrace st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'Widget bootstrap failed: $e\n$st');
    }),
  );

  // Heavy orchestrator — fully deferred, never blocks UI
  unawaited(() async {
    try {
      await PerformanceMonitoringService.logAppLaunch();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'PerformanceMonitoring failed: $e');
    }
    // ⚡ Adaptive performance engine — battery/frame-aware quality scaling
    try {
      await AdaptivePerformanceEngine().initialize();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'AdaptivePerformanceEngine failed: $e');
    }
    // 📍 Geo Intelligence — location clustering, geo-fencing, heatmaps
    try {
      await GeoIntelligenceService().initialize();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'GeoIntelligenceService failed: $e');
    }
    // Android Bridge — event stream for native → Flutter communication
    try {
      await AndroidBridge.instance.initialize();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'AndroidBridge init failed: $e');
    }
    // 📞 Call Monitor — AI auto-SMS on missed calls (native service handles detection)
    try {
      await CallMonitorService.instance.initialize();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Bootstrap', 'CallMonitor failed: $e');
    }
    try {
      final orchestrator = MegaPowerfulServicesOrchestrator();
      await orchestrator.initializeAll();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Orchestrator', 'init failed: $e');
    }
  }());
}

Future<void> _loadEnvSafely() async {
  // Try loading from Flutter assets first (works in release APK)
  try {
    await dotenv.load(fileName: '.env');
    if (kDebugMode) AppLogger.debug('Env', 'Loaded from assets');
    return;
  } catch (e) {
    if (kDebugMode) AppLogger.debug('Env', 'Asset load failed: $e');
  }
  // Fallback: load from file system (works in debug on device)
  try {
    await dotenv.load(fileName: '.env', mergeWith: Platform.environment);
    if (kDebugMode) AppLogger.debug('Env', 'Loaded with platform merge');
  } catch (e) {
    if (kDebugMode) AppLogger.debug('Env', 'All load attempts failed: $e');
  }
}

Future<void> _restoreThemePreferences() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(PrefsKeys.appThemeIndex) ?? 0;

    final savedTheme = AppThemeMode.values[index % AppThemeMode.values.length];

    if (_activeThemeModes.contains(savedTheme)) {
      themeNotifier.value = savedTheme;
    } else {
      themeNotifier.value = defaultThemeMode;
      await prefs.setInt(
        PrefsKeys.appThemeIndex,
        AppThemeMode.values.indexOf(defaultThemeMode),
      );
    }
  } catch (e, st) {
    if (kDebugMode)
      AppLogger.debug('Theme', 'Failed to restore theme preferences: $e\n$st');
  }
}

/// Debug-only: re-dumps the FULL widget tree (with the culprit widget named)
/// for the first occurrence of each unique layout/render error, wrapped in
/// findable markers. Flutter only prints the tree once per error type, and
/// that first block can scroll out of the terminal — this guarantees we can
/// always recover it.
void _installLayoutErrorDump() {
  final originalOnError = FlutterError.onError;
  final seen = <String>{};
  FlutterError.onError = (details) {
    final signature = details.exceptionAsString().split('\n').first;
    if (details.library == 'rendering library' ||
        details.library == 'widgets library' ||
        signature.contains('opacity') ||
        signature.contains('overflow')) {
      if (seen.add(signature)) {
        debugPrint('══════ [LAYOUT-DUMP] $signature ══════');
        FlutterError.dumpErrorToConsole(details);
        debugPrint('══════ [LAYOUT-DUMP] END ══════');
      }
    }
    originalOnError?.call(details);
  };
}

void _disableRuntimeLogs() {
  // In debug mode, keep Flutter's default error handling so broken widgets
  // show the red error screen with full details — this makes it possible to
  // identify and fix the underlying exceptions. Only suppress errors in
  // release mode where we want the app to keep running gracefully.
  if (!kDebugMode) {
    FlutterError.onError = (details) {
      final sanitizedMessage = PiiSanitizer.sanitize(details.exceptionAsString());
      AppLogger.error('FlutterError', sanitizedMessage, details.exception, details.stack);
      unawaited(FirebaseCrashlytics.instance.recordError(details.exception, details.stack, reason: sanitizedMessage, fatal: true));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      final sanitizedMessage = PiiSanitizer.sanitize('$error');
      AppLogger.error('PlatformError', sanitizedMessage, error, stack);
      unawaited(FirebaseCrashlytics.instance.recordError(error, stack, reason: sanitizedMessage, fatal: true));
      return true;
    };
    ErrorWidget.builder = (details) {
      AppLogger.error('ErrorWidget', '${details.exception}', details.exception, details.stack);
      return Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0030).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.25)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_rounded,
                color: Colors.pinkAccent, size: 18),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Widget unavailable',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ),
          ],
        ),
      );
    };
  }
}

Future<void> _runDailyStorageMaintenance() async {
  const lastRunKey = 'storage_maintenance_last_run_epoch_ms';
  const lastResultKey = 'storage_maintenance_last_result';
  const minIntervalMs = 24 * 60 * 60 * 1000;
  try {
    final prefs = PrefsCache.instance;
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastRun = prefs.getInt(lastRunKey) ?? 0;
    if (now - lastRun < minIntervalMs) return;

    final cacheManager = ImageCacheManager();
    await cacheManager.initialize();
    cacheManager.cleanupExpiredCache();
    final tempDir = await getTemporaryDirectory();
    await _pruneOldTempFiles(tempDir, maxAge: const Duration(days: 7));
    await prefs.setInt(lastRunKey, now);
    await prefs.setString(lastResultKey, 'ok');
  } catch (e, st) {
    if (kDebugMode)
      AppLogger.debug('Storage', 'Daily storage maintenance failed: $e\n$st');
    try {
      final prefs = PrefsCache.instance;
      await prefs.setString(lastResultKey, 'error: $e');
    } catch (e2) {
      if (kDebugMode)
        AppLogger.debug('StorageMaintenance', 'Failed to record error: $e2');
    }
  }
}

Future<void> _pruneOldTempFiles(
  Directory dir, {
  required Duration maxAge,
}) async {
  final now = DateTime.now();
  final entities = await dir.list(recursive: true, followLinks: false).toList();
  for (final entity in entities) {
    if (entity is! File) continue;
    try {
      final stat = await entity.stat();
      final age = now.difference(stat.modified);
      if (age > maxAge) {
        await entity.delete();
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('StorageMaintenance', 'Temp file delete failed: $e');
    }
  }
}

void _registerLazyPlatformServices() {
  LazyServiceLoader.register('musicPlayer', () async {
    try {
      await MusicPlayerService.initHandler();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'AudioService bootstrap failed: $e\n$st');
    }
  });

  LazyServiceLoader.register('homeWidget', () async {
    try {
      await HomeWidgetService.initialize();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'HomeWidget bootstrap failed: $e\n$st');
    }
  });

  LazyServiceLoader.register('geofencing', () async {
    try {
      await GeofencingService.initialize();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'Geofencing bootstrap failed: $e\n$st');
    }
  });

  LazyServiceLoader.register('smartNotification', () async {
    try {
      await SmartNotificationService.instance.recordAppOpen();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'SmartNotification bootstrap failed: $e');
    }
  });
  LazyServiceLoader.register('reminderService', () async {
    try {
      ReminderService.instance.restoreActiveReminders();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'ReminderService restore failed: $e');
    }
  });

  LazyServiceLoader.register('workmanager', () async {
    try {
      Workmanager().initialize(
        callbackDispatcher,
        isInDebugMode: false,
      );
      // Auto-enable background proactive on every startup
      final prefs = PrefsCache.instance;
      await prefs.setBool('true_background_proactive_enabled', true);
      await proactive_worker.configureProactiveBackgroundTask(enabled: true);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'Workmanager bootstrap failed: $e');
    }
  });
}

/// Fetches weather directly from OpenWeatherMap and pushes to widget
Future<void> _refreshWeatherWidget() async {
  if (!WeatherService.isConfigured) {
    AppLogger.info('Weather', 'OPENWEATHER_API_KEY not set, skipping');
    return;
  }
  try {
    // Call API directly to get structured JSON instead of parsing formatted string
    final apiKey =
        dotenv.env['OPENWEATHER_API_KEY']?.replaceAll('"', '').trim() ?? '';
    if (apiKey.isEmpty) return;
    final uri = Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather?q=${Defaults.defaultCity}&appid=$apiKey&units=metric&lang=en');
    final res = await secureHttpClient.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final main = data['main'] as Map<String, dynamic>?;
      final weatherList = (data['weather'] as List<dynamic>?);
      final weather = (weatherList != null && weatherList.isNotEmpty)
          ? weatherList.first as Map<String, dynamic>?
          : null;
      final temp = main?['temp']?.toStringAsFixed(0) ?? '?';
      final desc = weather?['description'] ?? 'unknown';
      // Capitalize first letter of description
      final descCap = desc.toString().isNotEmpty
          ? '${desc.toString()[0].toUpperCase()}${desc.toString().substring(1)}'
          : 'Unknown';
      await HomeWidgetService.updateWeather('$temp°C', descCap);
      if (kDebugMode)
        AppLogger.debug('Weather', 'Widget updated: $temp°C, $descCap');
    } else {
      if (kDebugMode)
        AppLogger.debug('Weather', 'API returned ${res.statusCode}');
      await HomeWidgetService.updateWeather('--°', 'Unable to fetch');
    }
  } catch (e) {
    if (kDebugMode) AppLogger.debug('Weather', 'Widget refresh error: $e');
  }
}

/// Refreshes ALL widget data — called on startup and periodically
Future<void> _refreshAllWidgets() async {
  // Weather
  await _refreshWeatherWidget();
  // Streak & Mood
  try {
    final svc = AffectionService.instance;
    final levelName = svc.levelName;
    // Map-based emoji lookup instead of nested ternary chain
    final emoji = ['💍', '🥂', '💕', '💖', '💞', '👑']
            .where((e) => levelName.contains(e))
            .firstOrNull ??
        '♾️';
    await HomeWidgetService.updateStreakAndMood(
      svc.streakDays,
      levelName,
      emoji,
    );
  } catch (e) {
    if (kDebugMode)
      AppLogger.debug('Widgets', 'Streak/Mood widget update error: $e');
  }
  // Affection
  try {
    await HomeWidgetService.updateAffectionWidget();
  } catch (e) {
    if (kDebugMode)
      AppLogger.debug('Widgets', 'Affection widget update error: $e');
  }
  // Quote
  try {
    await HomeWidgetService.updateQuoteWidget(QuoteService.getDailyQuote());
  } catch (e) {
    if (kDebugMode) AppLogger.debug('Widgets', 'Quote widget update error: $e');
  }
}

/// #49 GlobalKey at top-level — intentional for [AppLockWrapper] imperative access
/// (e.g. `appLockKey.currentState?.updateLockStatus()` from background callbacks).
/// Prefer [AppLockScope] (InheritedWidget below) for widget-tree access in tests;
/// `appLockKey` is retained for legacy imperative call-sites and is test-replaceable
/// by injecting a different key via [AppLockScope].
/// For testing: wrap test widget with `AppLockScope` or override `appLockKey` via
/// `AppLockScope.maybeOf(context)` fallback. See [#49 InheritedWidget migration].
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
                        isListening: voiceProv.isManualMicSession ||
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
      AppLogger.info('Profile',
          'Profile setup complete: $setupComplete, name: "${UserProfileService.instance.name}"');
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
        body:
            Center(child: CircularProgressIndicator(color: WaifuProfiles.current.accentColor)),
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
              Icon(Icons.error_outline,
                  color: WaifuProfiles.current.accentColor, size: 48),
              const SizedBox(height: 16),
              const Text('Something went wrong',
                  style: TextStyle(color: Colors.white)),
              const SizedBox(height: 8),
              Text(e.toString(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      );
    }
  }
}


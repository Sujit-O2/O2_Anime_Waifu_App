import 'package:anime_waifu/core/config/error_logging_config.dart';
import 'package:anime_waifu/app.dart';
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
import 'package:anime_waifu/core/router/app_info_cache.dart';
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
import 'package:anime_waifu/core/analytics/crashlytics_keys.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/core/widgets/app_state_factory.dart';
import 'package:anime_waifu/core/widgets/global_safe_area.dart';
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
/// when both `runZonedGuarded` and `// TODO(Architecture): Migrate PlatformDispatcher.instance to DI
PlatformDispatcher.instance.onError`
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
        .then<void>(
          (_) {},
          // A Crashlytics outage must not silently swallow the report: the
          // failure is still recorded in the in-app log viewer.
          onError: (Object e, StackTrace s) =>
              AppLogger.warn('Crashlytics', 'recordError failed: $e', e, s),
        ),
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
  // TODO(Architecture): Migrate PlatformDispatcher.instance to DI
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
      AppLogger.error('Bootstrap.preRun', error: e, stackTrace: st);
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
  // TODO(Architecture): Migrate AppLog.instance to DI
AppLog.instance.init();
  _scheduleStartupServices();
  if (kDebugMode) {
    ErrorLoggingConfig.installCentralizedLayoutErrorHandler();
    AppLogger.debug('Auto', 'O2TRACE: main start');
  }
  try {
    await Firebase.initializeApp();
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase ok');
  } catch (e, st) {
    // Offline-first: the app keeps booting on the locally cached data; the
    // failure is recorded instead of being hidden behind a debug-only log.
    _firebaseInitFailed = true;
    AppLogger.warn('Firebase', 'Firebase init failed: $e', e, st);
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase failed: $e');
  }
  ErrorLoggingConfig.configure();
  
  // AL37: production-ready error screens (release keeps the branded screen
  // instead of Flutter's grey box; debug keeps red screens for diagnostics).
  // The factory reports through ErrorHandler with StackTrace (AL41).
  ErrorHandlerLog.bind(ErrorHandler.report);
  if (!kDebugMode) installProductionErrorWidget();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: logs disabled');

  // ⚡ PERFORMANCE: Load env + theme FIRST (fast, needed for UI)
  await AppBootstrapper.loadEnvSafely();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: env loaded');
  await AppBootstrapper.restoreThemePreferences();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: theme restored');

  // ⚡ CACHE SharedPreferences once — avoids repeated disk reads across all services
  await PrefsCache.ensureInitialized();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: prefs cached');

  // N1: single app-lifetime PackageInfo lookup. Warmed here (and awaited below
  // for AppConfig) so UI that needs the version never pays for the platform
  // channel round-trip itself.
  warmAppInfo();
  try {
    final packageInfo = await appPackageInfo();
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
      // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.addPostFrameCallback((_) {
        AppBootstrapper.bootstrapAllServices().catchError((Object e, StackTrace st) {
          AppLogger.warn('Bootstrap', 'Service bootstrap failed: $e', e, st);
        });
        // AL39: attach persona/offline context to every crash report.
        safeUnawaited(
          () => CrashlyticsKeys.setAppContext(
            personaId: WaifuProfiles.currentId(),
            offlineMode: _firebaseInitFailed,
            themeModeName: themeNotifier.value.name,
          ),
          context: 'Main.crashlyticsKeys',
        );
      });
    },
    (Object error, StackTrace stack) {
      ErrorLoggingConfig.reportFatalOnce(error, stack, 'Zone');
    },
  );
}


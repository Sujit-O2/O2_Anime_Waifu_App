// Copyright (c) 2026 Sujit (Sujit-O2). All Rights Reserved.
// Use of this source code is strictly governed by the proprietary
// license found in the LICENSE file at the root of this repository.

import 'package:anime_waifu/core/config/error_logging_config.dart';
import 'package:anime_waifu/app.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/security/privacy_guard.dart';
import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:anime_waifu/core/app_bootstrapper.dart';
import 'dart:async';

import 'package:anime_waifu/core/providers/app_providers.dart';
import 'package:anime_waifu/core/router/app_info_cache.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';
import 'package:anime_waifu/services/integrations/ai_receptionist_service.dart';
import 'package:anime_waifu/services/launcher/launcher_search_service.dart';
// Voice call screen removed per user request
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/unawaited_handler.dart' as async_utils;
import 'package:anime_waifu/widgets/gesture_control_overlay.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/core/analytics/crashlytics_keys.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/error_handler.dart';
import 'package:anime_waifu/core/widgets/app_state_factory.dart';
import 'package:anime_waifu/core/widgets/status_bar_scrim.dart';
import 'package:anime_waifu/core/state/app_state_lifecycle_coordinator.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;

bool _firebaseInitFailed = false;
bool get firebaseInitFailed => _firebaseInitFailed;

/// B2: Prioritized startup queue — critical services first, deferred work
/// staggered after the first frame. Fire-and-forget so `runApp` is never
/// blocked; the critical group runs concurrently via `Future.wait` so one
/// slow service cannot head-of-line block the others. The deferred work is
/// now BOOT-011 staged (see [AppBootstrapper]): Stage A
/// (`bootstrapCriticalServices`) fires right after the first usable frame,
/// Stage B (`bootstrapDeferredServices`) after a short
/// [AppBootstrapper.stageBDelay] breather; both still run from the
/// post-frame callback in [main] to preserve boot ordering.
void _scheduleStartupServices() {
  // Group 0 (critical, concurrent).
  unawaited(() async {
    try {
      await Future.wait(<Future<void>>[
        AiReceptionistService.instance.initialize(),
      ], eagerError: false);
    } catch (e, st) {
      AppLogger.error('Bootstrap.preRun', '', e, st);
    }
  }());
  // Group 1 (deferred, staggered): no extra pre-run tasks — the staged
  // deferred bootstrap (Stage A → Stage B) is chained from the post-frame
  // callback in [main] with the same 5s measurement budget the single-pass
  // path used, so first paint never waits on bootstrap work. Future
  // non-critical pre-run work belongs here, staggered with a short
  // `Future.delayed` to avoid an I/O thundering herd before the first frame.
}

Future<void> main() async {
  final startupTimer = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();
  AppStateLifecycleCoordinator.instance.init();
  await PrivacyGuard.instance.init();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await StatusBarScrim.applyImmersiveMode();
  AppLog.instance.init();
  _scheduleStartupServices();
  if (kDebugMode) {
    ErrorLoggingConfig.installCentralizedLayoutErrorHandler();
    AppLogger.debug('Auto', 'O2TRACE: main start');
  }
  // FEAT-SEC-002: prefs must be readable before Firebase so a persisted
  // zero-telemetry choice can disable Crashlytics collection at boot.
  // (Idempotent — the later ensureInitialized() call is a no-op.)
  await PrefsCache.ensureInitialized();
  await PrivacyModeService.instance.init();
  try {
    await Firebase.initializeApp();
    if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: firebase ok');
    await CrashlyticsReporter.setCollectionEnabled(
      !PrivacyModeService.instance.isEnabled &&
          PrivacyGuard.instance.isConsentGiven(PrivacyFeature.crashReporting),
    );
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
  if (!kDebugMode) {
    installProductionErrorWidget();
    AppBootstrapper.disableRuntimeLogs();
  }
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: logs disabled');

  // ⚡ PERFORMANCE: Load env + theme FIRST (fast, needed for UI)
  await AppBootstrapper.loadEnvSafely();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: env loaded');

  // ⚡ CACHE SharedPreferences once — avoids repeated disk reads across all services
  await PrefsCache.ensureInitialized();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: prefs cached');

  await AppBootstrapper.restoreThemePreferences();
  if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: theme restored');

  // N1: single app-lifetime PackageInfo lookup. Warmed here (and awaited below
  // for AppConfig) so UI that needs the version never pays for the platform
  // channel round-trip itself.
  warmAppInfo();
  unawaited(LauncherSearchService.instance.preloadApps());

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
        startupTimer.stop();
        AppLogger.event(
          category: 'startup',
          name: 'first_frame.rendered',
          level: startupTimer.elapsed > const Duration(seconds: 3)
              ? LogLevel.warn
              : LogLevel.info,
          fields: <String, Object?>{
            'durationMs': startupTimer.elapsedMilliseconds,
            'budgetMs': 3000,
            'overBudget': startupTimer.elapsed > const Duration(seconds: 3),
          },
        );
        async_utils.safeUnawaitedFn<void>(() async {
          try {
            await AppLogger.measure<void>(
              category: 'startup',
              operation: 'deferred_bootstrap',
              action: () async {
                // BOOT-011: Stage A (critical, first usable frame — router
                // ready, DI, tz/appVersion, init-critical lazy services)
                // runs immediately; Stage B (everything else) waits behind
                // a short delay so the first frames are not competing with
                // the deferred bootstrap for the isolate.
                await AppBootstrapper.bootstrapCriticalServices();
                await Future<void>.delayed(AppBootstrapper.stageBDelay);
                await AppBootstrapper.bootstrapDeferredServices();
              },
              budget: const Duration(seconds: 5),
            );
          } catch (e) {
            // The measurement records the failure; keep deferred boot non-fatal.
          }
        }, context: 'Bootstrap.services');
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

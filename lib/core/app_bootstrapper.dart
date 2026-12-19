import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    show callbackDispatcher;
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:anime_waifu/core/observability/crashlytics_reporter.dart';
import 'package:workmanager/workmanager.dart';

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/services/storage_maintenance_service.dart';
import 'package:anime_waifu/core/services/widget_refresh_coordinator.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/lazy_service_loader.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/geofencing_service.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';
import 'package:anime_waifu/services/utilities_core/geo_intelligence_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:anime_waifu/services/utilities_core/mega_powerful_services_orchestrator.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier, defaultThemeMode;
import 'package:anime_waifu/config/app_themes.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:anime_waifu/core/router/app_info_cache.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/smart_features/morning_briefing_service.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:anime_waifu/utils/tts.dart';

class AppBootstrapper {
  /// BOOT-011 Stage A — the lazy services that must be registered and
  /// initialized as part of the first-usable-frame critical path.
  static const List<String> stageACriticalLazyServices = <String>[
    'workmanager',
    'smartNotification',
  ];

  /// BOOT-011 — breathing room between Stage A and Stage B so the first
  /// frames render without competing with the deferred bootstrap work.
  static const Duration stageBDelay = Duration(milliseconds: 400);

  /// BOOT-011 Stage A (critical first-frame budget): router-ready signal, DI
  /// container, timezone/app-version warmup, lazy platform service
  /// registration and the init-critical lazy services only. Everything
  /// non-critical lives in [bootstrapDeferredServices].
  ///
  /// Failure behavior is unchanged from pre-staging: DI init failures are
  /// caught here; lazy loader failures are caught by their own registered
  /// closures in [registerLazyPlatformServices].
  static Future<void> bootstrapCriticalServices() async {
    // K1: this method is scheduled from a post-frame callback in `main.dart`,
    // so the root `MaterialApp` is already mounted and its Navigator can accept
    // a push. Signalling here unblocks `NotificationService`'s cold-start
    // notification drain immediately (its 5s fail-safe timeout still applies if
    // this bootstrap never runs). Idempotent, so warm starts are harmless.
    NotificationService().signalRouterReady();

    // Initialize get_it DI container first (must stay on the critical path —
    // the chat screen resolves services via `di.sl`).
    try {
      await di.initServiceLocator();
      if (kDebugMode) AppLogger.debug('Bootstrap', 'DI container initialized');

      try {
        tzdata.initializeTimeZones();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'initializeTimeZones failed: $e\n$st');
      }

      try {
        final packageInfo = await appPackageInfo();
        di.sl<AppConfig>().appVersion = 'v${packageInfo.version}';
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'appPackageInfo failed: $e\n$st');
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'DI container init failed: $e\n$st');
    }
    registerLazyPlatformServices();
    await LazyServiceLoader.initCritical(stageACriticalLazyServices);

    // Android Bridge + Call Monitor are lightweight (channel handler + stream
    // subscriptions) but time-critical: missed-call events arriving before
    // the deferred stage runs would be dropped by the broadcast controller
    // while native suppresses its fallback SMS. A hung heavy service in the
    // deferred chain must never be able to block these subscriptions.
    try {
      await AndroidBridge.instance.initialize();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'AndroidBridge init failed: $e\n$st');
    }
    try {
      await CallMonitorService.instance.initialize();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'CallMonitor failed: $e\n$st');
    }
  }

  /// BOOT-011 Stage B (deferred, after first paint + [stageBDelay]):
  /// proactive background health, storage maintenance, widgets, FCM and the
  /// heavy orchestrator chain. Every item keeps its pre-staging try/catch (or
  /// `safeUnawaited`/`catchError` guard) so a Stage B failure can never crash
  /// startup. Work is identical to the pre-BOOT-011 single-pass bootstrap —
  /// only the start time moved.
  static Future<void> bootstrapDeferredServices() async {
    safeUnawaited(
      () => AutonomousCompanionEngine.instance.initialize(),
      context: 'Bootstrap.companionEngine',
    );

    // Voice warmup: initialise the platform TTS engine and the STT recorder
    // up-front so the first tap on the mic / first spoken reply is not stuck
    // behind engine init and voice discovery.
    safeUnawaited(
      () => di.sl<TtsService>().warmUp(),
      context: 'Bootstrap.ttsWarmUp',
    );
    safeUnawaited(
      () => di.sl<SpeechService>().warmUp(),
      context: 'Bootstrap.sttWarmUp',
    );

    // AL19: fire-and-forget with guaranteed error reporting (never raw
    // `unawaited` for fallible futures).
    safeUnawaited(
      () => proactive_worker.ensureProactiveBackgroundHealthy(),
      context: 'Bootstrap.proactive',
    );
    // Morning briefing: the background isolate cannot post notifications
    // (no platform context), so the app posts it on first start instead.
    safeUnawaited(
      () => MorningBriefingService.maybeShowMorningBriefingIfDue(),
      context: 'Bootstrap.morningBriefing',
    );
    safeUnawaited(
      StorageMaintenanceService.runDailyStorageMaintenance,
      context: 'Bootstrap.storageMaintenance',
    );

    unawaited(
      HomeWidgetService.updateQuoteWidget(
        QuoteService.getDailyQuote(),
      ).catchError((Object e, StackTrace st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'Quote widget bootstrap failed: $e\n$st',
          );
      }),
    );
    unawaited(
      WidgetRefreshCoordinator.refreshAllWidgets().catchError((
        Object e,
        StackTrace st,
      ) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'Widget bootstrap failed: $e\n$st');
      }),
    );

    // B10: FCM registration is non-critical — it used to run in `main()`
    // before `runApp`, which blocked first paint. Runs here (post-frame) so
    // the splash/login frame is never waiting on the FCM handshake.
    unawaited(initializeNotificationService());

    // Heavy orchestrator — fully deferred, never blocks UI
    unawaited(() async {
      try {
        await PerformanceMonitoringService.logAppLaunch();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'PerformanceMonitoring failed: $e\n$st');
      }
      // ⚡ Adaptive performance engine — battery/frame-aware quality scaling
      try {
        await AdaptivePerformanceEngine().initialize();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'AdaptivePerformanceEngine failed: $e\n$st',
          );
      }
      // 📍 Geo Intelligence — location clustering, geo-fencing, heatmaps
      try {
        await GeoIntelligenceService().initialize();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'GeoIntelligenceService failed: $e\n$st',
          );
      }
      try {
        final orchestrator = MegaPowerfulServicesOrchestrator();
        await orchestrator.initializeAll();
      } catch (e, st) {
        if (kDebugMode) AppLogger.debug('Orchestrator', 'init failed: $e\n$st');
      }
    }());
  }

  /// Original single entry point, kept for warm-restart style callers:
  /// Stage A immediately, Stage B right after (no [stageBDelay] — callers
  /// that want the painted-frame friendly spacing schedule the stages
  /// individually as `main.dart` does).
  static Future<void> bootstrapAllServices() async {
    await bootstrapCriticalServices();
    await bootstrapDeferredServices();
  }

  /// B10: deferred FCM bootstrap. Extracted from `main()` (where it blocked the
  /// first frame) and invoked from [bootstrapDeferredServices] once the first
  /// frame has rendered. Failures stay non-fatal: push registration is
  /// optional, so the app continues without it.
  static Future<void> initializeNotificationService() async {
    try {
      await NotificationService().initialize();
      if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: FCM initialized');
    } catch (fcmError, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'O2TRACE: FCM init failed: $fcmError\n$st');
    }
  }

  static Future<void> loadEnvSafely() async {
    try {
      if (dotenv.isInitialized) return;

      final envFile = File('.env');
      if (!await envFile.exists()) {
        if (kDebugMode) AppLogger.debug('Env', 'No .env file found');
        return;
      }

      final envString = await envFile.readAsString();
      if (envString.trim().isEmpty) return;

      dotenv.testLoad(fileInput: envString);
      if (kDebugMode) AppLogger.debug('Env', 'Loaded .env');
    } catch (e) {
      if (kDebugMode) {
        AppLogger.warn('Env', 'Could not load .env: ${e.runtimeType}');
      }
    }
  }

  static Future<void> restoreThemePreferences() async {
    try {
      final prefs = PrefsCache.instance;
      final index = prefs.getInt(PrefsKeys.appThemeIndex) ?? 0;

      final savedTheme =
          AppThemeMode.values[index % AppThemeMode.values.length];

      if (AppThemes.activeThemeModes.contains(savedTheme)) {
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
        AppLogger.debug(
          'Theme',
          'Failed to restore theme preferences: $e\n$st',
        );
    }
  }

  static void disableRuntimeLogs() {
    // In debug mode, keep Flutter's default error handling so broken widgets
    // show the red error screen with full details — this makes it possible to
    // identify and fix the underlying exceptions. Only suppress errors in
    // release mode where we want the app to keep running gracefully.
    if (!kDebugMode) {
      FlutterError.onError = (details) {
        final sanitizedMessage = PiiSanitizer.sanitize(
          details.exceptionAsString(),
        );
        AppLogger.error(
          'FlutterError',
          sanitizedMessage,
          details.exception,
          details.stack,
        );
        unawaited(
          CrashlyticsReporter.recordError(
            details.exception,
            details.stack,
            reason: sanitizedMessage,
            fatal: true,
          ),
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        final sanitizedMessage = PiiSanitizer.sanitize('$error');
        AppLogger.error('PlatformError', sanitizedMessage, error, stack);
        unawaited(
          CrashlyticsReporter.recordError(
            error,
            stack,
            reason: sanitizedMessage,
            fatal: true,
          ),
        );
        return true;
      };
      ErrorWidget.builder = (details) {
        AppLogger.error(
          'ErrorWidget',
          '${details.exception}',
          details.exception,
          details.stack,
        );
        return Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: AppPalette.cFF1A0030.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: WaifuProfiles.current.accentColor.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_rounded,
                color: WaifuProfiles.current.accentColor,
                size: 18,
              ),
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

  static void registerLazyPlatformServices() {
    LazyServiceLoader.register('musicPlayer', () async {
      try {
        await MusicPlayerService.initHandler();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'AudioService bootstrap failed: $e\n$st',
          );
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
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'SmartNotification bootstrap failed: $e\n$st',
          );
      }
    });
    LazyServiceLoader.register('reminderService', () async {
      try {
        ReminderService.instance.restoreActiveReminders();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'ReminderService restore failed: $e\n$st',
          );
      }
    });

    LazyServiceLoader.register('workmanager', () async {
      try {
        // AL19 (unawaited_futures): awaited — init must complete before the
        // task configuration below runs.
        await Workmanager().initialize(
          callbackDispatcher,
          isInDebugMode: false,
        );
        // Auto-enable background proactive on every startup
        final prefs = PrefsCache.instance;
        await prefs.setBool('true_background_proactive_enabled', true);
        await proactive_worker.configureProactiveBackgroundTask(enabled: true);
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'Workmanager bootstrap failed: $e\n$st');
      }
    });
  }

  /// Fetches weather directly from OpenWeatherMap and pushes to widget
}

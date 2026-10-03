import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/repositories/user_settings_repository.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart' show callbackDispatcher;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pii_sanitizer.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/lazy_service_loader.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/geofencing_service.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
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
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';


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

class AppBootstrapper {
  static Future<void> bootstrapAllServices() async {
    // Initialize get_it DI container first
    try {
      await di.initServiceLocator();
      if (kDebugMode) AppLogger.debug('Bootstrap', 'DI container initialized');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Bootstrap', 'DI container init failed: $e');
    }
    registerLazyPlatformServices();
    await LazyServiceLoader.initCritical(const [
      'workmanager',
      'smartNotification',
    ]);
    unawaited(proactive_worker.ensureProactiveBackgroundHealthy());
    unawaited(runDailyStorageMaintenance());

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
      refreshAllWidgets().catchError((Object e, StackTrace st) {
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

  /// B10: deferred FCM bootstrap. Extracted from `main()` (where it blocked the
  /// first frame) and invoked from [bootstrapAllServices] once the first frame
  /// has rendered. Failures stay non-fatal: push registration is optional, so
  /// the app continues without it.
  static Future<void> initializeNotificationService() async {
    try {
      await NotificationService().initialize();
      if (kDebugMode) AppLogger.debug('Auto', 'O2TRACE: FCM initialized');
    } catch (fcmError) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'O2TRACE: FCM init failed: $fcmError');
    }
  }

  static Future<void> loadEnvSafely() async {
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

  static Future<void> restoreThemePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final index = prefs.getInt(PrefsKeys.appThemeIndex) ?? 0;

      final savedTheme =
          AppThemeMode.values[index % AppThemeMode.values.length];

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
          FirebaseCrashlytics.instance.recordError(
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
          FirebaseCrashlytics.instance.recordError(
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
            color: const Color(0xFF1A0030).withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.pinkAccent.withValues(alpha: 0.25),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_rounded,
                color: Colors.pinkAccent,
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

  static Future<void> runDailyStorageMaintenance() async {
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
      await pruneOldTempFiles(tempDir, maxAge: const Duration(days: 7));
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

  static Future<void> pruneOldTempFiles(
    Directory dir, {
    required Duration maxAge,
  }) async {
    final now = DateTime.now();
    final entities = await dir
        .list(recursive: true, followLinks: false)
        .toList();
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
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug(
            'Bootstrap',
            'SmartNotification bootstrap failed: $e',
          );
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
        Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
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
  static Future<void> refreshWeatherWidget() async {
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
        'https://api.openweathermap.org/data/2.5/weather?q=${sl<UserSettingsRepository>().defaultCity}&appid=$apiKey&units=metric&lang=en',
      );
      final res = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));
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
  static Future<void> refreshAllWidgets() async {
    // Weather
    await refreshWeatherWidget();
    // Streak & Mood
    try {
      final svc = AffectionService.instance;
      final levelName = svc.levelName;
      // Map-based emoji lookup instead of nested ternary chain
      final emoji =
          [
            '💍',
            '🥂',
            '💕',
            '💖',
            '💞',
            '👑',
          ].where((e) => levelName.contains(e)).firstOrNull ??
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
      if (kDebugMode)
        AppLogger.debug('Widgets', 'Quote widget update error: $e');
    }
  }

  /// #49: Entire codebase migrated to [AppLockScope] InheritedWidget.
  /// The `GlobalKey` is owned by that scope (`lib/main.dart`), so widget-tree
  /// callers use `AppLockScope.keyOf(context).currentState` — there is no
  /// top-level global left to mutate imperatively (see [#49 InheritedWidget migration]).
}

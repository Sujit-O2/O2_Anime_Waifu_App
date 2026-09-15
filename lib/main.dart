import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
import 'package:anime_waifu/core/providers/app_providers.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/screens/admin/firebase_cleanup_panel.dart';
import 'package:anime_waifu/screens/ai_tools/ai_art_generator_page.dart';
import 'package:anime_waifu/screens/ai_tools/manga_translator_page.dart';
import 'package:anime_waifu/screens/games/boss_battle_page.dart';
import 'package:anime_waifu/screens/games/mini_games_page.dart';
import 'package:anime_waifu/screens/games/story_adventure_page.dart';
import 'package:anime_waifu/screens/games/virtual_date_page.dart';
import 'package:anime_waifu/screens/media/anime_recommender_page.dart';
import 'package:anime_waifu/screens/media/hianime_webview_page.dart';
import 'package:anime_waifu/screens/media/manga_section_page.dart';
import 'package:anime_waifu/screens/media/web_streamers_hub_page.dart';
 import 'package:anime_waifu/screens/utilities/daily_ritual_page.dart';
 import 'package:anime_waifu/screens/utilities/dashboard_page.dart';
 import 'package:anime_waifu/screens/utilities/app_logs_page.dart';
 import 'package:anime_waifu/services/app_log.dart';
 import 'package:anime_waifu/services/integrations/ai_receptionist_service.dart';
import 'package:anime_waifu/screens/utilities/advanced_settings_page.dart';
import 'package:anime_waifu/screens/utilities/animated_splash_screen.dart';
import 'package:anime_waifu/screens/utilities/anime_section_page.dart';
import 'package:anime_waifu/screens/utilities/character_database_page.dart';
import 'package:anime_waifu/screens/utilities/commands_page.dart';
// Screens now registered in AppRouter — only keep direct references
import 'package:anime_waifu/screens/utilities/features_hub_page.dart';
import 'package:anime_waifu/screens/utilities/gacha_page.dart';
import 'package:anime_waifu/screens/utilities/image_pack_page.dart';
import 'package:anime_waifu/screens/utilities/main_themes.dart';
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';
// Additional screen imports for part files
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/screens/utilities/music_player_page.dart';
import 'package:anime_waifu/screens/utilities/stats_habits_page.dart';
import 'package:anime_waifu/screens/utilities/theme_accent_page.dart';
// Voice call screen removed per user request
import 'package:anime_waifu/services/ai_personalization/alter_ego_service.dart';
import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';
import 'package:anime_waifu/services/ai_personalization/attention_focus_system.dart';
import 'package:anime_waifu/services/ai_personalization/context_awareness_service.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_memory_service.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_moment_engine.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_recovery_service.dart';
import 'package:anime_waifu/services/ai_personalization/multi_agent_brain.dart';
import 'package:anime_waifu/services/ai_personalization/personal_world_builder.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/ai_personalization/proactive_ai_service.dart';
import 'package:anime_waifu/services/ai_personalization/real_world_presence_engine.dart';
import 'package:anime_waifu/services/ai_personalization/self_reflection_service.dart';
import 'package:anime_waifu/services/ai_personalization/simulated_life_loop.dart';
import 'package:anime_waifu/services/ai_personalization/smart_reply_service.dart';
import 'package:anime_waifu/services/analytics_monitoring/performance_monitoring_service.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/audio_voice/music_service.dart';
import 'package:anime_waifu/services/audio_voice/voice_command_normalizer.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/services/games_gamification/mini_game_service.dart';
import 'package:anime_waifu/services/games_gamification/quests_service.dart';
import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:anime_waifu/services/integrations/contacts_lookup_service.dart';
import 'package:anime_waifu/services/integrations/open_app_service.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/memory_context/conversation_thread_memory.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/memory_context/memory_timeline_service.dart';
import 'package:anime_waifu/services/memory_context/rag_embedding_service.dart';
import 'package:anime_waifu/services/memory_context/semantic_memory_service.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/notifications_email/waifu_alarm_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/habit_life_service.dart';
import 'package:anime_waifu/services/user_profile/jealousy_service.dart';
import 'package:anime_waifu/services/user_profile/life_events_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/utilities_core/geofencing_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:anime_waifu/services/utilities_core/master_state_object.dart';
import 'package:anime_waifu/services/utilities_core/mega_powerful_services_orchestrator.dart';
import 'package:anime_waifu/services/utilities_core/presence_message_generator.dart';
import 'package:anime_waifu/services/utilities_core/proactive_engine_service.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';

import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    show callbackDispatcher;
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/pcm_wav_utils.dart' as pcm_wav;
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/chat_input_controls.dart';
import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';
import 'package:anime_waifu/services/utilities_core/geo_intelligence_service.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/widgets/gesture_control_overlay.dart';
import 'package:anime_waifu/widgets/main_bottom_nav.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/widgets/o2_background_engine.dart';
import 'package:anime_waifu/widgets/premium_input_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:image_picker/image_picker.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';
import 'package:anime_waifu/platform/platform_factory.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:workmanager/workmanager.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';

import 'package:anime_waifu/screens/utilities/profile_setup_page.dart';
import 'package:anime_waifu/services/launcher/launcher_selection_helper.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/lazy_service_loader.dart';

import 'widgets/error_boundary.dart';
import 'widgets/liveliness_widgets.dart';
import 'widgets/chat_bubble_renderer.dart';
import 'widgets/chat_header_area.dart';
import 'widgets/chat_message_list.dart';
import 'screens/dev_config_sheet.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier, defaultThemeMode;
import 'package:anime_waifu/core/launcher_colors.dart';

// TODO(#306) part of main.dart anti-pattern — 8 files use `part of` tying to
// main.dart God Object. Migrate to standalone widgets with explicit imports.
// Keep `part` for now for incremental migration; see lib/screens/utilities/main_drawer.dart
// for standalone example (imports vs part of). Track progress in ALL_ISSUES.md #306.
part 'screens/utilities/about_page.dart';
part 'screens/utilities/features_page.dart';
part 'screens/utilities/main_debug.dart';
part 'screens/utilities/main_dev_config.dart';
part 'screens/utilities/main_drawer.dart';
part 'screens/utilities/main_features.dart';
part 'screens/utilities/main_notifications.dart';
part 'screens/utilities/main_settings.dart';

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

  // Initialize sqflite FFI for Linux (required for databaseFactory on desktop)
  if (Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize platform adapter
  platformAdapter = createPlatformAdapter();
  await platformAdapter.initialize();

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
    if (Platform.isAndroid) {
      await Firebase.initializeApp();
    } else if (Platform.isLinux) {
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: 'linux-local',
            appId: '1:linux:local',
            messagingSenderId: '000000000000',
            projectId: 'linux-local',
          ),
        );
      } catch (_) {
        // Firebase native channels unavailable on Linux — services must
        // guard Firebase access with Platform.isLinux checks.
      }
    }
    if (kDebugMode) debugPrint('O2TRACE: firebase ok');
    if (Platform.isAndroid) {
      try {
        await NotificationService().initialize();
        if (kDebugMode) debugPrint('O2TRACE: FCM initialized');
      } catch (fcmError) {
        if (kDebugMode) debugPrint('O2TRACE: FCM init failed: $fcmError');
      }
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
  if (Platform.isAndroid) {
    _registerLazyPlatformServices();
    await LazyServiceLoader.initCritical(
        const ['workmanager', 'smartNotification']);
    unawaited(proactive_worker.ensureProactiveBackgroundHealthy());
  }

  // Linux: Pre-initialize voice pipeline (TTS + STT) for faster first use
  if (Platform.isLinux) {
    unawaited(_initLinuxVoicePipeline());
  }

  unawaited(_runDailyStorageMaintenance());

  if (Platform.isAndroid) {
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
  }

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
    if (Platform.isAndroid) {
      try {
        await GeoIntelligenceService().initialize();
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Bootstrap', 'GeoIntelligenceService failed: $e');
      }
    }
    // Android Bridge — event stream for native → Flutter communication
    if (Platform.isAndroid) {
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
        if (kDebugMode)
            AppLogger.debug('Bootstrap', 'CallMonitor failed: $e');
      }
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
      AppLogger.error('FlutterError', details.exceptionAsString(), details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error('PlatformError', '$error', error, stack);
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
    try {
      final tempDir = await getTemporaryDirectory();
      await _pruneOldTempFiles(tempDir, maxAge: const Duration(days: 7));
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Storage', 'Temp directory access skipped: $e');
    }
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
  try {
    final entities = await dir.list(recursive: true, followLinks: false).toList();
    for (final entity in entities) {
      if (entity is! File) continue;
      // Skip system directories and files we don't own
      final path = entity.path;
      if (path.contains('/systemd-private') ||
          path.contains('/dbus') ||
          path.contains('/snapd') ||
          path.contains('/private')) {
        continue;
      }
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
  } catch (e) {
    if (kDebugMode)
      AppLogger.debug('StorageMaintenance', 'Temp dir list failed: $e');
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
    if (!Platform.isAndroid) return;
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

/// Linux-only: Pre-verify voice pipeline tools are available so the first
/// voice interaction fails fast with a clear message. Runs in background,
/// never blocks UI.
Future<void> _initLinuxVoicePipeline() async {
  if (!Platform.isLinux) return;
  try {
    // Verify arecord (mic capture) is available
    final arecordResult = await Process.run('which', ['arecord']);
    if (arecordResult.exitCode == 0) {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'arecord found');
    } else {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'arecord not found — mic will be unavailable');
    }
  } catch (e) {
    if (kDebugMode) AppLogger.debug('LinuxVoice', 'arecord check failed: $e');
  }
  try {
    // Verify Piper TTS binary is available
    final piperResult = await Process.run('which', ['piper']);
    if (piperResult.exitCode == 0) {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'piper found');
    } else {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'piper not found — TTS will use fallback');
    }
  } catch (e) {
    if (kDebugMode) AppLogger.debug('LinuxVoice', 'piper check failed: $e');
  }
  try {
    // Verify aplay (audio playback) is available
    final aplayResult = await Process.run('which', ['aplay']);
    if (aplayResult.exitCode == 0) {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'aplay found');
    } else {
      if (kDebugMode) AppLogger.debug('LinuxVoice', 'aplay not found — audio playback unavailable');
    }
  } catch (e) {
    if (kDebugMode) AppLogger.debug('LinuxVoice', 'aplay check failed: $e');
  }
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
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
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
    // Listen for auth state changes (sign in/sign out) — Android only
    if (Platform.isAndroid) {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (!mounted) return;
        _checkAuth();
      });
    }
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
      // On Linux, skip Firebase auth — use local mode
      if (Platform.isLinux) {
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
    final user = Platform.isLinux ? null : FirebaseAuth.instance.currentUser;
    if (user == null) {
      // On Linux, skip login screen — go straight to app
      if (Platform.isLinux) {
        return widget.child;
      }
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

class ChatHomePage extends StatefulWidget {
  const ChatHomePage({super.key});

  @override
  State<ChatHomePage> createState() => _ChatHomePageState();
}

// TODO(#298,#5) God Object — _ChatHomePageState was ~5843 lines (3500+ baseline).
// Extracted SystemPromptBuilder to lib/core/system_prompt_builder.dart (#14).
// Next steps: move API/image/voice logic to ChatController, TTS/STT to
// VoiceController, dispose/lifecycle to AppLifecycleMixin, and large
// build helpers (_buildDrawer etc.) to standalone widgets. Track incremental
// shrinkage here. Also see lib/core/storage_migration.dart (#299).
class _ChatHomePageState extends State<ChatHomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _defaultModel = 'openai/gpt-oss-120b';
  static final _defaultApiUrl = ApiConfig.groqChatUrl;

  // ── Chat state now delegated to ChatProvider ─────────────────────────────
  List<ChatMessage> get _messages => _cp.messages;
  List<ChatMessage> get _pastMessages => _cp.pastMessages;
  int get _swipeCount => _cp.swipeCount;
  set _swipeCount(int v) => _cp.swipeCount = v;
  String get _currentVoiceText => _cp.currentVoiceText;
  set _currentVoiceText(String v) => _cp.currentVoiceText = v;

  final SpeechService _speechService = di.sl<SpeechService>();
  final TtsService _ttsService = TtsService();
  final ApiService _apiService = ApiService();
  final WakeWordService _wakeWordService = WakeWordService();
  final AssistantModeService _assistantModeService = AssistantModeService();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _chatFocusNode = FocusNode();
  late final AnimationController _animationController;

  bool get _isAutoListening => _vp.isAutoListening;
  set _isAutoListening(bool v) => _vp.isAutoListening = v;
  bool get _assistantModeEnabled => _vp.assistantModeEnabled;
  set _assistantModeEnabled(bool v) => _vp.assistantModeEnabled = v;
  bool get _isBusy => _cp.isBusy;
  set _isBusy(bool v) => _cp.isBusy = v;
  bool get _isSpeaking => _cp.isSpeaking;
  set _isSpeaking(bool v) => _cp.isSpeaking = v;
  bool get _suspendWakeWord => _vp.suspendWakeWord;
  set _suspendWakeWord(bool v) => _vp.suspendWakeWord = v;
  bool get _isManualMicSession => _vp.isManualMicSession;
  set _isManualMicSession(bool v) => _vp.isManualMicSession = v;
  bool _isSubmittingText = false;

  // ── Phase 2: Live personality + memory extras injected before every LLM call
  String get _phase2PromptExtras => _cp.phase2PromptExtras;
  set _phase2PromptExtras(String v) => _cp.phase2PromptExtras = v;

  // Voice Model State
  String get _voiceModel => _vp.voiceModel;
  set _voiceModel(String v) => _vp.voiceModel = v;

  bool get _wakeEffectVisible => _vp.wakeEffectVisible;
  set _wakeEffectVisible(bool v) => _vp.wakeEffectVisible = v;
  String get _apiKeyStatus => _cp.apiKeyStatus;
  // ── Provider getters (bridge while migrating from local state) ──────────
  SettingsProvider get _sp => context.read<SettingsProvider>();
  ChatProvider get _cp => context.read<ChatProvider>();
  VoiceProvider get _vp => context.read<VoiceProvider>();

  String get _customRules => _cp.customRules;
  set _customRules(String v) => _cp.customRules = v;
  String get _waifuPromptOverride => _cp.waifuPromptOverride;
  set _waifuPromptOverride(String v) => _cp.waifuPromptOverride = v;
  // About page 7-tap easter egg state
  int _aboutTapCount = 0;
  DateTime? _aboutLastTap;

  // ── Multi-select message deletion state ────────────────────────────────────
  bool _isMultiSelectMode = false;
  bool _drawerOpen = false;
  final Set<String> _selectedMessageIds = {};

  // ── Liveliness state ───────────────────────────────────────────────────
  final _particleKey = GlobalKey<ParticleOverlayState>();
  String get _currentMoodLabel => _cp.currentMoodLabel;
  set _currentMoodLabel(String v) => _cp.currentMoodLabel = v;
  // getter removed — was unused

  static const _surpriseActivities = [
    '🎮 Let\'s play Rock Paper Scissors!',
    '📜 Tell me a story about us ~',
    '🌙 Hit me with a midnight thought',
    '💌 Write me a love letter~',
    '🎙️ Sing me a line of a song~',
    '🧘 Give me a motivational quote',
    '🔮 Tell me my fortune today!',
    '🌟 Let\'s do 20 questions!',
    '📖 Tell me an anime recommendation',
    '🦹 Rate my rizz out of 10 😂',
  ];
  // TODO(#14,#5) God Object: 175-line prompt logic extracted to lib/core/system_prompt_builder.dart
  // This getter now delegates to SystemPromptBuilder for testability.
  // Future: move remaining ChatHomePage responsibilities (API, TTS, STT) to dedicated services.
  String get _zeroTwoSystemPrompt => SystemPromptBuilder.build(
        selectedPersona: _selectedPersona,
        customRules: _customRules,
        waifuPromptOverride: _waifuPromptOverride,
        phase2PromptExtras: _phase2PromptExtras,
        devSystemQuery: _devSystemQuery,
        responseLengthInstruction: _responseLengthInstruction,
      );

  String get _effectiveTtsApiKey {
    if (_devTtsApiKeyOverride.trim().isNotEmpty) {
      return _devTtsApiKeyOverride.trim();
    }
    return dotenv.env['API_KEY'] ?? '';
  }

  String get _effectiveTtsModel {
    if (_devTtsModelOverride.trim().isNotEmpty) {
      return _devTtsModelOverride.trim();
    }
    const arabicVoices = {
      'arabic',
      'aisha',
      'lulwa',
      'noura',
      'fahad',
      'sultan',
      'abdullah'
    };
    return arabicVoices.contains(_voiceModel)
        ? 'canopylabs/orpheus-arabic-saudi'
        : 'canopylabs/orpheus-v1-english';
  }

  String get _effectiveTtsVoice {
    if (_devTtsVoiceOverride.trim().isNotEmpty) {
      return _devTtsVoiceOverride.trim();
    }
    const arabicVoices = {
      'arabic',
      'aisha',
      'lulwa',
      'noura',
      'fahad',
      'sultan',
      'abdullah'
    };
    const englishVoices = {
      'english',
      'autumn',
      'diana',
      'hannah',
      'austin',
      'daniel',
      'troy'
    };
    if (_voiceModel == 'arabic') return 'aisha';
    if (_voiceModel == 'english') return 'autumn';
    if (arabicVoices.contains(_voiceModel)) return _voiceModel;
    if (englishVoices.contains(_voiceModel)) return _voiceModel;
    return 'autumn'; // default
  }

  Timer? _wakeEffectTimer;
  Timer? _titleTapResetTimer;
  Timer? _logoTapResetTimer;
  Timer? _backgroundTransitionTimer;
  int _navIndex =
      0; // 0=Chat 1=Notification 2=Videos 3=Setting 4=Themes 5=DevConfig 6=Debug 7=About
  // Cached from AdaptivePerformanceEngine — updated once on init, not every build
  int _cachedParticleCount = 20;
  // Fix #48: track last shown achievement milestone to avoid missing via additive tolerance or duplicate popups.
  int _lastShownAchievementMilestone = 0;
  Timer? _wakeInitRetryTimer;
  Timer? _wakeWatchdogTimer;
  int _wakeInitRetryCount = 0;
  static const int _maxWakeInitRetries = 5;
  Timer? _widgetRefreshTimer;
  Timer? _busyTimer;
  Timer? _inputStuckWatchdog;
  Timer? _togglingMicTimeout;
  Future<void>? _ensureWakeWordActiveTask;
  int _titleTapCount = 0;
  int _logoTapCount = 0;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  DateTime? _lastWakeDetectedAt;
  static const Duration _wakeDetectCooldown = Duration(seconds: 4);
  int _consecutiveWakeMisses = 0;
  bool _lastWakeResultHadCommand = false;
  static const int _maxConversationMessages = 50;
  static const int _maxPayloadMessages = 20;
  bool get _wakeWordReady => _vp.wakeWordReady;
  set _wakeWordReady(bool v) => _vp.wakeWordReady = v;
  bool get _wakeInitInProgress => _vp.wakeInitInProgress;
  set _wakeInitInProgress(bool v) => _vp.wakeInitInProgress = v;
  bool _isDisposed = false;
  bool _ttsSpeaking = false;
  bool _showScrollToBottom = false;
  Timer? _scrollDebounceTimer;
  bool get _wakeWordEnabledByUser => _vp.wakeWordEnabledByUser;
  set _wakeWordEnabledByUser(bool v) => _vp.wakeWordEnabledByUser = v;

  bool get _pendingReplyDispatch => _vp.pendingReplyDispatch;
  set _pendingReplyDispatch(bool v) => _vp.pendingReplyDispatch = v;
  bool get _pendingReplyNeedsVoice => _vp.pendingReplyNeedsVoice;
  set _pendingReplyNeedsVoice(bool v) => _vp.pendingReplyNeedsVoice = v;
  bool get _proactiveEnabled => _cp.proactiveEnabled;
  set _proactiveEnabled(bool v) => _cp.proactiveEnabled = v;
  bool get _proactiveRandomEnabled => _cp.proactiveRandomEnabled;
  set _proactiveRandomEnabled(bool v) => _cp.proactiveRandomEnabled = v;
  final bool _backgroundWakeEnabled = true;
  bool get _hasUnreadNotifs => _cp.hasUnreadNotifs;
  set _hasUnreadNotifs(bool v) => _cp.hasUnreadNotifs = v;

  // ── Settings now delegated to SettingsProvider ─────────────────────────
  // These getters read from the provider, eliminating duplicate state.
  bool get _liteModeEnabled => _sp.liteModeEnabled;
  bool get _appLockEnabled => _sp.appLockEnabled;
  bool get _dailyRitualAutoShow => _sp.dailyRitualAutoShow;
  bool get _notificationsAllowed => _sp.notificationsAllowed;
  bool get _dualVoiceEnabled => _sp.dualVoiceEnabled;
  String get _selectedOutfit => _sp.selectedOutfit;

  // Custom image state - delegate to SettingsProvider
  bool get _chatImageFromSystem => _sp.chatImageFromSystem;
  bool get _appIconFromCustom => _sp.appIconFromCustom;
  List<Map<String, dynamic>> get _customFavorites => _sp.customFavorites;

  String get _dualVoiceSecondary => _sp.dualVoiceSecondary;
  int get _dualVoiceTurn => _sp.dualVoiceTurn;

  void setCustomFavorites(List<Map<String, dynamic>> favs) {
    _sp.setCustomFavorites(favs);
  }

  // For main_drawer extension
  ThemeData get materialTheme => Theme.of(context);
  ColorScheme get colors => materialTheme.colorScheme;
  AppDesignTokens get tokens => context.appTokens;
  Color get primary => colors.primary;

  int get _advancedMemoryLimit => _sp.advancedMemoryLimit;
  bool get _advancedDebugLogs => _sp.advancedDebugLogs;
  bool get _advancedStrictWake => _sp.advancedStrictWake;
  bool get _showMessageTimestamps => _sp.showMessageTimestamps;
  bool get _hapticFeedbackEnabled => _sp.hapticFeedbackEnabled;
  bool get _wakePopupEnabled => _sp.wakePopupEnabled;
  String get _responseLengthMode => _sp.responseLengthMode;
  String get _chatTextSize => _sp.chatTextSize;
  bool get _autoScrollChat => _sp.autoScrollChat;
  double get _ttsSpeed => _sp.ttsSpeed;
  bool get _soundOnWake => _sp.soundOnWake;
  bool get _showChatHint => _sp.showChatHint;
  double get _wallpaperBrightness => _sp.wallpaperBrightness;
  String get _devApiKeyOverride => _sp.devApiKeyOverride;
  String get _devModelOverride => _sp.devModelOverride;
  String get _devApiUrlOverride => _sp.devApiUrlOverride;
  String get _devSystemQuery => _sp.devSystemQuery;
  String get _devWakeKeyOverride => _sp.devWakeKeyOverride;
  String get _devTtsApiKeyOverride => _sp.devTtsApiKeyOverride;
  String get _devTtsModelOverride => _sp.devTtsModelOverride;
  String get _devTtsVoiceOverride => _sp.devTtsVoiceOverride;
  String get _devBrevoApiKeyOverride => _sp.devBrevoApiKeyOverride;
  String get _devSttLangOverride => _sp.devSttLangOverride;
  int get _devSttTimeoutOverride => _sp.devSttTimeoutOverride;
  String get _sttProvider => _sp.sttProvider;

  // ── Chat image attach ────────────────────────────────────────────────
  File? get _selectedImage => _cp.selectedImage;
  set _selectedImage(File? v) => _cp.selectedImage = v;
  final ImagePicker _imagePicker = ImagePicker();

  // ── Persona & Smart Features ─────────────────────────────────────────────
  String get _selectedPersona => _cp.selectedPersona;
  set _selectedPersona(String v) => _cp.selectedPersona = v;
  bool get _sleepModeEnabled => _cp.sleepModeEnabled;
  set _sleepModeEnabled(bool v) => _cp.sleepModeEnabled = v;
  String get _cachedMemoryBlock => _cp.cachedMemoryBlock;
  set _cachedMemoryBlock(String v) => _cp.cachedMemoryBlock = v;
  List<ChatMessage> get _pinnedMessages => _cp.pinnedMessages;
  static const String _personaPrefKey = PrefsKeys.selectedPersona;
  static const String _sleepModePrefKey = PrefsKeys.sleepModeEnabled;
  static const String _lastSummaryDatePrefKey = PrefsKeys.lastSummaryDate;

  double get _chatFontSize => _sp.chatFontSize;
  String get _responseLengthInstruction => _sp.responseLengthInstruction;

  List<Map<String, String>> get _notifHistory => _cp.notifHistory;
  set _notifHistory(List<Map<String, String>> v) => _cp.notifHistory = v;
  Timer? _inAppNotifHideTimer;
  Timer? _searchDebounce;
  bool get _showInAppNotif => _cp.showInAppNotif;
  set _showInAppNotif(bool v) => _cp.showInAppNotif = v;
  set _inAppNotifText(String v) => _cp.inAppNotifText = v;

  // Chat Search
  bool get _isChatSearchActive => _cp.isChatSearchActive;
  set _isChatSearchActive(bool v) => _cp.isChatSearchActive = v;
  String get _chatSearchQuery => _cp.chatSearchQuery;
  set _chatSearchQuery(String v) => _cp.chatSearchQuery = v;
  final TextEditingController _chatSearchController = TextEditingController();

  String get _chatImageAsset => _sp.chatImageAsset;
  String get _appIconImageAsset => _sp.appIconImageAsset;
  String? get _effectiveChatCustomPath => _sp.effectiveChatCustomPath;
  String? get _effectiveAppIconCustomPath => _sp.effectiveAppIconCustomPath;

  int get _idleDurationSeconds => _cp.idleDurationSeconds;
  set _idleDurationSeconds(int v) => _cp.idleDurationSeconds = v;
  int get _proactiveIntervalSeconds => _cp.proactiveIntervalSeconds;
  set _proactiveIntervalSeconds(int v) => _cp.proactiveIntervalSeconds = v;
  Timer? _idleTimer;
  bool get _idleTimerEnabled => _cp.idleTimerEnabled;
  set _idleTimerEnabled(bool v) => _cp.idleTimerEnabled = v;
  bool get _idleBlockedUntilUserMessage => _cp.idleBlockedUntilUserMessage;
  set _idleBlockedUntilUserMessage(bool v) =>
      _cp.idleBlockedUntilUserMessage = v;
  int get _userMessageCount => _cp.userMessageCount;
  set _userMessageCount(int v) => _cp.userMessageCount = v;
  int get _idleConsumedAtUserMessageCount => _cp.idleConsumedAtUserMessageCount;
  set _idleConsumedAtUserMessageCount(int v) =>
      _cp.idleConsumedAtUserMessageCount = v;

  Timer? _proactiveMessageTimer;
  VoidCallback? _removeProactiveListener;
  bool _drainPendingInProgress = false;
  final math.Random _proactiveRandom = math.Random();
  // Uses AppLimits.proactiveRandomIntervals (single source of truth)
  List<int> get _proactiveRandomIntervalOptionsSeconds =>
      AppLimits.proactiveRandomIntervals;
  Duration get _idleDuration => Duration(seconds: _idleDurationSeconds);
  Duration get _proactiveInterval =>
      Duration(seconds: _proactiveIntervalSeconds);
  Duration get _nextProactiveDelay {
    if (!_proactiveRandomEnabled) return _proactiveInterval;
    final nextSeconds = AppLimits.proactiveRandomIntervals[
        _proactiveRandom.nextInt(AppLimits.proactiveRandomIntervals.length)];
    return Duration(seconds: nextSeconds);
  }

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  // ignore: unused_field
  StreamSubscription<dynamic>? _intentSub;
  StreamSubscription<dynamic>? _affectionSub;
  Timer? _shareIntentStreamTimer;
  Timer? _shareIntentInitialTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Fix #48: restore last shown achievement milestone to prevent re-triggering or missing after restart.
    try {
      _lastShownAchievementMilestone =
          PrefsCache.instance.getInt('last_shown_achievement_milestone') ?? 0;
    } catch (_) {}
    // Deep Screen Vision: Observe shared screen shots over the shoulder (fix #16, #17)
    if (Platform.isAndroid) {
      _intentSub = ReceiveSharingIntent.instance
          .getMediaStream()
          .listen((List<SharedMediaFile> value) {
        if (_isDisposed || !mounted) return;
        if (value.isNotEmpty && mounted) {
          final filePath = value.first.path;
          _cp.selectedImage = File(filePath);
          // Use cancelable Timer instead of Future.delayed so it can be cancelled on dispose (fix #16)
          _shareIntentStreamTimer?.cancel();
          _shareIntentStreamTimer =
              Timer(const Duration(milliseconds: 500), () {
            if (_isDisposed || !mounted) return;
            _messages.add(ChatMessage(
                role: 'user',
                content:
                    '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, read this screen for me! What do you see?',
                imagePath: filePath));
            _listKey.currentState?.insertItem(_messages.length - 1);
            _userMessageCount++;
            if (!_isBusy) unawaited(_sendToApiAndReply(readOutReply: true));
          });
        }
      });

      ReceiveSharingIntent.instance
          .getInitialMedia()
          .then((List<SharedMediaFile> value) {
        if (_isDisposed || !mounted) return;
        if (value.isNotEmpty && mounted) {
          final filePath = value.first.path;
          _cp.selectedImage = File(filePath);
          _shareIntentInitialTimer?.cancel();
          _shareIntentInitialTimer =
              Timer(const Duration(milliseconds: 2000), () {
            if (_isDisposed || !mounted) return;
            _messages.add(ChatMessage(
                role: 'user',
                content:
                    '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, read this screen for me! What do you see?',
                imagePath: filePath));
            _listKey.currentState?.insertItem(_messages.length - 1);
            _userMessageCount++;
            if (!_isBusy) unawaited(_sendToApiAndReply(readOutReply: true));
          });
          ReceiveSharingIntent.instance.reset(); // clear
        }
      });
    }

    _startWakeWatchdog();
    _startScheduledMsgTimer();

    // Periodic widget refresh (every 30 mins)
    _widgetRefreshTimer = Timer.periodic(const Duration(minutes: 30), (timer) {
      _refreshAllWidgets();
    });

    _animationController = AnimationController(
        duration: const Duration(milliseconds: 600), vsync: this);

    _speechService.onResult = _handleSpeechResult;
    _speechService.onStatus = (status) {
      _onSpeechStatusChanged(status);
    };
    _speechService.onError = (error) {
      _onSpeechError(error);
    };

    // Bind manual mic trigger for external components (e.g. Launcher)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<VoiceProvider>().startManualMicCallback = _toggleManualMic;
    });

    // Listen for daily streak bonuses
    _affectionSub = AffectionService.instance.onDailyLoginBonus.listen((bonus) {
      if (!mounted) return;
      final streak = AffectionService.instance.streakDays;
      _addNotifToHistory('🔥 Daily Streak: Day $streak! (+$bonus💖)');
    });

    _ttsService.onStart = () {
      if (mounted) {
        setState(() => _isSpeaking = true);
        _animationController.repeat(reverse: true);
      }
    };

    _ttsService.onComplete = () {
      if (mounted) {
        setState(() => _isSpeaking = false);
        _animationController.stop();
        _animationController.reset();
        if (_isAutoListening) {
          unawaited(_startContinuousListening());
        } else {
          unawaited(_ensureWakeWordActive());
        }
      }
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkApiKey();
    });
    _loadNotifHistory();
    unawaited(_loadOutfitPreference());
    unawaited(_loadCustomImagePaths());
    unawaited(_loadCustomFavorites());
    unawaited(_loadNewSettings());
    unawaited(_loadPersonaAndSmartSettings());
    _scheduleStartupTasks();
    _scrollController.addListener(() {
      if (!mounted) return;
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      final atBottom = (maxScroll - currentScroll) < 100;
      if (atBottom != !_showScrollToBottom) {
        _scrollDebounceTimer?.cancel();
        _scrollDebounceTimer = Timer(const Duration(milliseconds: 100), () {
          if (mounted) setState(() => _showScrollToBottom = !atBottom);
        });
      }
    });
    _startIdleTimer();
    _initProactiveEngine();
    _startProactiveTimer();

    // ── Defensive watchdog: periodically clear stuck state flags ─────────
    // If _isSubmittingText or _isBusy somehow gets stuck, both buttons become
    // permanently unresponsive. This timer checks every 30s and resets them
    // with user feedback (fix #15).
    _inputStuckWatchdog?.cancel();
    _inputStuckWatchdog = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || _isDisposed) {
        _inputStuckWatchdog?.cancel();
        return;
      }
      if (_isSubmittingText && !_isBusy) {
        if (kDebugMode) AppLogger.debug('Watchdog', 'Clearing stuck _isSubmittingText');
        _isSubmittingText = false;
      }
      if (_isBusy && !_isManualMicSession && !_speechService.listening) {
        if (kDebugMode) AppLogger.debug('Watchdog', 'Clearing stuck _isBusy — cancelling pending');
        _pendingReplyDispatch = false;
        _pendingReplyNeedsVoice = false;
        setState(() => _isBusy = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Action timed out — reset. Please try again.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        unawaited(_ttsService.stop());
      }
    });

    // Cache perf engine result once — avoids calling it every build frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _cachedParticleCount = AdaptivePerformanceEngine().particleCount;
        });
      }
    });

    // Check if we were woken up by WaifuAlarmService
    Future.delayed(const Duration(seconds: 2), _checkTriggeredAlarms);

    // --- Orphan Integration: Daily Ritual ---
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDailyRitualIfNeeded();
    });
  }

  /// Shows Daily Ritual page once per day as a morning briefing
  /// Shows Daily Ritual page once per day as a morning briefing
  Future<void> _showDailyRitualIfNeeded() async {
    if (!mounted) return;
    if (!_sp.dailyRitualAutoShow) return;
    final prefs = PrefsCache.instance;
    final today = DateTime.now();
    final key = 'daily_ritual_shown_${today.year}_${today.month}_${today.day}';
    if (prefs.getBool(key) == true) return;
    if (today.hour < 5 || today.hour > 11) return;
    await prefs.setBool(key, true);
    // Stagger after MorningGreetingCard (shows immediately)
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DailyRitualPage()),
    );
  }

  Future<void> _checkTriggeredAlarms() async {
    if (!mounted) return;
    final prefs = PrefsCache.instance;
    final triggered = prefs.getBool(PrefsKeys.alarmTriggered) ?? false;
    if (triggered) {
      AppLogger.info(
          'Alarm', 'Alarm was triggered! Running Morning Routine...');
      await prefs.setBool(PrefsKeys.alarmTriggered, false);
      // Simulate user asking for morning routine
      final msg =
          ChatMessage(role: 'user', content: 'Start my morning routine.');
      _appendMessage(msg);
      // Send directly to API dispatcher
      try {
        unawaited(_sendToApiAndReply(readOutReply: true));
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Alarm', 'Alarm API call failed: $e');
      }
    }
  }

  void updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  // ── Persona, Sleep Mode & Memory ─────────────────────────────────────────

  Future<void> _setPersona(String persona) async {
    // Full re-skin on persona change: theme + outfit + assets + prompt.
    // WaifuProfileApplier handles Theme/Settings/Persona/Chat providers;
    // this legacy path keeps _ChatHomePageState._selectedPersona in sync.
    final normalized = WaifuProfiles.normalize(persona);
    try {
      await WaifuProfileApplier.apply(context, normalized);
    } catch (_) {
      final prefs = PrefsCache.instance;
      await prefs.setString(_personaPrefKey, normalized);
    }
    if (mounted) {
      setState(() => _selectedPersona = WaifuProfiles.getById(normalized).personaKey);
    } else {
      _selectedPersona = WaifuProfiles.getById(normalized).personaKey;
    }
    unawaited(_loadMemory()); // Reload chat history for new persona
  }

  Future<void> _setSleepMode(bool enabled) async {
    if (mounted) setState(() => _sleepModeEnabled = enabled);
    final prefs = PrefsCache.instance;
    await prefs.setBool(_sleepModePrefKey, enabled);
  }

  Future<void> _refreshMemoryCache() async {
    final block = await MemoryService.buildMemoryPromptBlock();
    if (mounted) setState(() => _cachedMemoryBlock = block);
  }

  bool get _isSleepTime {
    if (!_sleepModeEnabled) return false;
    final now = DateTime.now();
    return now.hour >= 0 && now.hour < 7;
  }

  Future<void> _loadPersonaAndSmartSettings() async {
    final prefs = PrefsCache.instance;
    final personaRaw = prefs.getString(_personaPrefKey) ?? 'Default';
    final persona = WaifuProfiles.getById(personaRaw).personaKey;
    final sleep = prefs.getBool(_sleepModePrefKey) ?? false;
    final memoryBlock = await MemoryService.buildMemoryPromptBlock();
    if (!mounted) return;
    _cp.selectedPersona = persona;
    _cp.sleepModeEnabled = sleep;
    _cp.cachedMemoryBlock = memoryBlock;
    setState(() {});
    unawaited(_checkDailySummaryTrigger());
    // One-time migration: move legacy chats/{uid} → chats_{personaId}/{uid}
    unawaited(_migrateLegacyChats());
  }

  bool _legacyMigrationDone = false;
  Future<void> _migrateLegacyChats() async {
    if (_legacyMigrationDone) return;
    _legacyMigrationDone = true;
    try {
      final waifuId = WaifuProfiles.current.id;
      await FirestoreService().migrateLegacyChats(waifuId);
    } catch (e) {
      AppLogger.debug('Migration', 'Legacy chat migration skipped: $e');
    }
  }

  Future<void> _checkDailySummaryTrigger() async {
    final now = DateTime.now();
    if (now.hour >= 5 && now.hour <= 11) {
      final prefs = PrefsCache.instance;
      final lastDate = prefs.getString(_lastSummaryDatePrefKey);
      final todayStr = '${now.year}-${now.month}-${now.day}';
      if (lastDate != todayStr) {
        await prefs.setString(_lastSummaryDatePrefKey, todayStr);
        await Future.delayed(const Duration(seconds: 4));
        if (mounted && !_isBusy) {
          _appendMessage(ChatMessage(
              role: 'user', content: 'Can I get my daily summary?'));
          _scrollToBottom();
          await _sendToApiAndReply(readOutReply: true);
        }
      }
    }
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _startIdleTimer();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Settings methods: thin delegates to SettingsProvider (single source of truth)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _loadOutfitPreference() => _sp.loadOutfitPreference();
  Future<void> _loadNewSettings() => _sp.loadNewSettings();
  Future<void> _loadCustomImagePaths() => _sp.loadCustomImagePaths();
  Future<void> _loadCustomFavorites() => _sp.loadCustomFavorites();

  Future<void> _setOutfit(String assetPath) async {
    await _sp.setOutfit(assetPath);
    if (mounted) unawaited(precacheImage(AssetImage(assetPath), context));
  }

  Future<void> _toggleShowTimestamps() => _sp.toggleShowTimestamps();
  Future<void> _toggleHapticFeedback() => _sp.toggleHapticFeedback();
  Future<void> _toggleWakePopupEnabled() => _sp.toggleWakePopupEnabled();
  Future<void> _toggleSoundOnWake() => _sp.toggleSoundOnWake();
  Future<void> _toggleShowChatHint() => _sp.toggleShowChatHint();
  Future<void> _setWallpaperBrightness(double value, {bool persist = true}) =>
      _sp.setWallpaperBrightness(value, persist: persist);
  Future<void> _setResponseLength(String mode) => _sp.setResponseLength(mode);
  Future<void> _setChatTextSize(String size) => _sp.setChatTextSize(size);
  Future<void> _toggleAutoScrollChat() => _sp.toggleAutoScrollChat();
  Future<void> _setTtsSpeed(double speed) => _sp.setTtsSpeed(speed);

  Future<void> _pickImageFromGallery({required bool forChatImage}) async {
    await _sp.pickImageFromGallery(forChatImage: forChatImage);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(forChatImage
              ? 'Chat image updated from gallery.'
              : 'Logo image updated from gallery.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _pickImageFromFiles({required bool forChatImage}) async {
    await _sp.pickImageFromFiles(forChatImage: forChatImage);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(forChatImage
              ? 'Chat image updated from files.'
              : 'Logo image updated from files.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _resetCustomImages() => _sp.resetCustomImages();

  ImageProvider _imageProviderFor({
    required String assetPath,
    required String? customPath,
  }) {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      // Avoid blocking File.existsSync() on main isolate (fix #26).
      // Return FileImage directly; widget errorBuilder handles missing files.
      // For strict existence check, use _imageProviderForAsync with await file.exists().
      return FileImage(file);
    }
    return AssetImage(assetPath);
  }

  /// Async variant that performs non-blocking existence check (fix #26).
  // ignore: unused_element
  Future<ImageProvider> _imageProviderForAsync({
    required String assetPath,
    required String? customPath,
  }) async {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      if (await file.exists()) {
        return FileImage(file);
      }
    }
    return AssetImage(assetPath);
  }

  void _startIdleTimer() {
    _idleTimer?.cancel();
    if (!_idleTimerEnabled || _idleBlockedUntilUserMessage) return;
    _idleTimer = Timer(_idleDuration, _onIdleTimeout);
  }

  Future<void> _onIdleTimeout() async {
    if (!mounted || _isDisposed || !_idleTimerEnabled) {
      return;
    }

    if (_isInForeground && _navIndex == 0) {
      _idleTimer?.cancel();
      return;
    }

    // Keep polling if we timed out during a transient state
    // (not on chat, app not foreground, or currently busy).
    if (_isBusy || !_isInForeground || _navIndex != 0) {
      _startIdleTimer();
      return;
    }

    if (_idleConsumedAtUserMessageCount == _userMessageCount) return;
    _idleConsumedAtUserMessageCount = _userMessageCount;
    _idleBlockedUntilUserMessage = true;
    _idleTimer?.cancel();
    AppLogger.info(
        'Chat', 'In-app Idle timeout (Chat). Generating response...');

    try {
      final prompt = [
        {
          'role': 'system',
          'content':
              "$_zeroTwoSystemPrompt\nI've been quiet for a while. Send me a short, reactionary check-up message (max 15 words) because you're bored or miss me. Use '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}' or '${WaifuProfiles.currentPetName}'."
        },
        {'role': 'user', 'content': '...'}
      ];

      final aiMessage = await _apiService.sendConversation(prompt);
      if (aiMessage.isEmpty) return;

      _appendMessage(ChatMessage(role: 'assistant', content: aiMessage));
      _scrollToBottom();
      // Idle check-ins stay silent: Android posts its notification sound, but
      // must never read a full unsolicited message aloud.
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Chat', 'Idle AI generation error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PHASE 2: PERSONALITY ECOSYSTEM WIRING
  // ═══════════════════════════════════════════════════════════════════════════

  /// Called once on app startup — initializes all Phase 2 services.
  Future<void> _initPhase2() async {
    try {
      // Record activity for jealousy system (user opened app)
      await JealousyService.instance.recordActivity();

      // Initialize life events (first chat date tracking)
      await LifeEventsService.instance.initializeIfNeeded();

      // Check for jealousy message on return (show if absent 2h+)
      final personaName = WaifuProfiles.current.name;
      final jealousyMsg =
          await JealousyService.instance.getJealousyMessage(personaName);
      if (jealousyMsg != null && mounted) {
        // Delay slightly so app is fully loaded
        await Future.delayed(const Duration(seconds: 2));
        if (mounted && !_isDisposed) {
          _appendMessage(ChatMessage(role: 'assistant', content: jealousyMsg));
          _scrollToBottom();
        }
      }

      // Auto-detect alter ego mode from personality mood
      await AlterEgoService.instance
          .autoDetectFromMood(PersonalityEngine.instance.mood);

      // ── Next-Tier Presence Systems init ───────────────────────────
      RealWorldPresenceEngine.instance.startPolling();
      await HabitLifeService.instance.initialize();
      await HabitLifeService.instance.recordAppOpen();
      await SelfReflectionService.instance.loadModel();
      SimulatedLifeLoop.instance.initialize();
      await ConversationThreadMemory.instance.load();
      await PersonalWorldBuilder.instance.load();
      if (kDebugMode)
        AppLogger.debug('Phase2', 'Phase 2: All presence systems initialized');

      // ── Phase 3: Advanced Cognition Systems ────────────────────────
      await RelationshipProgressionService.instance.load();
      await MemoryTimelineService.instance.load();
      await MemoryTimelineService.instance.recordFirstMessageIfNeeded();
      await EmotionalRecoveryService.instance.loadPhase();
      await SignatureMomentsEngine.instance.recordFirstChatDate();
      // PresenceMessageGenerator reads credentials from SharedPreferences automatically
      await PresenceMessageGenerator.instance.initialize();
      // Initialize Smart Reply Service for context-aware suggestions
      await SmartReplyService.instance.initialize();
      if (kDebugMode)
        AppLogger.debug(
            'Phase2', 'Phase 3: Advanced cognition systems initialized');

      // Check for life event milestone (anniversary / day milestone)
      final milestoneBlock =
          await LifeEventsService.instance.checkAndTriggerMilestone();
      if (milestoneBlock != null) {
        // Will be included next time _refreshPhase2Extras runs
        if (kDebugMode)
          AppLogger.debug('Phase2', 'Life event milestone triggered!');
      }

      // Memory consolidation — rate-limited to once per 24h
      final prefs = PrefsCache.instance;
      final lastConsolMs = prefs.getInt(PrefsKeys.lastConsolidationMs) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastConsolMs > const Duration(hours: 24).inMilliseconds) {
        unawaited(
            SemanticMemoryService.instance.consolidateMemories().then((_) {
          prefs.setInt(PrefsKeys.lastConsolidationMs, nowMs);
        }));
      }

      if (kDebugMode) AppLogger.debug('Phase2', 'Phase 2 initialized');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'init error: $e');
    }
  }

  DateTime? _lastPhase2Refresh;
  static const int _phase2TtlSeconds = 300; // 5 minutes
  int _lastPhase2MsgCount = 0;

  /// Rebuilds the full context extras block — called before every LLM API call.
  /// Gathers: personality traits, emotional memories, RAG retrieval, context awareness,
  /// jealousy tone, alter ego mode, life events milestone.
  /// Optimized with parallel execution for independent operations.
  /// Caches result for [_phase2TtlSeconds] unless new user messages arrive.
  Future<void> _refreshPhase2Extras() async {
    // Skip if cache is still fresh AND no new user messages
    if (_lastPhase2Refresh != null) {
      final elapsed = DateTime.now().difference(_lastPhase2Refresh!).inSeconds;
      if (elapsed < _phase2TtlSeconds &&
          _messages.length == _lastPhase2MsgCount) {
        return;
      }
    }
    _lastPhase2MsgCount = _messages.length;
    _lastPhase2Refresh = DateTime.now();

    try {
      final buf = StringBuffer();

      // Run independent async operations in parallel for performance
      final lastUserMsg = _messages.reversed.firstWhere(
        (m) => m.role == 'user',
        orElse: () => ChatMessage(role: 'user', content: ''),
      );
      final recentUserMsgs = _messages.reversed
          .where((m) => m.role == 'user')
          .take(5)
          .map((m) => m.content)
          .toList();

      final results = await Future.wait([
        Future.value(PersonalityEngine.instance.buildPersonalityPromptBlock()),
        SemanticMemoryService.instance.buildSemanticContextBlock(
          currentMessage: lastUserMsg.content,
          recentMessages: recentUserMsgs,
          currentMood: PersonalityEngine.instance.mood,
        ),
        RagEmbeddingService.instance.buildRagContextBlock(lastUserMsg.content),
        ContextAwarenessService.instance.getContextBlock(),
        MasterStateObject.instance.buildMasterContextBlock(),
        JealousyService.instance.buildJealousyPromptBlock(),
        Future.value(AlterEgoService.instance.buildAlterEgoPromptBlock()),
        LifeEventsService.instance.checkAndTriggerMilestone(),
      ]);

      // Append all parallel results
      for (final result in results) {
        if (result != null && result.isNotEmpty) {
          buf.write(result);
        }
      }

      // Add synchronous blocks
      buf.write(
          RelationshipProgressionService.instance.getProgressionContextBlock());
      buf.write(MemoryTimelineService.instance.getTimelineContextBlock());
      buf.write(EmotionalRecoveryService.instance.getRecoveryContextBlock());
      buf.write(MultiAgentBrainService.instance.getPlanContextBlock());

      // Critic note from last exchange
      final prefs = PrefsCache.instance;
      final note = prefs.getString('mab_critic_note');
      if (note != null && note.isNotEmpty) {
        buf.writeln(
            '// [CRITIC NOTE from last response — self-correct]: $note');
        await prefs.remove('mab_critic_note');
      }

      _phase2PromptExtras = buf.toString();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'extras refresh error: $e');
      _phase2PromptExtras = '';
    }
  }

  /// Called after every AI reply — saves emotional memory + updates personality.
  Future<void> _phase2AfterReply(String assistantText) async {
    try {
      // Record activity (resets jealousy timer)
      await JealousyService.instance.recordActivity();

      // Auto-detect emotion in the reply and save as memory (if significant)
      final (emotion, importance) =
          EmotionalMemoryService.detectEmotion(assistantText);
      if (importance >= 0.5) {
        // Only save emotionally significant moments
        final waifuId = WaifuProfiles.normalize(_selectedPersona);
        await EmotionalMemoryService.instance.saveMemory(
          text: assistantText.length > 200
              ? assistantText.substring(0, 200)
              : assistantText,
          emotion: emotion,
          importance: importance,
          waifuId: waifuId,
        );
      }

      // Record user interaction in personality engine (normal positive chat)
      await PersonalityEngine.instance.onUserInteracted(wasNice: true);

      // Check for "I love you" in the last user message
      final lastUserMsg = _messages.lastWhere((m) => m.role == 'user',
          orElse: () => ChatMessage(role: '', content: ''));
      if (_containsLoveDeclaration(lastUserMsg.content)) {
        await PersonalityEngine.instance.onUserInteracted(wasFlirty: true);
        await LifeEventsService.instance.recordFirstLoveYou();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'after-reply error: $e');
    }
  }

  /// Checks if a message contains a love declaration.
  bool _containsLoveDeclaration(String text) {
    if (text.isEmpty) return false;
    final lower = text.toLowerCase();
    return lower.contains('i love you') ||
        lower.contains('i luv you') ||
        lower.contains('love u') ||
        lower.contains('love you so much') ||
        lower.contains('you mean everything') ||
        lower.contains('mai tumse pyar karta') ||
        lower.contains('i adore you');
  }

  // ═══════════════════════════════════════════════════════════════════════════

  // ── Phase 3: Slash command handler ──────────────────────────────────────────
  /// Returns true if a slash command was handled (no LLM call needed).
  Future<bool> _handlePhase3SlashCommand(String raw) async {
    final parts = raw.split(' ');
    final cmd = parts[0].toLowerCase();

    switch (cmd) {
      // /mood — show current personality state
      case '/mood':
        final pe = PersonalityEngine.instance;
        final reply = '🧠 Current Mood: ${pe.mood.label}\n'
            '❤️ Affection: ${pe.affection.round()}/100\n'
            '😈 Jealousy: ${pe.jealousy.round()}/100\n'
            '🤝 Trust: ${pe.trust.round()}/100\n'
            '😜 Playfulness: ${pe.playfulness.round()}/100\n'
            '💞 Dependency: ${pe.dependency.round()}/100';
        _appendMessage(ChatMessage(role: 'assistant', content: reply));
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /mode [name] — switch alter ego
      case '/mode':
        final modeName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
        if (modeName.isEmpty) {
          final currentMode = AlterEgoService.instance.currentMode;
          _appendMessage(ChatMessage(
            role: 'assistant',
            content: '🎭 Current mode: ${currentMode.label}\n'
                'Available: normal, tsundere, yandere, sleepy, assistant',
          ));
          if (mounted) setState(() => _isBusy = false);
          return true;
        }
        final success = await AlterEgoService.instance.setModeByName(modeName);
        if (success) {
          final newMode = AlterEgoService.instance.currentMode;
          final greeting = newMode.wakeGreeting.replaceAll('{name}', WaifuProfiles.currentPetName);
          _appendMessage(ChatMessage(role: 'assistant', content: greeting));
        } else {
          _appendMessage(ChatMessage(
            role: 'assistant',
            content:
                '❓ Unknown mode. Try: normal, tsundere, yandere, sleepy, assistant',
          ));
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /remember — pin the last AI memory forever
      case '/remember':
        final mems = await EmotionalMemoryService.instance.getAllMemories();
        if (mems.isEmpty) {
          _appendMessage(ChatMessage(
              role: 'assistant', content: '💭 No memories found yet.'));
        } else {
          await EmotionalMemoryService.instance.pinMemory(mems.first.id);
          _appendMessage(ChatMessage(
            role: 'assistant',
            content: '📌 Pinned to my heart forever: "${mems.first.text}"',
          ));
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /forget — delete the most recent emotional memory
      case '/forget':
        final mems = await EmotionalMemoryService.instance.getAllMemories();
        if (mems.isEmpty) {
          _appendMessage(
              ChatMessage(role: 'assistant', content: '💭 Nothing to forget.'));
        } else {
          final toForget = mems.first;
          await EmotionalMemoryService.instance.forgetMemory(toForget.id);
          _appendMessage(ChatMessage(
            role: 'assistant',
            content: '🌫️ Erased from my memory: "${toForget.text}"',
          ));
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /dream — show today's dream from ProactiveAIService
      case '/dream':
        final mood = PersonalityEngine.instance.mood;
        final dream = ProactiveAIService.generateDreamMessage(mood);
        _appendMessage(ChatMessage(role: 'assistant', content: '🌙 $dream'));
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /help — show all available commands
      case '/help':
        const helpText = '✨ Phase 3 Chat Commands:\n\n'
            '/mood — Show my current personality stats\n'
            '/mode [name] — Switch personality mode (normal/tsundere/yandere/sleepy/assistant)\n'
            '/remember — Pin the most recent memory forever\n'
            '/forget — Delete the most recent memory\n'
            '/dream — Show what I dreamed about last night\n'
            '/help — Show this message';
        _appendMessage(ChatMessage(role: 'assistant', content: helpText));
        if (mounted) setState(() => _isBusy = false);
        return true;

      default:
        return false; // Not a recognized command, fall through to normal AI
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════

  void _startProactiveTimer() {
    _proactiveMessageTimer?.cancel();
    _proactiveMessageTimer = Timer(_nextProactiveDelay, _proactiveTick);
  }

  Future<void> _proactiveTick() async {
    if (!mounted || _isDisposed) return;

    try {
      // Proactive check fires regardless of which screen is active.
      // ProactiveEngineService handles its own cooldown/gap logic.
      if (_proactiveEnabled && _isInForeground && !_isBusy) {
        if (kDebugMode)
          AppLogger.debug(
              'Proactive', 'Tick — checking ProactiveEngineService...');
        // Delegate to the advanced engine; it calls onMessage if a message
        // should fire. The onMessage callback is wired in _initProactiveEngine.
        await ProactiveEngineService.instance.checkNow();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Proactive', 'Proactive tick error: $e');
    } finally {
      if (mounted && !_isDisposed && _proactiveEnabled) {
        _proactiveMessageTimer = Timer(_nextProactiveDelay, _proactiveTick);
      }
    }
  }

  /// Wire ProactiveEngineService so its messages appear in the chat.
  void _initProactiveEngine() {
    _removeProactiveListener =
        ProactiveEngineService.instance.addListener((msg, trigger) async {
      if (!mounted || _isDisposed) return;

      final isChatScreenVisible = _isInForeground && _navIndex == 0;
      if (!isChatScreenVisible) {
        _appendMessage(ChatMessage(role: 'assistant', content: msg));
        _scrollToBottom();
        unawaited(_addNotifToHistory(msg));
      }

      // Show in-app notification popup if on another screen
      if (_navIndex != 0) {
        _showInAppNotificationPopup(msg);
      }
      // A proactive check-in should only use the notification alert. Reading
      // its full text aloud is disruptive when the user is using another app.
      if (kDebugMode) AppLogger.debug('ProactiveEngine', '$trigger → $msg');
    });
    // Start the proactive engine so random time messages and notifications work
    if (_proactiveEnabled) {
      ProactiveEngineService.instance.start();
    }
  }

  Future<void> _sendProactiveBackgroundNotification() async {
    // Skip if already on chat screen - ProactiveEngineService handles in-app messages
    if (_isInForeground && _navIndex == 0) return;

    try {
      final prompt = [
        {
          'role': 'system',
          'content':
              "$_zeroTwoSystemPrompt\nGenerate a very short, playful, and loving check-up message (max 10 words) because I haven't talked to you in a while. Use '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}' or '${WaifuProfiles.currentPetName}'."
        },
        {'role': 'user', 'content': '...'}
      ];

      final aiMessage = await _apiService.sendConversation(prompt)
          .timeout(const Duration(seconds: 20), onTimeout: () => '');
      if (aiMessage.isEmpty) return;

      _appendMessage(ChatMessage(role: 'assistant', content: aiMessage));
      await _addNotifToHistory(aiMessage);

      // We only show the notification here if we are indeed in foreground but on another screen index
      // Native service handles the real background notifications separately.
      if (_isInForeground && _navIndex != 0) {
        await _assistantModeService.showListeningNotification(
          status: WaifuProfiles.current.name,
          transcript: aiMessage,
          pulse: true,
        ).timeout(const Duration(seconds: 5), onTimeout: () {});
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Proactive', 'Proactive message error: $e');
    }
  }

  void _scheduleStartupTasks() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (kDebugMode)
          AppLogger.debug('Startup', '=== Requesting permissions ===');
        var micGranted = await _ensureMicPermission(requestIfNeeded: true);

        // Request Notification Permission for Android 13+
        if (await Permission.notification.isDenied) {
          await Permission.notification.request();
        }
        var canNotifications =
            await _assistantModeService.canPostNotifications();
        if (!canNotifications) {
          await _assistantModeService.requestNotificationPermission();
          await Future.delayed(const Duration(milliseconds: 600));
          canNotifications = await _assistantModeService.canPostNotifications();
        }

        if (mounted) {
          setState(() => _sp.notificationsAllowed = canNotifications);
        } else {
          _sp.notificationsAllowed = canNotifications;
        }

        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission granted: $micGranted');

        // Load user profile early for system prompt customization
        try {
          await UserProfileService.instance.load();
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug('Startup', 'UserProfileService load failed: $e');
        }

        // Sync custom personas from Firestore
        try {
          final settings = await FirestoreService().loadSettings();
          if (settings.containsKey('customPersonasList')) {
            await PrefsCache.instance.setString(
                PrefsKeys.customPersonasList, settings['customPersonasList']);
          }
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug('Startup', 'Failed to load custom personas from Firestore: $e');
        }

        // CRITICAL: Load persona BEFORE loading memory so we load the correct profile's chat history
        final prefs = PrefsCache.instance;
        final personaRaw = prefs.getString(_personaPrefKey) ?? 'Default';
        final persona = WaifuProfiles.getById(personaRaw).personaKey;
        _cp.selectedPersona = persona;
        if (kDebugMode) AppLogger.debug('Startup', 'Loaded persona: $persona');

        await _loadMemory(); // Load history early so it's ready when services start

        // Keep startup deterministic: config first, then wake engine.
        await _initServices();
        await _loadDevConfig();
        // Respect the user's saved wake word preference — no force-reset.
        await _loadWakePreferences();
        AppLogger.info(
            'WakeWord', 'Wake word enabled by user: $_wakeWordEnabledByUser');

        await _loadAssistantMode();

        if (micGranted && _wakeWordEnabledByUser) {
          AppLogger.info('Startup', '=== Initializing wake word ===');
          try {
            await _initWakeWord();
          } catch (e) {
            AppLogger.info('WakeWord', 'Init error: $e');
          }
          AppLogger.info('WakeWord', 'Wake word ready: $_wakeWordReady');
          if (_wakeWordReady) {
            AppLogger.info('Startup', '=== Starting wake word listening ===');
            try {
              await _ensureWakeWordActive();
            } catch (e) {
              AppLogger.info('WakeWord', 'Start error: $e');
            }
            AppLogger.info('Startup', '=== Wake word active ===');
          } else {
            AppLogger.info(
                'Startup', '=== Wake word initialization failed ===');
          }
        } else {
          AppLogger.info('Startup',
              '=== Skipping wake word (micGranted=$micGranted, enabled=$_wakeWordEnabledByUser) ===');
          await _wakeWordService.stop();
        }
        unawaited(_drainPendingProactiveMessages());
        _startIdleTimer();

        // ── Phase 2: Initialize personality ecosystem on startup ──
        unawaited(_initPhase2());

        if (mounted) {
          final startupImages = [
            WaifuProfiles.current.avatar,
            WaifuProfiles.current.outfit,
            ...WaifuProfiles.current.backgrounds,
          ];
          for (final asset in startupImages) {
            unawaited(precacheImage(AssetImage(asset), context));
          }
        }

        // Prompt to set O2 Launcher as default (one-time)
        unawaited(_promptSetDefaultLauncher());
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Startup', 'Startup task error: $e');
      }
    });
  }

  Future<bool> _ensureMicPermission({required bool requestIfNeeded}) async {
    try {
      var status = await Permission.microphone.status;
      if (kDebugMode)
        AppLogger.debug('Permissions', 'Mic permission status: $status');

      if (status.isGranted) {
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission already granted');
        return true;
      }

      if (status.isDenied) {
        if (!requestIfNeeded) {
          AppLogger.info(
              'Permissions', 'Mic permission denied (not requesting)');
          return false;
        }
        if (kDebugMode)
          AppLogger.debug(
              'Permissions', 'Permission denied, requesting now...');
        // Other widgets (activity rings, calendar, etc.) may request
        // permissions concurrently at startup, which makes permission_handler
        // throw "A request for permissions is already running". Retry instead
        // of letting the mic permission silently fail.
        for (int attempt = 0; attempt < 3; attempt++) {
          try {
            status = await Permission.microphone.request();
            break;
          } on PlatformException catch (e) {
            if (kDebugMode)
              AppLogger.debug(
                  'Permissions', 'Mic request raced, retry ${attempt + 1}: $e');
            await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
          }
        }
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Request result: $status');
      } else if (status.isPermanentlyDenied) {
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission permanently denied');
        if (mounted) {
          final shouldOpen = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              title: Text('Permission Required',
                  style: GoogleFonts.outfit(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold)),
              content: Text(
                'Microphone permission is permanently denied. Please enable it in app settings to use background features.',
                style: GoogleFonts.outfit(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                    height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Cancel',
                      style: GoogleFonts.outfit(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.54))),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Open Settings',
                      style: GoogleFonts.outfit(
                          color: Colors.lightGreenAccent,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
          if (shouldOpen == true) {
            await openAppSettings();
          }
        }
        return false;
      }

      if (status.isGranted) {
        AppLogger.info('Permissions', 'Mic permission granted after request');
        return true;
      }

      AppLogger.info(
          'Permissions', 'Microphone permission not granted. Status: $status');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required for wake word.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return false;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Permissions', 'Mic permission check error: $e');
      return false;
    }
  }

  Future<bool> _ensureBatteryOptimizationBypass({
    required bool requestIfNeeded,
  }) async {
    if (!Platform.isAndroid && !Platform.isLinux) return true;
    try {
      var ignoring =
          await _assistantModeService.isIgnoringBatteryOptimizations();
      if (!ignoring && requestIfNeeded) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Allow 'Unrestricted battery' for reliable background wake word.",
              ),
              duration: Duration(seconds: 4),
            ),
          );
        }
        await _assistantModeService.requestIgnoreBatteryOptimizations();
        await Future.delayed(const Duration(milliseconds: 700));
        ignoring = await _assistantModeService.isIgnoringBatteryOptimizations();
      }
      return ignoring;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('General', 'Battery optimization check error: $e');
      return false;
    }
  }

  void _appendMessage(ChatMessage message) {
    if (_isDisposed || !mounted) return;

    if (message.role == 'user' && message.content.trim().isNotEmpty) {
      _userMessageCount += 1;
      _idleBlockedUntilUserMessage = false;
      EmotionalMomentEngine.instance.recordUserMessage();
      ConversationPresenceService.instance.onUserReplied();
      AttentionFocusSystem.instance.onUserMessage(message.content);
      final topic = _detectTopic(message.content);
      unawaited(SelfReflectionService.instance.recordTopicMentioned(topic));
      unawaited(ConversationThreadMemory.instance
          .addMessage(role: 'user', content: message.content, topic: topic));
    } else if (message.role == 'assistant') {
      AttentionFocusSystem.instance.onAiMessageSent();
      ConversationPresenceService.instance.onAiMessageSent();
      // Update world state on each AI message
      unawaited(MasterStateObject.instance
          .onExchangeComplete(topic: _detectTopic(message.content)));
      unawaited(ConversationThreadMemory.instance.addMessage(
          role: 'assistant',
          content: message.content,
          topic: _detectTopic(message.content)));
    }

    // ── Liveliness: trigger particles + mood update on AI messages
    if (message.role == 'assistant' && message.content.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 200), () {
        _triggerParticles(message.content);
        _updateMoodLabel();
      });
    }

    // Ensure we are updating state for basic list additions
    setState(() {
      final int insertIndex = _messages.length;
      _messages.add(message);
      _listKey.currentState?.insertItem(insertIndex,
          duration: const Duration(milliseconds: 280));
    });

    unawaited(_saveMemory());
    // Mid-chat achievement popup on affection milestones
    _checkAndShowAchievementPopup();
  }

  void _checkAndShowAchievementPopup() {
    final pts = AffectionService.instance.points;
    // Fix #48: track last shown milestone instead of fragile additive tolerance window.
    // This ensures milestones are not missed when points jump over the tolerance range
    // and prevents duplicate popups when staying inside the window.
    const milestones = [
      AppLimits.achievement100Points,
      AppLimits.achievement500Points,
      AppLimits.achievement1000Points,
    ];
    const titles = {
      100: '100 Points of Love!',
      500: '500 Points – Soulmates!',
      1000: '1000 Points – Eternal Partners!',
    };
    // Lazy restore if initState restoration was missed (e.g., PrefsCache not ready at init).
    if (_lastShownAchievementMilestone == 0) {
      try {
        final stored = PrefsCache.instance.getInt('last_shown_achievement_milestone');
        if (stored != null) _lastShownAchievementMilestone = stored;
      } catch (_) {}
    }
    for (final m in milestones) {
      if (pts >= m && _lastShownAchievementMilestone < m) {
        _lastShownAchievementMilestone = m;
        try {
          unawaited(PrefsCache.instance.setInt('last_shown_achievement_milestone', m));
        } catch (_) {}
        _showAchievementPopup(titles[m]!);
        break;
      }
    }
  }

  // ── Quick Reply Suggestions ─────────────────────────────────────────────────

  Future<void> _setQuickReplies(String aiReply) async {
    try {
      // Get last few messages for context
      final contextMessages = _messages.reversed
          .take(5)
          .map((m) => m.content)
          .toList()
          .reversed
          .toList();

      // Generate smart replies using AI service
      final suggestions = await SmartReplyService.instance.generateReplies(
        lastMessage: aiReply,
        conversationContext: contextMessages,
        currentMood: PersonalityEngine.instance.mood.label,
        timeOfDay: DateTime.now(),
        maxSuggestions: 3,
      );

      // Extract text from suggestions
      final chips = suggestions.map((s) => s.text).toList();

      // Fallback to simple pattern matching if no suggestions
      if (chips.isEmpty) {
        final lower = aiReply.toLowerCase();
        if (lower.contains('morning') || lower.contains('good morning')) {
          chips.addAll(
              ['Good morning! 💕', 'Tell me something cute~', 'Play music 🎵']);
        } else if (lower.contains('music') || lower.contains('song')) {
          chips.addAll(
              ['Play next song ⏭️', 'Stop music 🎵', 'What song is this?']);
        } else if (lower.contains('miss') || lower.contains('love')) {
          chips.addAll(
              ['I love you too ❤️', 'Tell me more~', 'Show me something cute']);
        } else if (lower.contains('?')) {
          chips.addAll(['Yes 💕', 'No 😅', 'Tell me more~']);
        } else {
          chips.addAll(['That\'s cute 😊', 'Tell me more~', 'I love you ❤️']);
        }
      }

      if (mounted) _cp.quickReplies = chips;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('SmartReply', 'Smart reply error: $e');
      // Fallback to simple replies on error
      if (mounted) {
        _cp.quickReplies = [
          'That\'s cute 😊',
          'Tell me more~',
          'I love you ❤️'
        ];
      }
    }
  }

  // ── API Retry with Exponential Backoff ─────────────────────────────────────
  Future<String> _sendWithRetry(List<Map<String, dynamic>> payload,
      {int maxAttempts = 3, String? modelOverride}) async {
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final reply = await _apiService.sendConversation(payload,
            modelOverride: modelOverride);
        if (reply.isNotEmpty) return reply;
      } catch (e) {
        if (attempt == maxAttempts) rethrow;
        final delay = Duration(milliseconds: 800 * attempt);
        if (kDebugMode)
          AppLogger.debug('API',
              'attempt $attempt failed, retrying in ${delay.inMilliseconds}ms: $e');
        await Future.delayed(delay);
      }
    }
    return '';
  }

  // ── Sleep Timer for Music ──────────────────────────────────────────────────

  // ── Reaction Picker ────────────────────────────────────────────────────────
  void _showReactionPicker(BuildContext context, ChatMessage msg) {
    const reactions = ['❤️', '😂', '😮', '😢', '🔥', '👏', '💕', '✨'];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        child: GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          glow: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('React to this message',
                  style: GoogleFonts.outfit(
                      color: colors.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                'Pick a quick response for this assistant reply.',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: reactions.map((emoji) {
                  final isSelected = msg.reaction == emoji;
                  return GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      final isHeart = emoji == '❤️';
                      final isNew = msg.reaction != emoji;
                      setState(() {
                        final idx = _messages.indexWhere((m) => m.id == msg.id);
                        if (idx != -1) {
                          _messages[idx] = _messages[idx].copyWith(reaction: isSelected ? null : emoji);
                        } else {
                          // Fallback for pastMessages
                          final pIdx = _cp.pastMessages.indexWhere((m) => m.id == msg.id);
                          if (pIdx != -1) {
                            _cp.pastMessages[pIdx] = _cp.pastMessages[pIdx].copyWith(reaction: isSelected ? null : emoji);
                          }
                        }
                      });
                      if (isHeart && isNew && msg.role == 'assistant') {
                        await AffectionService.instance.addPoints(5);
                        if (mounted) setState(() {});
                        _showInAppNotificationPopup('+5 affection ❤️');
                      }
                      HapticFeedback.lightImpact();
                      unawaited(_saveMemory());
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? tokens.heroGradient
                            : LinearGradient(
                                colors: <Color>[
                                  tokens.panelElevated,
                                  tokens.panelMuted,
                                ],
                              ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? colors.primary.withValues(alpha: 0.42)
                              : tokens.outline,
                        ),
                        boxShadow: isSelected
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: colors.primary.withValues(alpha: 0.22),
                                  blurRadius: 18,
                                  spreadRadius: -2,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 26)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _startWakeWatchdog() {
    _wakeWatchdogTimer?.cancel();
    _wakeWatchdogTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted || _isDisposed) return;
      if (!_wakeWordEnabledByUser) return;
      unawaited(_ensureWakeWordActive());
    });
  }

  Future<void> _promptSetDefaultLauncher() async {
    if (!mounted) return;
    await LauncherSelectionHelper.instance.showIfNeeded(context);
  }

  Timer? _scheduledMsgTimer;
  final Set<String> _playedScheduledMsgs =
      {}; // prevent duplicate plays in same minute
  static const int _maxPlayedScheduledMsgs = 200;

  void _startScheduledMsgTimer() {
    _scheduledMsgTimer?.cancel();
    _scheduledMsgTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      if (!mounted || _isDisposed) return;
      if (Platform.isLinux) return; // No Firebase on Linux
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final now = DateTime.now();
      if (now.second > 30) return;

      try {
        final snap = await FirebaseFirestore.instance
            .collection('scheduled_messages')
            .doc(user.uid)
            .get();
        if (!snap.exists) return;

        final list = (snap.data()?['messages'] as List?) ?? [];
        final int currentDay = now.weekday; // 1 = Mon, 7 = Sun
        final int currentHour = now.hour;
        final int currentMinute = now.minute;

        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final enabled = m['enabled'] as bool? ?? false;
          final days = List<int>.from(m['days'] as List? ?? []);
          final hour = m['hour'] as int? ?? -1;
          final minute = m['minute'] as int? ?? -1;
          final String id = m['id'] as String? ?? '';
          final String message = m['message'] as String? ?? '';

          if (!enabled || !days.contains(currentDay)) continue;
          if (hour == currentHour && minute == currentMinute) {
            final playKey =
                '${id}_${now.year}_${now.month}_${now.day}_${hour}_$minute';
            if (!_playedScheduledMsgs.contains(playKey)) {
              // Cap set size to prevent unbounded growth
              if (_playedScheduledMsgs.length >= _maxPlayedScheduledMsgs) {
                _playedScheduledMsgs.clear();
              }
              _playedScheduledMsgs.add(playKey);

              if (mounted) {
                _appendMessage(
                    ChatMessage(role: 'assistant', content: message));

                // Show a quick visual indicator
                setState(() {
                  _showInAppNotif = true;
                  _inAppNotifText = '⏰ Scheduled: $message';
                });

                _inAppNotifHideTimer?.cancel();
                _inAppNotifHideTimer = Timer(const Duration(seconds: 5), () {
                  if (mounted) setState(() => _showInAppNotif = false);
                });
              }
            }
          }
        }
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Messages', 'Scheduled msg check error: $e');
      }
    });
    // Play set is cleared once on init; each key includes the date so it won't grow past daily unique messages.
  }

  Future<void> _loadWakePreferences() async {
    final prefs = PrefsCache.instance;
    final enabled =
        prefs.getBool(PrefsKeys.wakeWordEnabled) ?? true; // Default ON
    final idleEnabled = prefs.getBool(PrefsKeys.idleTimerEnabled) ?? true;
    final idleDuration = prefs.getInt(PrefsKeys.idleDurationSeconds) ?? 600;
    final proactiveInterval =
        prefs.getInt(PrefsKeys.proactiveIntervalSeconds) ?? 1800;
    final proactiveRandom =
        prefs.getBool(PrefsKeys.proactiveRandomEnabled) ?? true;
    final proactiveEn = prefs.getBool(PrefsKeys.proactiveEnabled) ?? true;
    final dualVoiceEnabled = prefs.getBool('dual_voice_enabled_v1') ?? false;
    final dualVoiceSecondary =
        prefs.getString('dual_voice_secondary_v1') ?? 'alloy';
    final liteModeEnabled = prefs.getBool('lite_mode_enabled_v1') ?? false;
    final appLockEnabled = prefs.getBool('app_lock_enabled') ?? false;

    final advancedMemoryLimit =
        prefs.getInt('flutter.advanced_memory_limit') ?? 15;
    final advancedDebugLogs =
        prefs.getBool('flutter.advanced_debug_logs') ?? false;
    final advancedStrictWake =
        prefs.getBool('flutter.advanced_strict_wake') ?? false;

    final voiceModel = prefs.getString(PrefsKeys.voiceModel) ?? 'english';
    final persona = prefs.getString(_personaPrefKey) ?? 'Default';

    // Provider-managed settings:
    _sp.dualVoiceEnabled = dualVoiceEnabled;
    _sp.dualVoiceSecondary = dualVoiceSecondary;
    _sp.liteModeEnabled = liteModeEnabled;
    _sp.appLockEnabled = appLockEnabled;
    _sp.advancedMemoryLimit = advancedMemoryLimit;
    _sp.advancedDebugLogs = advancedDebugLogs;
    _sp.advancedStrictWake = advancedStrictWake;

    if (mounted) {
      setState(() {
        _wakeWordEnabledByUser = enabled;
        _idleTimerEnabled = idleEnabled;
        _idleDurationSeconds = idleDuration;
        _proactiveIntervalSeconds = proactiveInterval;
        _proactiveRandomEnabled = proactiveRandom;
        _proactiveEnabled = proactiveEn;
        _voiceModel = voiceModel;
        _selectedPersona = persona;
      });
    } else {
      _wakeWordEnabledByUser = enabled;
      _idleTimerEnabled = idleEnabled;
      _idleDurationSeconds = idleDuration;
      _proactiveIntervalSeconds = proactiveInterval;
      _proactiveRandomEnabled = proactiveRandom;
      _proactiveEnabled = proactiveEn;
      _voiceModel = voiceModel;
      _selectedPersona = persona;
    }
    _syncLiteModeRuntime();
    if (_idleTimerEnabled) {
      _startIdleTimer();
    } else {
      _idleTimer?.cancel();
    }
    // Ensure proactive scheduler uses loaded saved values immediately.
    _startProactiveTimer();
    // Apply loaded voice model to TTS service
    _applyVoiceModelToTts(_voiceModel);
  }

  void _syncLiteModeRuntime() {
    // lite mode only affects particles/background — handled by AdaptivePerformanceEngine
  }

  Future<void> _toggleLiteMode() async {
    await _sp.toggleLiteMode();
    _syncLiteModeRuntime();
  }

  Future<void> _toggleDailyRitualAutoShow() async {
    await _sp.toggleDailyRitualAutoShow();
  }

  Future<void> _toggleAppLock() async {
    await _sp.toggleAppLock();
    appLockKey.currentState?.updateLockStatus(_appLockEnabled);
  }

  Future<void> _persistWakeWordEnabled(bool enabled) async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.wakeWordEnabled, enabled);
  }

  Future<void> _toggleWakeWordEnabled() async {
    final next = !_wakeWordEnabledByUser;

    if (next) {
      final hasMic = await _ensureMicPermission(requestIfNeeded: true);
      if (!hasMic) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Microphone permission is required for wake word detection. Please enable it in app settings.'),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }
    }

    await _persistWakeWordEnabled(next);

    if (mounted) {
      setState(() => _wakeWordEnabledByUser = next);
    } else {
      _wakeWordEnabledByUser = next;
    }
    unawaited(_ensureWakeWordActive());

    if (!_wakeWordEnabledByUser) {
      _wakeWordReady = false;
      await _wakeWordService.stop();
      if (_assistantModeEnabled) {
        await _assistantModeService.setWakeMode(false);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wake word disabled')),
        );
      }
      return;
    }

    // Clear any stale suspend flag so wake word can actually start.
    _suspendWakeWord = false;
    if (!_wakeWordReady) {
      await _initWakeWord();
    }
    await _ensureWakeWordActive();
    if (_assistantModeEnabled) {
      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled &&
            !_isInForeground &&
            hasMic &&
            _wakeWordEnabledByUser,
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wake word enabled')),
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _removeProactiveListener?.call();
    _removeProactiveListener = null;
    WidgetsBinding.instance.removeObserver(this);
    _backgroundTransitionTimer?.cancel();
    _idleTimer?.cancel();
    _proactiveMessageTimer?.cancel();
    _wakeEffectTimer?.cancel();
    _wakeWatchdogTimer?.cancel();
    _titleTapResetTimer?.cancel();
    _logoTapResetTimer?.cancel();
    _wakeInitRetryTimer?.cancel();
    _widgetRefreshTimer?.cancel();
    _busyTimer?.cancel();
    _inputStuckWatchdog?.cancel();
    _togglingMicTimeout?.cancel();
    _scrollDebounceTimer?.cancel();
    _inAppNotifHideTimer?.cancel();
    _searchDebounce?.cancel();
    _scheduledMsgTimer?.cancel();
    _affectionSub?.cancel();
    // #27 FIX: dispose() is synchronous — async services must be cleaned via unawaited.
    // Fire-and-forget is intentional here: awaiting would block super.dispose() and risk
    // use-after-dispose if framework expects immediate teardown. Errors are swallowed
    // with catchError so they don't become unhandled exceptions; services handle
    // their own internal state cleanup and will be re-initialized on next mount.
    unawaited(_speechService.cancel().catchError((Object e) {
      if (kDebugMode) AppLogger.debug('Dispose', 'speech cancel error: $e');
    }));
    unawaited(_ttsService.stop().catchError((Object e) {
      if (kDebugMode) AppLogger.debug('Dispose', 'tts stop error: $e');
    }));
    unawaited(_wakeWordService.dispose().catchError((Object e) {
      if (kDebugMode) AppLogger.debug('Dispose', 'wake dispose error: $e');
    }));
    // #302: tear down the long-lived singletons so their timers/streams don't
    // outlive the app. Guarded — a missing dispose() shouldn't crash teardown.
    for (final disposeFn in [
      () => ProactiveAIService.instance.dispose(),
      () => RealWorldPresenceEngine.instance.dispose(),
      () => SimulatedLifeLoop.instance.dispose(),
    ]) {
      try {
        disposeFn();
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Dispose', 'singleton dispose error: $e');
      }
    }
    // #267: release the shared HTTP client.
    disposeHttpClient();
    _animationController.dispose();
    _scrollController.dispose();
    _textController.dispose();
    _chatFocusNode.dispose();
    _chatSearchController.dispose();
    _intentSub?.cancel();
    _shareIntentStreamTimer?.cancel();
    _shareIntentInitialTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;
    _backgroundTransitionTimer?.cancel();

    if (state == AppLifecycleState.resumed) {
      _suspendWakeWord = false;
      if (_assistantModeEnabled) {
        // Hand-off: stop native wake first, then restore Flutter wake.
        unawaited(() async {
          await _assistantModeService.setProactiveMode(false);
          await _assistantModeService.setWakeMode(false);
          if (!_wakeWordReady) {
            await _initWakeWord();
          }
          await _ensureWakeWordActive();
          await _drainPendingProactiveMessages();
        }());
        return;
      }

      if (!_wakeWordReady) {
        unawaited(_initWakeWord());
      }
      unawaited(_ensureWakeWordActive());
      unawaited(_drainPendingProactiveMessages());
      return;
    }

    // Ignore transient inactive state (e.g. notification shade, quick overlays)
    // to avoid false background wake/mic transitions and audible system cues.
    if (state == AppLifecycleState.inactive) {
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // Capture state now so the timer callback doesn't race against a
      // subsequent resumed event that may flip _isInForeground back to true.
      final capturedState = state;
      _backgroundTransitionTimer = Timer(const Duration(milliseconds: 450), () {
        if (_isDisposed) return;
        // Only proceed if we are still in the non-foreground state that
        // triggered this timer (guards against rapid pause→resume transitions).
        if (capturedState == AppLifecycleState.resumed) return;
        if (_assistantModeEnabled) {
          unawaited(_enterBackgroundAssistantMode());
        } else {
          unawaited(_speechService.stopListening());
          if (_wakeWordEnabledByUser) {
            _suspendWakeWord = false;
            unawaited(_ensureWakeWordActive());
          } else {
            unawaited(_wakeWordService.stop());
          }
        }
      });
    }
  }

  Future<void> _drainPendingProactiveMessages() async {
    if (_drainPendingInProgress) return;
    _drainPendingInProgress = true;
    try {
      final prefs = PrefsCache.instance;
      final snapshotRaw =
          prefs.getString(PrefsKeys.pendingProactiveMessages) ?? '[]';
      final snapshot = _decodePendingQueue(snapshotRaw);
      final list = snapshot;
      if (list.isNotEmpty) {
        bool addedAny = false;
        for (var l in list) {
          final parsed = _parsePendingEntry(l);
          if (parsed == null) continue;
          final role = parsed['role'] ?? 'assistant';
          final text = parsed['content'] ?? '';

          if (text.isNotEmpty) {
            final safeRole = role == 'user' ? 'user' : 'assistant';
            _appendMessage(ChatMessage(role: safeRole, content: text));
            if (safeRole == 'assistant') {
              _addNotifToHistory(text);
            }
            addedAny = true;
          }
        }
        if (addedAny) {
          _scrollToBottom();
          await _saveMemory();
        }
        final latestRaw =
            prefs.getString(PrefsKeys.pendingProactiveMessages) ?? '[]';
        final latest = _decodePendingQueue(latestRaw);
        final remaining =
            _subtractDrainedEntries(latest: latest, drained: list);
        await prefs.setString(
            PrefsKeys.pendingProactiveMessages, jsonEncode(remaining));
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Messages', 'Error reading pending messages: $e');
    } finally {
      _drainPendingInProgress = false;
    }
  }

  List<dynamic> _decodePendingQueue(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Component', 'error: $e');
    }
    return const [];
  }

  Map<String, String>? _parsePendingEntry(dynamic raw) {
    String role = 'assistant';
    String text = '';
    if (raw is Map) {
      role = (raw['role'] ?? 'assistant').toString().trim().toLowerCase();
      text = (raw['content'] ?? '').toString().trim();
    } else {
      text = raw.toString().trim();
    }
    if (text.isEmpty) return null;
    final safeRole = role == 'user' ? 'user' : 'assistant';
    return {
      'role': safeRole,
      'content': text,
    };
  }

  String _pendingEntryKey(Map<String, String> entry) {
    return '${entry['role'] ?? 'assistant'}\u0001${entry['content'] ?? ''}';
  }

  List<Map<String, String>> _subtractDrainedEntries({
    required List<dynamic> latest,
    required List<dynamic> drained,
  }) {
    final drainedCount = <String, int>{};
    for (final item in drained) {
      final parsed = _parsePendingEntry(item);
      if (parsed == null) continue;
      final key = _pendingEntryKey(parsed);
      drainedCount[key] = (drainedCount[key] ?? 0) + 1;
    }

    final remaining = <Map<String, String>>[];
    for (final item in latest) {
      final parsed = _parsePendingEntry(item);
      if (parsed == null) continue;
      final key = _pendingEntryKey(parsed);
      final take = drainedCount[key] ?? 0;
      if (take > 0) {
        drainedCount[key] = take - 1;
      } else {
        remaining.add(parsed);
      }
    }
    return remaining;
  }

  Future<void> _enterBackgroundAssistantMode() async {
    // Background priority: native assistant service owns wake/STT while app is not foreground.
    await _speechService.stopListening();
    await _ttsService.stop();

    _isAutoListening = false;
    _isSpeaking = false;
    _isManualMicSession = false;
    _suspendWakeWord = true;

    try {
      // Flush current preference values to FlutterSharedPreferences NOW so that
      // syncBackgroundWakeFromFlutterPrefs() in the native service reads fresh
      // values even if the native service is restarted after a swipe-away.
      final prefs = PrefsCache.instance;
      await prefs.setBool(PrefsKeys.wakeWordEnabled, _wakeWordEnabledByUser);
      await prefs.setBool(
          PrefsKeys.assistantModeEnabled, _assistantModeEnabled);
      await prefs.setBool(PrefsKeys.proactiveEnabled, _proactiveEnabled);

      await _assistantModeService.start(
        apiKey: _devApiKeyOverride.isNotEmpty
            ? _devApiKeyOverride
            : (dotenv.env['API_KEY'] ?? ''),
        apiUrl:
            _devApiUrlOverride.isNotEmpty ? _devApiUrlOverride : _defaultApiUrl,
        model: _devModelOverride.trim().isNotEmpty
            ? _devModelOverride.trim()
            : _defaultModel,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: const {
          'aisha',
          'lulwa',
          'noura',
          'abdullah',
          'fahad',
          'sultan',
          'arabic'
        }.contains(_voiceModel)
            ? 'canopylabs/orpheus-arabic-saudi'
            : 'canopylabs/orpheus-v1-english',
        ttsVoice: _voiceModel == 'arabic'
            ? 'aisha'
            : _voiceModel == 'english'
                ? 'autumn'
                : _voiceModel,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveIntervalSeconds * 1000,
        proactiveRandomEnabled: _proactiveRandomEnabled,
        requireMicrophone: (Platform.isAndroid || Platform.isLinux) && _wakeWordEnabledByUser,
      );
      // App is outside foreground now: allow proactive notifications if enabled.
      await _assistantModeService.setProactiveMode(_proactiveEnabled);
      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled && hasMic && _wakeWordEnabledByUser,
      );
      // We no longer stop the Flutter ONNX wake word engine in the background.
      // The native service will keep the process alive, and Dart will handle wake word.
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('WakeWord', 'Background wake start error: $e');
    }
  }

  Future<void> _initServices() async {
    try {
      await _speechService.init();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Speech', 'Speech init error: $e');
    }
    try {
      await MusicPlayerService.initHandler();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Music', 'AudioService init error: $e');
    }
    try {
      await MusicPlayerService.instance.init();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Music', 'Music player init error: $e');
    }
  }

  Future<void> _initWakeWord() async {
    if (_isDisposed || _wakeWordReady || _wakeInitInProgress) {
      AppLogger.info('WakeWord',
          'skipped (disposed=$_isDisposed ready=$_wakeWordReady inProgress=$_wakeInitInProgress)');
      return;
    }
    if (!_wakeWordEnabledByUser) {
      AppLogger.info('WakeWord', 'skipped (user disabled)');
      return;
    }
    if (Platform.isLinux) {
      AppLogger.info('WakeWord', 'skipped on Linux (using Linux platform adapter wake word)');
      return;
    }
    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (!hasMic) {
      AppLogger.info('WakeWord', 'skipped (no mic permission)');
      return;
    }
    _wakeInitInProgress = true;
    try {
      AppLogger.info('WakeWord', 'Starting ONNX wake word initialization...');
      await _wakeWordService.init(_onWakeWordDetected);
      // Apply strict/relaxed thresholds based on user setting
      _wakeWordService.setStrictMode(_advancedStrictWake);
      _wakeWordReady = true;
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryCount = 0;
      AppLogger.info('WakeWord', 'SUCCESS');
    } catch (e, st) {
      AppLogger.info('WakeWord', 'FAILED - $e\n$st');

      _wakeInitRetryCount++;
      if (_wakeInitRetryCount > _maxWakeInitRetries) {
        AppLogger.info('WakeWord',
            'Max retries ($_maxWakeInitRetries) reached, giving up');
        return;
      }
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryTimer = Timer(const Duration(seconds: 8), () {
        if (mounted && !_wakeWordReady) {
          AppLogger.info('WakeWord',
              'Retrying after 8 seconds (attempt $_wakeInitRetryCount/$_maxWakeInitRetries)');
          unawaited(_initWakeWord());
        }
      });
    } finally {
      _wakeInitInProgress = false;
    }
  }

  Future<void> _onWakeWordDetected(int keywordIndex) async {
    try {
      if (_isDisposed || !mounted) return;
      if (!_wakeWordEnabledByUser) return;
      if (_isManualMicSession) return;
      final now = DateTime.now();
      if (_lastWakeDetectedAt != null &&
          now.difference(_lastWakeDetectedAt!) < _wakeDetectCooldown) {
        return;
      }
      if (_isBusy || _isSpeaking || _speechService.listening) {
        return;
      }

      // Set cooldown immediately to block concurrent detections before any await
      _lastWakeDetectedAt = now;

      // --- STAGE 2 VERIFICATION (Optional Groq Whisper Bypass for Anti-False Alarms) ---
      // Re-enabled to categorically eliminate all false-positive triggers from background noise.
      const bool useSmartVerification = true;

      if (useSmartVerification) {
        final audioData = _wakeWordService.getRecentAudio();
        if (audioData.isNotEmpty) {
          final isValid = await _verifyWakeWordWithGroq(audioData);
          if (!isValid) {
            return; // False alarm rejected by STT, silently ignore!
          }
        }
      }
      // ---------------------------------------------------------------------

      if (!mounted || _isDisposed) return;
      _showWakeEffect();

      // Map keywordIndex to wake word label
      String wakeName = '';
      try {
        final loaded = _wakeWordService.loadedKeywords;
        if (keywordIndex >= 0 && keywordIndex < loaded.length) {
          wakeName = loaded[keywordIndex];
        }
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Component', 'error: $e');
      }

      // Show overlay on wake word regardless of which screen is active
      bool isBackground = _appLifecycleState != AppLifecycleState.resumed;
      if ((Platform.isAndroid || Platform.isLinux) && _wakePopupEnabled) {
        await _assistantModeService.showOverlay(
          status: 'Wake word detected',
          transcript: wakeName.isNotEmpty ? wakeName : 'Speak your command',
        );
      } else if (isBackground) {
        await _assistantModeService.bringToFront();
      }

      await _showBackgroundListeningNotification(
        status: 'Wake word detected',
        transcript: wakeName,
        pulse: _soundOnWake,
      );

      _suspendWakeWord = true;
      await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
      await Future.delayed(const Duration(milliseconds: 80));
      if (!mounted || _isDisposed) return;
      if (!_speechService.listening && !_isBusy) {
        await _startSttFromWake();
      }
    } catch (e) {
      // ignore: avoid_print
      if (kDebugMode) AppLogger.debug('WakeWord', 'callback error: $e');
      await _showBackgroundListeningNotification(
        status: 'Mic error',
        transcript: 'Retrying wake word...',
      ).timeout(const Duration(seconds: 3), onTimeout: () {});
      await _ensureWakeWordActive();
    }
  }

  Future<bool> _verifyWakeWordWithGroq(Float32List pcmData) async {
    final keys = [
      ...(_devApiKeyOverride.trim().split(',').map((k) => k.trim())),
      ...(dotenv.env['API_KEY'] ?? '').split(',').map((k) => k.trim()),
    ].where((k) => k.isNotEmpty).toList();

    if (keys.isEmpty) return true; // allow if no key (fallback to broken ONNX)
    final apiKey = keys.first;

    try {
      final wavBytes = _pcmToWav(pcmData, 16000);
      var request = http.MultipartRequest('POST',
          Uri.parse(ApiConfig.groqTranscriptionUrl));
      request.headers['Authorization'] = 'Bearer $apiKey';
      request.fields['model'] = 'whisper-large-v3-turbo';
      request.fields['language'] = 'en';
      request.fields['prompt'] = '${WaifuProfiles.current.name.toLowerCase()} ${WaifuProfiles.currentPetName}';
      request.files.add(
          http.MultipartFile.fromBytes('file', wavBytes, filename: 'wake.wav'));

      final response = await request.send().timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final respStr = await response.stream.bytesToString();
        final json = jsonDecode(respStr);
        final text = (json['text'] as String?)?.toLowerCase() ?? '';
        final cleanText = text.replaceAll(RegExp(r'[^a-z0-9]'), '');

        // ignore: avoid_print
        if (kDebugMode) AppLogger.debug('WakeGuard', 'STT Transcript: "$text"');

        if (cleanText.contains('zerotwo') ||
            cleanText.contains('02') ||
            cleanText.contains('zero2') ||
            cleanText.contains('0two') ||
            (cleanText.contains('zero') && cleanText.contains('two')) ||
            cleanText.contains(WaifuProfiles.currentPetName.toLowerCase())) {
          return true; // Confirmed!
        }
        AppLogger.info('WakeGuard', 'False trigger REJECTED: "$cleanText"');
        return false;
      }
    } catch (e) {
      // ignore: avoid_print
      AppLogger.info('WakeGuard', 'STT verifier failed (allowing through): $e');
    }
    // ⚠️ IMPORTANT: Return TRUE on failure so a network/timeout issue
    // does NOT permanently disable the wake word. Only reject if we got
    // a valid STT response that clearly did NOT match.
    return true;
  }

  /// #51 Extracted to `lib/utils/pcm_wav_utils.dart` for testability.
  /// Prefer an audio conversion package (e.g. `flutter_sound` `pcmToWav`)
  /// for robustness; this wrapper delegates to the extracted util.
  Uint8List _pcmToWav(Float32List pcmData, int sampleRate) =>
      pcm_wav.pcmToWav(pcmData, sampleRate);

  void _showWakeEffect() {
    if (_isDisposed) return;
    _wakeEffectTimer?.cancel();
    if (mounted) {
      setState(() => _wakeEffectVisible = true);
    } else {
      _wakeEffectVisible = true;
    }
    if (_hapticFeedbackEnabled) {
      HapticFeedback.lightImpact();
    }
    _wakeEffectTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted && !_isDisposed) {
        setState(() => _wakeEffectVisible = false);
      } else {
        _wakeEffectVisible = false;
      }
    });
  }

  Future<void> _ensureWakeWordActive() {
    final inFlight = _ensureWakeWordActiveTask;
    if (inFlight != null) {
      return inFlight;
    }

    final task = _ensureWakeWordActiveInternal();
    _ensureWakeWordActiveTask = task;
    task.whenComplete(() {
      if (identical(_ensureWakeWordActiveTask, task)) {
        _ensureWakeWordActiveTask = null;
      }
    });
    return task;
  }

  Future<void> _ensureWakeWordActiveInternal() async {
    if (!mounted || _isDisposed) return;

    if (!_wakeWordEnabledByUser) {
      if (_wakeWordService.isRunning) {
        // ignore: avoid_print
        AppLogger.info('WakeGuard', 'Stopping: user disabled wake word');
        await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
      }
      _wakeWordReady = false;
      return;
    }

    // In background assistant mode, native service handles foreground priority for closed-app reliability.
    // The Flutter ONNX model will continue running to detect wake words.
    // (We removed the old behavior of stopping _wakeWordService here).

    // While an actual mic/audio flow is active, keep wake engine paused.
    // Only block when STT is actively recording (not just when auto-listen mode is enabled).
    // NOTE: Do NOT check _speechService.listening alone here — the speech_to_text
    // plugin's MediaRecorder initialization briefly sets listening=true,
    // which falsely kills our AudioRecord. The app-level flags below already
    // cover all real STT usage (wake→STT sets _suspendWakeWord, auto-listen
    // sets _isAutoListening, etc.)
    if (_isSpeaking ||
        _isBusy ||
        (_isAutoListening && _speechService.listening)) {
      AppLogger.info('WakeGuard',
          'Blocked: speaking=$_isSpeaking busy=$_isBusy autoListen=$_isAutoListening sttListening=${_speechService.listening}');
      if (_wakeWordService.isRunning) {
        await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
      }
      return;
    }

    // Auto-clear suspend flag only when STT is not actively recording and
    // no manual mic session is in progress. Prevents the flag from getting
    // stuck after a wake→STT→response cycle, while also preventing the wake
    // word from restarting mid-session when user tapped the mic button.
    if (_suspendWakeWord && !_speechService.listening && !_isManualMicSession) {
      AppLogger.info('WakeGuard', 'Auto-clearing _suspendWakeWord');
      _suspendWakeWord = false;
    }

    if (_wakeWordService.isRunning) {
      return;
    }

    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (!hasMic) {
      AppLogger.info('WakeGuard', 'No mic permission');
      return;
    }

    if (!_wakeWordReady) {
      AppLogger.info('WakeGuard', 'Initializing wake word...');
      await _initWakeWord();
      if (!_wakeWordReady) {
        // ignore: avoid_print
        if (kDebugMode) AppLogger.debug('WakeGuard', 'Init failed, giving up');
        return;
      }
    }

    try {
      AppLogger.info('WakeGuard', 'Starting wake word service...');
      await _wakeWordService.start().timeout(const Duration(seconds: 10), onTimeout: () {});
      AppLogger.info('WakeGuard', 'Wake word service started OK');
    } catch (e) {
      AppLogger.info('WakeWord', 'start error: $e');
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && !_isDisposed) {
          unawaited(_initWakeWord());
        }
      });
    }
  }

  void _onSpeechStatusChanged(String status) {
    if (!mounted || _isDisposed) return;
    final updatesUi =
        status == 'listening' || status == 'done' || status == 'notListening';
    if (updatesUi) {
      setState(() {});
    }
    if (status == 'listening') {
      unawaited(_showBackgroundListeningNotification(
        status: 'Listening...',
        transcript: '',
      ));
    } else if (status == 'done' || status == 'notListening') {
      if (_isManualMicSession && status == 'done') {
        // Only clear on 'done' (actual recording completion), NOT on
        // 'notListening' which fires during recover()/cancel() as a side
        // effect. Clearing on 'notListening' would abort _toggleManualMicInner
        // mid-start because recover() fires notListening synchronously.
        _isManualMicSession = false;
        _suspendWakeWord = false;
        unawaited(_setBackgroundIdleNotification());
        if (mounted) setState(() {});
        return;
      }
      unawaited(_setBackgroundIdleNotification());
      if (!_lastWakeResultHadCommand && !_isManualMicSession) {
        _consecutiveWakeMisses++;
      }
      _lastWakeResultHadCommand = false;
      _suspendWakeWord = false;
      final backoffDelay = (_consecutiveWakeMisses > 3)
          ? const Duration(seconds: 30)
          : (_consecutiveWakeMisses > 1)
              ? const Duration(seconds: 15)
              : const Duration(seconds: 5);
      if (_consecutiveWakeMisses > 0 && _consecutiveWakeMisses <= 3) {
        Future.delayed(backoffDelay, () {
          if (mounted && !_isDisposed) _ensureWakeWordActive();
        });
      } else if (_consecutiveWakeMisses > 3) {
        Future.delayed(backoffDelay, () {
          if (!mounted || _isDisposed) return;
          _consecutiveWakeMisses = 0;
          _ensureWakeWordActive();
        });
      } else {
        unawaited(_ensureWakeWordActive());
      }
    }
  }

  void _onSpeechError(String error) {
    if (kDebugMode) AppLogger.debug('Speech', 'Speech error: $error');
    unawaited(_showBackgroundListeningNotification(
      status: 'Mic error',
      transcript: 'Trying to recover...',
    ));
    unawaited(_recoverMicAndWake());
  }

  Future<void> _startSttFromWake() async {
    _isManualMicSession = false;
    var started = await _speechService.startListening();
    if (started) return;
    if (!mounted || _isDisposed) return;

    await _speechService.recover();
    if (!mounted || _isDisposed) return;
    started = await _speechService.startListening();
    if (!started) {
      _suspendWakeWord = false;
      await _showBackgroundListeningNotification(
        status: "Can't use mic",
        transcript: 'Check mic permission / other app using mic',
      );
      await _ensureWakeWordActive();
    }
  }

  Future<void> _recoverMicAndWake() async {
    await _speechService.stopListening().timeout(const Duration(seconds: 5), onTimeout: () {});
    await Future.delayed(const Duration(milliseconds: 300));
    await _speechService.recover().timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (!mounted || _isDisposed) return;
    _suspendWakeWord = false;
    await _ensureWakeWordActive();
  }

  void _checkApiKey() {
    String key = _devApiKeyOverride.trim().isNotEmpty
        ? _devApiKeyOverride
        : (dotenv.env['API_KEY'] ?? '');
    final nextStatus = key.isNotEmpty ? 'Systems Online' : 'API Key Error';
    if (_apiKeyStatus == nextStatus) return;
    // Write directly to ChatProvider — it handles notifyListeners.
    // Avoid setState here because initState → addPostFrameCallback
    // can fire during the build phase, and setState triggers
    // notifyListeners which marks InheritedProviderScope dirty
    // while the framework is still building descendants.
    _cp.apiKeyStatus = nextStatus;
  }

  Future<void> _saveMemory() async {
    final all = [..._pastMessages, ..._messages];
    final start = all.length > 500 ? all.length - 500 : 0;
    final messagesToSave = all.skip(start).toList();
    
    if (kDebugMode) {
      AppLogger.debug('Memory', '=== SAVING CHAT HISTORY ===');
      AppLogger.debug('Memory', 'Selected Persona: $_selectedPersona');
      AppLogger.debug('Memory', 'Saving ${messagesToSave.length} messages to: chats_$_selectedPersona');
    }
    
    // Always persist to local cache immediately
    unawaited(LocalCacheService.saveMessages(messagesToSave, personaId: _selectedPersona));
    
    try {
      await FirestoreService().saveChatHistory(messagesToSave, personaId: _selectedPersona);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Chat', 'Failed to save chat history: $e');
    }
  }

  Future<void> _loadMemory() async {
    if (!mounted || _isDisposed) return;
    _messages.clear();
    _pastMessages.clear();

    if (kDebugMode) {
      AppLogger.debug('Memory', '=== LOADING CHAT HISTORY ===');
      AppLogger.debug('Memory', 'Selected Persona: $_selectedPersona');
      AppLogger.debug('Memory', 'Firestore collection will be: chats_$_selectedPersona');
    }

    List<ChatMessage> saved = [];
    try {
      saved = await FirestoreService().loadChatHistory(personaId: _selectedPersona);
      
      if (kDebugMode) {
        AppLogger.debug('Memory', 'Loaded ${saved.length} messages from Firestore');
      }
      
      // If Firestore is empty (e.g. app was closed before debounce timer finished syncing to cloud),
      // fallback to our robust local cache.
      if (saved.isEmpty) {
        final local = await LocalCacheService.loadMessages(personaId: _selectedPersona);
        if (kDebugMode) {
          AppLogger.debug('Memory', 'Firestore empty, loaded ${local.length} from local cache');
        }
        if (local.isNotEmpty) {
           saved = local;
           // Push the local cache up to Firestore so they sync
           unawaited(FirestoreService().saveChatHistory(saved, personaId: _selectedPersona));
        }
      } else {
        // Persist to local cache for offline fallback
        unawaited(LocalCacheService.saveMessages(saved, personaId: _selectedPersona));
      }
    } catch (e) {
      AppLogger.info('Firestore', 'load failed, using local cache: $e');
      saved = await LocalCacheService.loadMessages(personaId: _selectedPersona);
      if (kDebugMode) {
        AppLogger.debug('Memory', 'Exception occurred, loaded ${saved.length} from local cache');
      }
    }
    final now = DateTime.now();

    // Keep the most recent 40 messages visible immediately to prevent the
    // "blank screen" effect on a new day. Older messages go to _pastMessages.
    const recentLimit = 40;
    if (saved.length > recentLimit) {
      _pastMessages.addAll(saved.sublist(0, saved.length - recentLimit));
      _messages.addAll(saved.sublist(saved.length - recentLimit));
    } else {
      _messages.addAll(saved);
    }

    AppLogger.debug('Memory',
        'LOADED MEMORY: active=${_messages.length}, past=${_pastMessages.length}');

    _userMessageCount = _messages
        .where((m) => m.role == 'user' && m.content.trim().isNotEmpty)
        .length;

    if (!mounted) return;
    setState(() {}); // trigger final tree layout update
    _scrollToBottom();

    // ── Daily morning greeting ────────────────────────────────────────────────
    // If today has no messages yet (fresh day OR brand new user), greet automatically.
    bool needsGreeting = true;
    if (_messages.isNotEmpty) {
      final lastMsgDate = _messages.last.timestamp;
      if (lastMsgDate.year == now.year && lastMsgDate.month == now.month && lastMsgDate.day == now.day) {
        needsGreeting = false;
      }
    }

    if (needsGreeting) {
      final hour = DateTime.now().hour;
      // Attempt to use l10n when context is available (State has context), fallback to hardcoded.
      String l10nGreeting(String fallback, String Function(AppLocalizations) l10nGetter) {
        try {
          if (mounted) {
            final l10n = AppLocalizations.of(context);
            // ignore: unused_local_variable — documents l10n migration path (#24)
            final localized = l10nGetter(l10n);
            if (localized.trim().isNotEmpty) {
              // Use generic l10n base for time-of-day; actual Darling phrasing stays until ARB updated
            }
          }
        } catch (_) {}
        return fallback;
      }

      final greeting = hour >= 6 && hour < 12
          ? l10nGreeting(
              "Good morning, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ ☀️ A new day with you... I couldn't be happier. How are you feeling today? 💕",
              (l) => l.greetingGoodMorning)
          : hour < 17
              ? l10nGreeting(
                  "Hey ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌸 Welcome back! New day, new memories for us. What's on your mind?",
                  (l) => l.greetingGoodAfternoon)
              : l10nGreeting(
                  "Good evening, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌙 I've been waiting all day. Want to talk?",
                  (l) => l.greetingGoodEvening);
      await Future.delayed(const Duration(seconds: 2));
      if (mounted && _messages.isEmpty) {
        _appendMessage(ChatMessage(role: 'assistant', content: greeting));
        unawaited(_ttsService.speak(greeting));
      }
    }

    // Load user profile (custom rules + waifu prompt override) from Firestore
    try {
      final profile = await FirestoreService().loadProfile();
      if (mounted) {
        setState(() {
          _customRules = profile['customRules'] as String? ?? '';
          _waifuPromptOverride = profile['promptOverride'] as String? ?? '';
        });
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Component', 'error: $e');
    }
  }

  void _showAchievementPopup(String title) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.amberAccent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: Colors.amberAccent.withValues(alpha: 0.6), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.amberAccent.withValues(alpha: 0.2),
                blurRadius: 12,
                spreadRadius: 2,
              )
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_rounded,
                  color: Colors.amberAccent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Achievement Unlocked!',
                        style: GoogleFonts.outfit(
                            color: Colors.amberAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    Text(title,
                        style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _loadDevConfig() async {
    final prefs = PrefsCache.instance;
    _sp.devApiKeyOverride = prefs.getString(PrefsKeys.devApiKeyOverride) ?? '';
    _sp.devModelOverride = prefs.getString(PrefsKeys.devModelOverride) ?? '';
    _sp.devApiUrlOverride = prefs.getString(PrefsKeys.devApiUrlOverride) ?? '';
    _sp.devSystemQuery = prefs.getString(PrefsKeys.devSystemQuery) ?? '';
    _sp.devWakeKeyOverride =
        prefs.getString(PrefsKeys.devWakeKeyOverride) ?? '';
    _sp.devTtsApiKeyOverride =
        prefs.getString(PrefsKeys.devTtsApiKeyOverride) ?? '';
    _sp.devTtsModelOverride =
        prefs.getString(PrefsKeys.devTtsModelOverride) ?? '';
    _sp.devTtsVoiceOverride =
        prefs.getString(PrefsKeys.devTtsVoiceOverride) ?? '';
    _sp.devBrevoApiKeyOverride =
        prefs.getString(PrefsKeys.devBrevoApiKeyOverride) ?? '';
    _apiService.configure(
      apiKeyOverride: _devApiKeyOverride,
      modelOverride: _devModelOverride,
      urlOverride: _devApiUrlOverride,
      brevoApiKeyOverride: _devBrevoApiKeyOverride,
    );
    _speechService.configure(
      apiKeyOverride: _devApiKeyOverride,
      sttProvider: _sttProvider,
    );
    _wakeWordService.configure(accessKeyOverride: _devWakeKeyOverride);
    final ttsApiKey = _devTtsApiKeyOverride.trim().isNotEmpty
        ? _devTtsApiKeyOverride.trim()
        : (dotenv.env['API_KEY'] ?? '');
    _ttsService.configure(
      apiKeyOverride: ttsApiKey.isNotEmpty ? ttsApiKey : null,
      modelOverride: _devTtsModelOverride,
      voiceOverride: _devTtsVoiceOverride,
    );
    if (mounted) {
      _checkApiKey();
    }
  }

  Future<void> _loadAssistantMode() async {
    final prefs = PrefsCache.instance;
    // Default to true for immersive experience
    final enabled = prefs.getBool(PrefsKeys.assistantModeEnabled) ?? true;
    final proactive = prefs.getBool(PrefsKeys.proactiveEnabled) ?? true;
    final proactiveRandom =
        prefs.getBool(PrefsKeys.proactiveRandomEnabled) ?? true;

    if (enabled) {
      final apiKey = _devApiKeyOverride.trim().isNotEmpty
          ? _devApiKeyOverride.trim()
          : (dotenv.env['API_KEY'] ?? '');
      final apiUrl = _devApiUrlOverride.trim().isNotEmpty
          ? _devApiUrlOverride.trim()
          : _defaultApiUrl;
      final model = _devModelOverride.trim().isNotEmpty
          ? _devModelOverride.trim()
          : _defaultModel;

      AppLogger.info('AssistantMode', 'Starting (enabled=true)');
      await _assistantModeService.start(
        apiKey: apiKey,
        apiUrl: apiUrl,
        model: model,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: _effectiveTtsModel,
        ttsVoice: _effectiveTtsVoice,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveInterval.inMilliseconds,
        proactiveRandomEnabled: proactiveRandom,
        requireMicrophone: (Platform.isAndroid || Platform.isLinux) && _wakeWordEnabledByUser,
      );
      // App is in foreground during load: proactive OFF
      await _assistantModeService.setProactiveMode(false);
      await _assistantModeService.setWakeMode(false);
    } else {
      AppLogger.info('AssistantMode', 'Stopping (enabled=false)');
      await _assistantModeService.stop();
    }

    if (mounted) {
      setState(() {
        _assistantModeEnabled = enabled;
        _proactiveEnabled = proactive;
        _proactiveRandomEnabled = proactiveRandom;
      });
    } else {
      _assistantModeEnabled = enabled;
      _proactiveEnabled = proactive;
      _proactiveRandomEnabled = proactiveRandom;
    }
    _startProactiveTimer();

    if (enabled) {
      await _initWakeWord();
      await _ensureWakeWordActive();
    }
    await _setBackgroundIdleNotification();
  }

  Future<void> _clearMemory() async {
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        title: Text('Delete All Chat?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: const Text(
            'This will permanently delete all chat messages. This cannot be undone.',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true) return;
    await FirestoreService().clearChatHistory(personaId: _selectedPersona);
    _userMessageCount = 0;
    _idleConsumedAtUserMessageCount = 0;
    _idleBlockedUntilUserMessage = false;

    // Animate removal for smooth UI
    final len = _messages.length;
    for (int i = len - 1; i >= 0; i--) {
      _listKey.currentState?.removeItem(
        i,
        (context, animation) => const SizedBox.shrink(),
        duration: const Duration(milliseconds: 300),
      );
    }

    if (!mounted) return;
    setState(() => _messages.clear());
    await _ttsService.stop();
  }

  void _handleSpeechResult(String text, bool isFinal) {
    if (!mounted) return;
    _resetIdleTimer();
    unawaited(_showBackgroundListeningNotification(
      status: isFinal ? 'Processing...' : 'Listening...',
      transcript: text,
    ));

    // Clear text controller so it doesn't pile up
    if (_isManualMicSession && isFinal) {
      _textController.clear();
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (!_isAutoListening) {
        unawaited(_ensureWakeWordActive());
      }
    }

    setState(() {
      if (!isFinal) {
        _currentVoiceText = text;
      } else {
        _currentVoiceText = '';
      }
    });

    if (!isFinal) {
      _scrollToBottom();
      return;
    }

    if (text.isNotEmpty) {
      _lastWakeResultHadCommand = true;
      _consecutiveWakeMisses = 0;
      _idleBlockedUntilUserMessage = false;
      _resetIdleTimer();
      _suspendWakeWord = true;

      // ── Voice Fast-Path: detect intent client-side (zero LLM cost) ──────────
      final syntheticAction = VoiceCommandNormalizer.normalize(text);
      if (syntheticAction != null) {
        AppLogger.info('VoiceNorm', 'Fast-path detected: $syntheticAction');
        _appendMessage(ChatMessage(role: 'user', content: text));
        unawaited(_setBackgroundIdleNotification());
        // Execute the action directly and speak the response
        unawaited(_handleVoiceFastPath(syntheticAction, readOut: true));
      } else {
        // Normal LLM path
        _appendMessage(ChatMessage(role: 'user', content: text));
        unawaited(_setBackgroundIdleNotification());
        unawaited(_sendToApiAndReply(readOutReply: true));
      }
    } else {
      _consecutiveWakeMisses++;
      _suspendWakeWord = false;
      unawaited(_setBackgroundIdleNotification());
      final backoffDelay = (_consecutiveWakeMisses > 3)
          ? const Duration(seconds: 30)
          : (_consecutiveWakeMisses > 1)
              ? const Duration(seconds: 15)
              : const Duration(seconds: 5);
      if (_consecutiveWakeMisses > 3) {
        Future.delayed(backoffDelay, () {
          _consecutiveWakeMisses = 0;
          _ensureWakeWordActive();
        });
      } else {
        Future.delayed(backoffDelay, _ensureWakeWordActive);
      }
    }

    _scrollToBottom();
  }

  // ── Voice Fast-Path Executor ────────────────────────────────────────────────
  /// Executes a synthetic action block detected by VoiceCommandNormalizer.
  /// Covers all OpenAppService handlers — no LLM call needed.
  Future<void> _handleVoiceFastPath(String syntheticAction,
      {bool readOut = false}) async {
    if (_isBusy) return;
    if (!mounted) return;
    setState(() => _isBusy = true);
    Timer? fastPathSafetyTimer;
    fastPathSafetyTimer = Timer(const Duration(seconds: 30), () {
      if (_isBusy) {
        if (kDebugMode) AppLogger.debug('VoiceFastPath', 'Safety timer fired — resetting _isBusy');
        if (mounted) setState(() => _isBusy = false); else _isBusy = false;
      }
    });
    try {
      OpenAppActionResult? result;

      const _fastPathActionTimeout = Duration(seconds: 8);
      // Try all action handlers in priority order
      result ??= await OpenAppService.handleMusicAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleAssistantReply(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleCallAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWebSearchAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleYoutubeAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleMapsAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSetAlarmAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSetTimerAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWeatherAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleBatteryAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleFlashlightAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleVolumeAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWhatsAppAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleNewsAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleReminderAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleOpenCalendarAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??=
          await OpenAppService.handleCalendarEventAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWifiCheckAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleDndAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleShareAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleMorningRoutine(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleNightRoutine(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleTranslateAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??=
          await OpenAppService.handleSummarizeChatAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleDailySummaryAction(syntheticAction).timeout(_fastPathActionTimeout, onTimeout: () => null);

      // Handle SUMMARIZE_CHAT sentinel — inline because we need access to _messages
      if (result?.assistantMessage == '__SUMMARIZE_CHAT__') {
        final userMsgs = _messages.reversed
            .where((m) => m.role == 'user')
            .take(6)
            .map((m) => m.content)
            .toList()
            .reversed
            .join('\n• ');
        result = OpenAppActionResult(
          launched: true,
          assistantMessage: userMsgs.isEmpty
              ? "We haven't chatted much yet, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)} 💕. Start talking!"
              : "Here's a recap of what we talked about:\n\n• $userMsgs",
        );
      }

      final responseText = result?.assistantMessage ??
          "I couldn't do that right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🥺";

      _appendMessage(ChatMessage(role: 'assistant', content: responseText));

      if (readOut && mounted) {
        unawaited(_ttsService.speak(responseText));
      }

      _scrollToBottom();

      // Proactive: resume listening after action
      await Future.delayed(const Duration(milliseconds: 600));
    } catch (e) {
      if (kDebugMode) AppLogger.debug('VoiceFastPath', 'Error: $e');
    } finally {
      fastPathSafetyTimer.cancel();
      _pendingReplyDispatch = false;
      _pendingReplyNeedsVoice = false;
      if (mounted) {
        setState(() => _isBusy = false);
        _suspendWakeWord = false;
        unawaited(_ensureWakeWordActive());
      } else {
        _isBusy = false;
      }
    }
  }

  String _buildFastGreetingReply(String text) {
    final normalized = text.trim().toLowerCase();
    if (normalized.isEmpty) return 'Hey ${WaifuProfiles.currentPetName}~ I’m here 💕';

    final base = normalized.replaceAll(RegExp(r'[^a-z0-9\s]'), '').trim();
    if (base.startsWith('hi') ||
        base.startsWith('hello') ||
        base.startsWith('hey') ||
        base.startsWith('hii') ||
        base.startsWith('yo')) {
      return 'Hey ${WaifuProfiles.currentPetName}~ I’m here and ready to chat 💕';
    }

    return 'Hey ${WaifuProfiles.currentPetName}~ I’m here 💕';
  }

  void _resetInputLock() {
    _isSubmittingText = false;
    _suspendWakeWord = false;
    if (mounted) {
      setState(() => _isBusy = false);
    } else {
      _isBusy = false;
    }
  }

  Future<void> _handleTextInput() async {
    if (_isSubmittingText || _isBusy) {
      if (_isBusy && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Still processing the previous message…'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    var text = _textController.text.trim();
    final image = _selectedImage;
    if ((text.isEmpty && image == null)) return;

    if (text.length > 5000) {
      text = text.substring(0, 5000);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Input truncated to 5000 characters.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }

    try {
      _isSubmittingText = true;
      if (mounted) {
        setState(() {
          _isBusy = true;
        });
      } else {
        _isBusy = true;
      }

      _idleBlockedUntilUserMessage = false;
      _resetIdleTimer();
      _suspendWakeWord = true;

      if (_speechService.listening) {
        await _speechService.cancel();
      }
      await _ttsService.stop();

      _textController.clear();
      _currentVoiceText = '';
      if (mounted) setState(() => _selectedImage = null);

      _appendMessage(ChatMessage(
        role: 'user',
        content: text,
        imagePath: image?.path,
      ));

      // Record chat time for proactive idle detection
      unawaited(ProactiveEngineService.instance.recordUserChat());

      _scrollToBottom();

      // Logic delegated to LLM via system prompt "Action: SELFIE" rule.

      // ── Typed Command Fast-Path (same coverage as voice) ─────────────────
      // Only apply for text-only messages (no image), since image needs LLM multi-modal
      if (image == null) {
        final syntheticAction = VoiceCommandNormalizer.normalize(text);
        if (syntheticAction != null) {
          if (kDebugMode)
            AppLogger.debug('TypedNorm', 'Fast-path: $syntheticAction');
          // Temporarily clear _isBusy so _handleVoiceFastPath can proceed
          // (it checks _isBusy at entry and returns immediately if true)
          _isBusy = false;
          await _handleVoiceFastPath(syntheticAction, readOut: false);
          _resetInputLock();
          return;
        }
      }

      // ── Phase 3: Slash command intercepts ────────────────────────────────────
      // Users can type commands directly in chat: /forget, /remember, /mode, /mood
      if (text.startsWith('/')) {
        final handled = await _handlePhase3SlashCommand(text.trim());
        if (handled) {
          _resetInputLock();
          return;
        }
      }

      // ── Keyword shortcut handlers (no API call needed) ──────────────────────
      final lowerText = text.toLowerCase();

      // Mini-Games: Rock Paper Scissors
      if (lowerText.contains('rock') ||
          lowerText.contains('paper') ||
          lowerText.contains('scissors')) {
        if (lowerText.contains('play') ||
            lowerText.startsWith('rock') ||
            lowerText.startsWith('paper') ||
            lowerText.startsWith('scissors') ||
            lowerText.contains('rps')) {
          final result = await MiniGameService.playRPS(text);
          _appendMessage(ChatMessage(role: 'assistant', content: result));
          _isSubmittingText = false;
          if (mounted) setState(() => _isBusy = false);
          return;
        }
      }

      // Mini-Games: Trivia
      if (lowerText.contains('trivia') ||
          lowerText.contains('quiz') ||
          lowerText.contains('anime question')) {
        final q = MiniGameService.getNextTrivia();
        _appendMessage(ChatMessage(role: 'assistant', content: q));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Mini-Games: Answer trivia if one is pending
      if (MiniGameService.hasPendingTrivia()) {
        final ans = MiniGameService.checkTriviaAnswer(text);
        _appendMessage(ChatMessage(role: 'assistant', content: ans));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Contacts Lookup: "Who is X" or "find X in contacts"
      if (lowerText.contains('who is') ||
          lowerText.contains('find contact') ||
          lowerText.contains('lookup contact') ||
          lowerText.contains('look up contact') ||
          (lowerText.contains('number') && lowerText.contains('contact'))) {
        final nameMatch = RegExp(r'who is ([a-zA-Z ]+)').firstMatch(lowerText);
        final rawQuery = nameMatch?.group(1) ??
            text
                .replaceAll(
                    RegExp(r'(who is|find|look up|lookup|contact|number)',
                        caseSensitive: false),
                    '')
                .trim();
        final contact = await ContactsLookupService.findContact(rawQuery);
        _appendMessage(ChatMessage(role: 'assistant', content: contact));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      if (ChatInputControls.shouldUseLightweightResponse(text)) {
        final reply = _buildFastGreetingReply(text);
        _appendMessage(ChatMessage(role: 'assistant', content: reply));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // AI Image Generation: "draw me X" or "generate image of X"
      if (lowerText.contains('draw me') ||
          lowerText.contains('draw a') ||
          lowerText.contains('draw an') ||
          lowerText.contains('generate image') ||
          lowerText.contains('create image') ||
          lowerText.contains('make a picture') ||
          lowerText.contains('generate picture')) {
        _appendMessage(ChatMessage(
            role: 'assistant',
            content: '🎨 Generating image, please wait ${WaifuProfiles.currentPetName}...'));
        if (mounted) setState(() {});
        final cleaned = lowerText
            .replaceAll(
                RegExp(
                    r'draw me|draw a|draw an|generate image of|create image of|make a picture of|generate picture of',
                    caseSensitive: false),
                '')
            .trim();
        final imgResult = await ImageGenService.generateImage(
            cleaned.isEmpty ? text : cleaned);
        if (imgResult != null) {
          // Replace the placeholder bubble with the real image message
          final lastIndex = _messages.length - 1;
          final updated = ChatMessage(
            role: 'assistant',
            content: '🖼️ Here you go, ${WaifuProfiles.currentPetName}!',
            imageUrl: imgResult.url,
          );
          if (mounted) {
            setState(() => _messages[lastIndex] = updated);
          }
        } else {
          // Replace placeholder with error message
          final lastIndex = _messages.length - 1;
          if (mounted) {
            setState(() => _messages[lastIndex] = ChatMessage(
                role: 'assistant',
                content:
                    'I wasn\'t able to create that image right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}. Want to try something else?'));
          }
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }
      // Mini-Games: Tic-Tac-Toe start
      if (lowerText.contains('tic tac toe') ||
          lowerText.contains('tic-tac-toe') ||
          lowerText.contains('tictactoe')) {
        final result = MiniGameService.startTicTacToe();
        _appendMessage(ChatMessage(role: 'assistant', content: result));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Mini-Games: Tic-Tac-Toe move (if game is active)
      if (MiniGameService.hasPendingTTT()) {
        final result = MiniGameService.playTTT(text);
        _appendMessage(ChatMessage(role: 'assistant', content: result));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Music: "play music" / "play X" — use in-app local music player
      if ((lowerText.startsWith('play ') &&
              !lowerText.contains('game') &&
              !lowerText.contains('tic')) ||
          lowerText == 'play music' ||
          lowerText.contains('play my') ||
          lowerText.contains('start music') ||
          lowerText.contains('play local') ||
          lowerText.contains('play songs') ||
          lowerText.contains('open spotify') ||
          lowerText.contains('open music')) {
        final musicSvc = MusicPlayerService.instance;
        await musicSvc.init();

        final isFolderQuery =
            lowerText.contains('folder') || lowerText.contains('album');
        final query = text
            .replaceAll(
                RegExp(
                    r'(play|open|start|local|music|my|playlist|songs|folder|album)',
                    caseSensitive: false),
                '')
            .trim();

        if (musicSvc.songList.value.isEmpty) {
          // No local music — fall back to Spotify
          final r = await MusicService.playMusic(
              query.isEmpty ? 'my playlist' : query);
          _appendMessage(ChatMessage(role: 'assistant', content: r));
        } else {
          if (isFolderQuery && query.isNotEmpty) {
            await musicSvc.playFolder(query);
          } else {
            await musicSvc.playSongByName(query);
          }

          final song = musicSvc.currentSong.value;
          final songName = song?.title ?? 'your music';
          _appendMessage(ChatMessage(
              role: 'assistant',
              content:
                  '🎵 Playing **$songName**! Enjoy the music, ${WaifuProfiles.currentPetName}~ 🎶'));
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Music: "stop music", "pause music", "next song", etc.
      if (lowerText == 'stop music' ||
          lowerText == 'pause music' ||
          lowerText == 'next song' ||
          lowerText == 'previous song' ||
          lowerText == 'skip song') {
        final musicSvc = MusicPlayerService.instance;
        if (lowerText == 'stop music') {
          await musicSvc.stop();
          _appendMessage(ChatMessage(
              role: 'assistant', content: '🛑 Music stopped, ${WaifuProfiles.currentPetName}.'));
        } else if (lowerText == 'pause music') {
          await musicSvc.playPause();
          _appendMessage(ChatMessage(
              role: 'assistant', content: '⏸️ Music paused, ${WaifuProfiles.currentPetName}.'));
        } else if (lowerText == 'next song' || lowerText == 'skip song') {
          await musicSvc.skipNext();
          _appendMessage(ChatMessage(
              role: 'assistant', content: '⏭️ Playing the next one!'));
        } else if (lowerText == 'previous song') {
          await musicSvc.skipPrevious();
          _appendMessage(ChatMessage(
              role: 'assistant',
              content: '⏮️ Going back to the previous one.'));
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Waifu Alarm: "wake me up at 7 AM" / "set alarm for 8:30"
      if (lowerText.contains('wake me up') ||
          lowerText.contains('set alarm') ||
          lowerText.contains('alarm at') ||
          lowerText.contains('alarm for')) {
        final time = WaifuAlarmService.parseTime(text);
        if (time != null) {
          final result = await WaifuAlarmService.setAlarm(time, WaifuProfiles.current.name);
          _appendMessage(ChatMessage(role: 'assistant', content: result));
        } else {
          _appendMessage(ChatMessage(
              role: 'assistant',
              content: '⏰ Tell me the time! E.g. "Wake me up at 7 AM"'));
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // ── End keyword shortcuts ───────────────────────────────────────────────

      // _sendToApiAndReply checks _isBusy at entry and bails if true.
      // _handleTextInput sets _isBusy=true at the top (to block mic during
      // keyword shortcuts), but _sendToApiAndReply manages _isBusy itself.
      // Clear it here so the API call can proceed.
      if (mounted) {
        setState(() => _isBusy = false);
      } else {
        _isBusy = false;
      }
      await _sendToApiAndReply(readOutReply: false);
    } finally {
      _resetInputLock();
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
          source: ImageSource.gallery, imageQuality: 75);
      if (picked != null) {
        if (mounted) setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'Image pick error: $e');
    }
  }

  void _removeSelectedImage() {
    if (mounted) setState(() => _selectedImage = null);
  }

  Future<void> _sendToApiAndReply({required bool readOutReply}) async {
    if (_isDisposed) return;
    if (_messages.isEmpty) {
      if (kDebugMode)
        AppLogger.debug('API', '_sendToApiAndReply called with empty messages');
      return;
    }
    if (_isBusy) {
      _pendingReplyDispatch = true;
      _pendingReplyNeedsVoice = _pendingReplyNeedsVoice || readOutReply;
      return;
    }

    var schedulePendingDispatch = false;
    var pendingDispatchReadOut = false;
    var shouldEnsureWakeAfter = false;

    setState(() => _isBusy = true);
    _busyTimer?.cancel();
    _busyTimer = Timer(const Duration(seconds: 90), () {
      if (_isBusy) {
        if (kDebugMode)
          AppLogger.debug('API', 'Busy watchdog fired — resetting _isBusy and cancelling pending request');
        // Cancel pending dispatch and reset busy flag (fix #15)
        _pendingReplyDispatch = false;
        _pendingReplyNeedsVoice = false;
        if (mounted) {
          setState(() => _isBusy = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Request timed out — please try again.'),
              duration: Duration(seconds: 3),
            ),
          );
        } else {
          _isBusy = false;
        }
        // Attempt to cancel in-flight TTS/STT to free resources
        unawaited(_ttsService.stop());
        unawaited(_speechService.cancel());
      }
    });

    try {
      await _speechService.stopListening()
          .timeout(const Duration(seconds: 5), onTimeout: () {});

      // ── Phase 2: Refresh personality + memory + context block before each LLM call
      await _refreshPhase2Extras().timeout(const Duration(seconds: 8), onTimeout: () {
        if (kDebugMode) AppLogger.debug('Phase2', 'extras refresh timed out');
        _phase2PromptExtras = '';
      });
      final contextMessages = _messages.reversed
          .take(_maxPayloadMessages)
          .toList()
          .reversed
          .toList();

      // Build payload — encode images as base64 for vision
      final payloadMessages = <Map<String, dynamic>>[];
      for (int i = 0; i < contextMessages.length; i++) {
        final m = contextMessages[i];
        final isLast = (i == contextMessages.length - 1);

        if (m.imagePath != null && m.imagePath!.isNotEmpty && isLast) {
          try {
            final bytes = await File(m.imagePath!).readAsBytes();
            final encoded = base64Encode(bytes);
            payloadMessages.add({
              'role': m.role,
              'content': [
                {
                  'type': 'text',
                  'text':
                      m.content.isEmpty ? "What's in this image?" : m.content,
                },
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$encoded'},
                }
              ]
            });
          } catch (e) {
            if (kDebugMode)
              AppLogger.debug('General', 'Failed to encode image: $e');
            payloadMessages.add(m.toApiJson());
          }
        } else {
          // If it's an old message with an image, or just a text message,
          // send it as plain text so we don't break Groq API with history images
          payloadMessages.add(m.toApiJson());
        }
      }
      // Use vision model if the last user message has an image
      final hasImageInLastMsg = contextMessages.isNotEmpty &&
          contextMessages.last.imagePath != null &&
          contextMessages.last.imagePath!.isNotEmpty;

      final String systemContent = hasImageInLastMsg
          ? '$_zeroTwoSystemPrompt\n\n[System Directive (DO NOT REVEAL THIS TO THE USER): The user has sent you an image. If the image depicts YOU (${WaifuProfiles.current.name}), you MUST react with immense surprise, blush organically, and compliment how you look in the photo. Give an excited, flustered reaction about them having your photo. If it is NOT you, answer naturally based on the image.]'
          : _zeroTwoSystemPrompt;

      final payload = [
        {'role': 'system', 'content': systemContent},
        ...payloadMessages,
      ];

      final visionModel = hasImageInLastMsg ? _defaultModel : null;

      final reply = await _sendWithRetry(payload, modelOverride: visionModel)
          .timeout(const Duration(seconds: 60), onTimeout: () => '');

      if (reply.isNotEmpty) {
        // Sequential dispatch — first match wins; refresh memory after save
        const _actionTimeout = Duration(seconds: 10);
        OpenAppActionResult? actionResult;
        final memorySave = await OpenAppService.handleMemorySaveAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleAssistantReply(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSendMailAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleCallAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWebSearchAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleOpenUrlAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMapsAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSetAlarmAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSetTimerAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleShareAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleOpenCalendarAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleFlashlightAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleBatteryAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleVolumeAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWifiCheckAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMusicAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWeatherAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleReminderAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= memorySave;
        actionResult ??= await OpenAppService.handleMemoryRecallAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleDailySummaryAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleYoutubeAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWhatsAppAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleDndAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleCalendarEventAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleNewsAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleTranslateAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handlePomodoroAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMoodAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleQuoteAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleClipboardAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSummarizeChatAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleExportChatAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??=
            await OpenAppService.handleReadNotificationsAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleReadSmsAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleContactLookupAction(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMorningRoutine(reply).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleNightRoutine(reply).timeout(_actionTimeout, onTimeout: () => null);
        // Refresh memory cache so next prompt includes newly saved fact
        if (memorySave != null && memorySave.launched) {
          unawaited(_refreshMemoryCache());
        }

        // ── Handle special triggers that need access to _messages ────────────
        String assistantText = actionResult?.assistantMessage ?? reply;

        if (assistantText == '__EXPORT_CHAT__') {
          assistantText = await _exportChatToFile();
        } else if (assistantText == '__SUMMARIZE_CHAT__') {
          assistantText = await _summarizeConversation();
        }

        // ── Intercept [SELFIE] action from AI response ───────────────
        if (reply.contains('Action: SELFIE') ||
            reply.contains('SELFIE') ||
            assistantText.contains('Action: SELFIE') ||
            assistantText.contains('SELFIE')) {
          try {
            final randomPage = DateTime.now().millisecondsSinceEpoch % 50;
            final safebooruTag = WaifuProfiles.current.safebooruTag;
            final selfieResp = await http
                .get(Uri.parse(
                    'https://safebooru.org/index.php?page=dapi&s=post&q=index'
                    '&tags=$safebooruTag'
                    '&json=1&limit=20&pid=$randomPage'))
                .timeout(const Duration(seconds: 10));
            if (selfieResp.statusCode == 200) {
              final List<dynamic> posts =
                  (jsonDecode(selfieResp.body) as List<dynamic>).cast();
              if (posts.isNotEmpty) {
                final randomPost = posts[DateTime.now().second % posts.length];
                final selfieUrl = randomPost['file_url'] as String? ?? '';
                if (selfieUrl.isNotEmpty) {
                  // Generate dynamic flirty message using AI
                  final flirtyPrompt =
                      'Generate a short, flirty 5-10 word message as ${WaifuProfiles.current.name} sending a selfie to her ${WaifuProfiles.currentPetName}. Be playful and use 1-2 emojis.';
                  try {
                    assistantText = await _apiService.sendConversation(
                      [
                        {
                          'role': 'system',
                          'content':
                              'You are ${WaifuProfiles.current.name}. Respond with ONLY the flirty message, nothing else.'
                        },
                        {'role': 'user', 'content': flirtyPrompt},
                      ],
                    );
                  } catch (e) {
                    // Fallback if AI fails
                    assistantText = 'Here you go, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 💕';
                  }
                  _appendMessage(ChatMessage(
                    role: 'assistant',
                    content: assistantText,
                    imageUrl: selfieUrl,
                  ));
                  _scrollToBottom();
                  if (mounted) setState(() => _isBusy = false);
                  return;
                }
              }
            }
          } catch (e) {
            if (kDebugMode) AppLogger.debug('AISelfie', 'intercept error: $e');
          }
          // If Safebooru fails, show text-only response
          assistantText =
              'Ahh, my camera is acting up right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 📸💔 Try again!';
        }

        _appendMessage(ChatMessage(role: 'assistant', content: assistantText));
        _setQuickReplies(assistantText); // 🧠 Update quick reply chips

        // ── Relationship System: every successful AI reply earns affection ──
        unawaited(AffectionService.instance.recordInteraction());
        unawaited(AffectionService.instance.addPoints(2));

        // ── Phase 2: Auto-save emotional memory + record personality interaction ──
        unawaited(_phase2AfterReply(assistantText));

        // Sync affection widget after chat
        unawaited(HomeWidgetService.updateAffectionWidget());

        final shouldSpeak = readOutReply;
        if (!_isInForeground) {
          await _showBackgroundListeningNotification(
            status: '${WaifuProfiles.current.name} replied',
            transcript: assistantText,
            pulse: true,
          ).timeout(const Duration(seconds: 5), onTimeout: () {});
        }
        if (shouldSpeak) {
          await _speakAssistantText(assistantText)
              .timeout(const Duration(seconds: 15), onTimeout: () {});
        }
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('API', 'Error: $e');
      final raw = e.toString().toLowerCase();
      final errorMsg = raw.contains('401')
          ? '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, I\'m unable to authenticate right now. Could you check the API key in settings?'
          : raw.contains('429')
              ? 'I\'m a bit overwhelmed with requests right now. Can we try again in a moment?'
              : raw.contains('timeout')
                  ? 'I\'m having trouble connecting... The response is taking too long. Mind checking your internet?'
                  : "I'm unable to process this right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}. There seems to be a connection issue. Could you try again?";
      _appendMessage(ChatMessage(role: 'assistant', content: errorMsg));
    } finally {
      _busyTimer?.cancel();
      if (mounted) {
        setState(() => _isBusy = false);
      } else {
        _isBusy = false;
      }
      _suspendWakeWord = false;
      _scrollToBottom();
      _startIdleTimer(); // Restart idle timer after AI replies

      final shouldDispatchPending = _pendingReplyDispatch;
      final pendingReadOut = _pendingReplyNeedsVoice;
      _pendingReplyDispatch = false;
      _pendingReplyNeedsVoice = false;

      schedulePendingDispatch = shouldDispatchPending && !_isDisposed;
      pendingDispatchReadOut = pendingReadOut;
      shouldEnsureWakeAfter =
          !schedulePendingDispatch && (!readOutReply || !_isSpeaking);
    }

    if (schedulePendingDispatch) {
      unawaited(_sendToApiAndReply(readOutReply: pendingDispatchReadOut));
      return;
    }

    if (shouldEnsureWakeAfter) {
      unawaited(_ensureWakeWordActive());
    }
  }

  Future<void> _startContinuousListening() async {
    if (_speechService.listening) return;
    final hasMic = await _ensureMicPermission(requestIfNeeded: true);
    if (!hasMic || !mounted || _isDisposed) return;
    try {
      _isManualMicSession = false;
      _suspendWakeWord = true;
      await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
      if (!mounted || _isDisposed) return;
      final started = await _speechService.startListening();
      if (!started) {
        _suspendWakeWord = false;
        await _ensureWakeWordActive();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'start listening error: $e');
      _suspendWakeWord = false;
      if (mounted) await _ensureWakeWordActive();
    }
  }

  Future<void> _stopContinuousListening() async {
    await _speechService.stopListening().timeout(const Duration(seconds: 5), onTimeout: () {});
    _suspendWakeWord = false;
    await _ensureWakeWordActive();
  }

  Future<void> _toggleAutoListen() async {
    if (!mounted) return;
    setState(() => _isAutoListening = !_isAutoListening);
    if (_isAutoListening) {
      await _startContinuousListening();
    } else {
      await _stopContinuousListening();
    }
    if (mounted) unawaited(_ensureWakeWordActive());
  }

  Future<void> _setSttProvider(String provider) async {
    await _sp.setSttProvider(provider);
    _speechService.configure(sttProvider: provider);
    if (mounted) setState(() {});
  }

  Future<void> _speakAssistantText(String text) async {
    if (_ttsSpeaking) {
      if (kDebugMode) AppLogger.debug('TTS', 'Already speaking — skipping re-entrant call');
      return;
    }
    _ttsSpeaking = true;
    try {
    // Configure voice regardless of dual voice mode
    final voiceOverride = _devTtsVoiceOverride.trim().isNotEmpty
        ? _devTtsVoiceOverride.trim()
        : _voiceModel;

    // Always pass the API key - use dev override if set, otherwise use .env key
    final apiKeyToUse = _devTtsApiKeyOverride.trim().isNotEmpty
        ? _devTtsApiKeyOverride.trim()
        : (dotenv.env['API_KEY'] ?? '');

    final modelToUse = _devTtsModelOverride.trim().isNotEmpty
        ? _devTtsModelOverride.trim()
        : null;

    _ttsService.configure(
      apiKeyOverride: apiKeyToUse.isNotEmpty ? apiKeyToUse : null,
      modelOverride: modelToUse,
      voiceOverride: voiceOverride,
    );

    if (_dualVoiceEnabled) {
      final secondaryVoice = _dualVoiceSecondary.trim().isNotEmpty
          ? _dualVoiceSecondary.trim()
          : 'autumn';
      final selectedVoice =
          (_dualVoiceTurn % 2 == 0) ? voiceOverride : secondaryVoice;
      _sp.dualVoiceTurn++;
      // Auto-switch model to match the selected voice language
      const arabicSet = {
        'aisha',
        'lulwa',
        'noura',
        'abdullah',
        'fahad',
        'sultan',
        'arabic'
      };
      final selectedModel = arabicSet.contains(selectedVoice)
          ? 'canopylabs/orpheus-arabic-saudi'
          : 'canopylabs/orpheus-v1-english';
      final resolvedVoice = selectedVoice == 'arabic'
          ? 'aisha'
          : selectedVoice == 'english'
              ? 'autumn'
              : selectedVoice;
      _ttsService.configure(
          apiKeyOverride: apiKeyToUse.isNotEmpty ? apiKeyToUse : null,
          modelOverride: selectedModel,
          voiceOverride: resolvedVoice);
    }

    await _ttsService.speak(text);
    } finally {
      _ttsSpeaking = false;
    }
  }

  Future<void> _toggleIdleTimer() async {
    final next = !_idleTimerEnabled;
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.idleTimerEnabled, next);
    await prefs.setInt(PrefsKeys.idleDurationSeconds, _idleDurationSeconds);
    if (!mounted) return;
    setState(() => _idleTimerEnabled = next);

    if (next) {
      // Explicitly re-arm idle flow when user turns timer back on.
      _idleBlockedUntilUserMessage = false;
      _idleConsumedAtUserMessageCount = -1;
      _startIdleTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Idle Timer: Enabled'),
              duration: Duration(seconds: 1)),
        );
      }
    } else {
      _idleTimer?.cancel();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Idle Timer: Disabled'),
              duration: Duration(seconds: 1)),
        );
      }
    }
  }

  Future<void> _updateIdleDuration(int seconds) async {
    if (mounted) {
      setState(() => _idleDurationSeconds = seconds);
    } else {
      _idleDurationSeconds = seconds;
    }
    // Changing interval should restart idle flow from now.
    _idleBlockedUntilUserMessage = false;
    _idleConsumedAtUserMessageCount = -1;
    _resetIdleTimer();
    final prefs = PrefsCache.instance;
    await prefs.setInt(PrefsKeys.idleDurationSeconds, seconds);
  }

  Future<void> _updateProactiveInterval(int seconds) async {
    if (mounted) {
      setState(() => _proactiveIntervalSeconds = seconds);
    } else {
      _proactiveIntervalSeconds = seconds;
    }
    final prefs = PrefsCache.instance;
    await prefs.setInt(PrefsKeys.proactiveIntervalSeconds, seconds);
    _startProactiveTimer();

    // Update native service if running
    if (_assistantModeEnabled) {
      final apiKey = _devApiKeyOverride.trim().isNotEmpty
          ? _devApiKeyOverride.trim()
          : (dotenv.env['API_KEY'] ?? '');
      final apiUrl = _devApiUrlOverride.trim().isNotEmpty
          ? _devApiUrlOverride.trim()
          : _defaultApiUrl;
      final model = _devModelOverride.trim().isNotEmpty
          ? _devModelOverride.trim()
          : _defaultModel;

      await _assistantModeService.start(
        apiKey: apiKey,
        apiUrl: apiUrl,
        model: model,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: _effectiveTtsModel,
        ttsVoice: _effectiveTtsVoice,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveIntervalSeconds * 1000,
        proactiveRandomEnabled: _proactiveRandomEnabled,
        requireMicrophone: (Platform.isAndroid || Platform.isLinux) && _wakeWordEnabledByUser,
      );
      await _assistantModeService
          .setProactiveMode(_proactiveEnabled && !_isInForeground);
    }
  }

  String _formatCheckInDuration(int seconds) {
    if (seconds % 3600 == 0) {
      final hours = seconds ~/ 3600;
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    if (seconds % 60 == 0) {
      final minutes = seconds ~/ 60;
      return minutes == 1 ? '1 min' : '$minutes mins';
    }
    return '$seconds sec';
  }

  Future<bool> _ensureBackgroundWakeAccess({
    required bool requireOverlayForPopup,
    required bool requestIfNeeded,
  }) async {
    final hasMic = await _ensureMicPermission(requestIfNeeded: requestIfNeeded);
    if (!hasMic) return false;

    var canNotifications = await _assistantModeService.canPostNotifications();
    if (!canNotifications && requestIfNeeded) {
      await _assistantModeService.requestNotificationPermission();
      await Future.delayed(const Duration(milliseconds: 700));
      canNotifications = await _assistantModeService.canPostNotifications();
    }
    if (!canNotifications) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notification permission is required. Opening settings...',
            ),
          ),
        );
      }
      await _assistantModeService.openNotificationSettings();
      return false;
    }

    if ((Platform.isAndroid || Platform.isLinux) && requireOverlayForPopup) {
      var canOverlay = await _assistantModeService.canDrawOverlays();
      if (!canOverlay && requestIfNeeded) {
        await _assistantModeService.requestOverlayPermission();
      }
    }

    final batteryAllowed = await _ensureBatteryOptimizationBypass(
        requestIfNeeded: requestIfNeeded);
    if (!batteryAllowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set Battery to Unrestricted for reliable background wake word.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
      return false;
    }

    return true;
  }

  Future<void> _refreshAssistantModeRuntime({required bool hasMic}) async {
    final apiKey = _devApiKeyOverride.trim().isNotEmpty
        ? _devApiKeyOverride.trim()
        : (dotenv.env['API_KEY'] ?? '');
    final apiUrl = _devApiUrlOverride.trim().isNotEmpty
        ? _devApiUrlOverride.trim()
        : _defaultApiUrl;
    final model = _devModelOverride.trim().isNotEmpty
        ? _devModelOverride.trim()
        : _defaultModel;

    await _assistantModeService.start(
      apiKey: apiKey,
      apiUrl: apiUrl,
      model: model,
      systemPrompt: _zeroTwoSystemPrompt,
      ttsApiKey: _effectiveTtsApiKey,
      ttsModel: _effectiveTtsModel,
      ttsVoice: _effectiveTtsVoice,
      ttsSpeed: _ttsSpeed,
      intervalMs: _proactiveIntervalSeconds * 1000,
      proactiveRandomEnabled: _proactiveRandomEnabled,
      requireMicrophone: (Platform.isAndroid || Platform.isLinux) && hasMic,
    );
    await _assistantModeService
        .setProactiveMode(_proactiveEnabled && !_isInForeground);
    await _assistantModeService.setWakeMode(
      _backgroundWakeEnabled &&
          !_isInForeground &&
          hasMic &&
          _wakeWordEnabledByUser,
    );

    // Always enable WorkManager for background notifications
    if (apiKey.isNotEmpty) {
      try {
        final prefs = PrefsCache.instance;
        await prefs.setBool('true_background_proactive_enabled', true);
        await proactive_worker.configureProactiveBackgroundTask(
          enabled: true,
        );
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('WorkManager', 'auto-enable failed: $e');
      }
    }
  }

  Future<void> _grantFullAccessForBackgroundWake() async {
    final accessOk = await _ensureBackgroundWakeAccess(
      requireOverlayForPopup: (Platform.isAndroid || Platform.isLinux) && _wakePopupEnabled,
      requestIfNeeded: true,
    );
    if (!accessOk) return;

    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (_assistantModeEnabled) {
      await _refreshAssistantModeRuntime(hasMic: hasMic);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Full access ready. Background wake + popup mic active.'),
          ),
        );
      }
      return;
    }
    await _toggleAssistantMode();
  }

  Future<void> _toggleAssistantMode() async {
    final next = !_assistantModeEnabled;

    try {
      if (next) {
        final accessOk = await _ensureBackgroundWakeAccess(
          requireOverlayForPopup: (Platform.isAndroid || Platform.isLinux) && _wakePopupEnabled,
          requestIfNeeded: true,
        );
        if (!accessOk) return;
        final hasMic = await _ensureMicPermission(requestIfNeeded: false);
        final prefs = PrefsCache.instance;
        await prefs.setBool(PrefsKeys.assistantModeEnabled, true);

        // Pass API config to background service for persistence after swipe
        await _refreshAssistantModeRuntime(hasMic: hasMic);
        await _ensureWakeWordActive();
        await _setBackgroundIdleNotification();
        await _showBackgroundListeningNotification(
          status: '002 Mode enabled',
          transcript: (_backgroundWakeEnabled &&
                  !_isInForeground &&
                  hasMic &&
                  _wakeWordEnabledByUser)
              ? 'Background wake active (assistant service)'
              : 'Proactive notifications are active in background',
          pulse: true,
        );
        if (mounted) {
          setState(() => _assistantModeEnabled = true);
        } else {
          _assistantModeEnabled = true;
        }
      } else {
        final prefs = PrefsCache.instance;
        await prefs.setBool(PrefsKeys.assistantModeEnabled, false);
        await _assistantModeService.setWakeMode(false);
        await _assistantModeService.stop();
        if (mounted) {
          setState(() => _assistantModeEnabled = false);
        } else {
          _assistantModeEnabled = false;
        }
        await _ensureWakeWordActive();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', '002 Mode error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('002 Mode failed: $e')),
        );
      }
    }
  }

  Future<void> _toggleProactiveMode() async {
    final next = !_proactiveEnabled;
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.proactiveEnabled, next);

    // If assistant mode is ON, sync to native service
    if (_assistantModeEnabled) {
      await _assistantModeService.setProactiveMode(next && !_isInForeground);
    }

    if (!mounted) return;
    setState(() => _proactiveEnabled = next);
    _startProactiveTimer();
    if (next) {
      ProactiveEngineService.instance.start();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(next ? 'Wife Mode: Enabled' : 'Wife Mode: Disabled'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _triggerRebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _setProactiveTimingMode(bool randomEnabled) async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.proactiveRandomEnabled, randomEnabled);
    if (mounted) {
      setState(() => _proactiveRandomEnabled = randomEnabled);
    } else {
      _proactiveRandomEnabled = randomEnabled;
    }
    _startProactiveTimer();
    if (_assistantModeEnabled) {
      final apiKey = _devApiKeyOverride.trim().isNotEmpty
          ? _devApiKeyOverride.trim()
          : (dotenv.env['API_KEY'] ?? '');
      final apiUrl = _devApiUrlOverride.trim().isNotEmpty
          ? _devApiUrlOverride.trim()
          : _defaultApiUrl;
      final model = _devModelOverride.trim().isNotEmpty
          ? _devModelOverride.trim()
          : _defaultModel;

      await _assistantModeService.start(
        apiKey: apiKey,
        apiUrl: apiUrl,
        model: model,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: _effectiveTtsModel,
        ttsVoice: _effectiveTtsVoice,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveIntervalSeconds * 1000,
        proactiveRandomEnabled: randomEnabled,
        requireMicrophone: (Platform.isAndroid || Platform.isLinux) && _wakeWordEnabledByUser,
      );
    }
  }

  void _applyVoiceModelToTts(String model) {
    final apiKey = _devTtsApiKeyOverride.trim().isNotEmpty
        ? _devTtsApiKeyOverride.trim()
        : (dotenv.env['API_KEY'] ?? '');
    if (model == 'arabic' || model == 'aisha') {
      _ttsService.configure(
          apiKeyOverride: apiKey.isNotEmpty ? apiKey : null,
          modelOverride: 'canopylabs/orpheus-arabic-saudi',
          voiceOverride: 'aisha');
    } else if (model == 'lulwa' ||
        model == 'noura' ||
        model == 'fahad' ||
        model == 'sultan' ||
        model == 'abdullah') {
      _ttsService.configure(
          apiKeyOverride: apiKey.isNotEmpty ? apiKey : null,
          modelOverride: 'canopylabs/orpheus-arabic-saudi',
          voiceOverride: model);
    } else if (model == 'english' ||
        model == 'autumn' ||
        model == 'diana' ||
        model == 'hannah' ||
        model == 'austin' ||
        model == 'daniel' ||
        model == 'troy') {
      _ttsService.configure(
          apiKeyOverride: apiKey.isNotEmpty ? apiKey : null,
          modelOverride: 'canopylabs/orpheus-v1-english',
          voiceOverride: model == 'english' ? 'autumn' : model);
    } else {
      // default: english / autumn
      _ttsService.configure(
          apiKeyOverride: apiKey.isNotEmpty ? apiKey : null,
          modelOverride: 'canopylabs/orpheus-v1-english',
          voiceOverride: 'autumn');
    }
  }

  Future<void> _setVoiceModel(String model) async {
    if (_voiceModel == model) return;
    final prefs = PrefsCache.instance;
    await prefs.setString(PrefsKeys.voiceModel, model);
    if (mounted) {
      setState(() {
        _voiceModel = model;
      });
    } else {
      _voiceModel = model;
    }
    _applyVoiceModelToTts(model);

    // Restart assistant mode to apply new voice in background
    if (_assistantModeEnabled) {
      await _assistantModeService.setProactiveMode(false);
      await _assistantModeService.setWakeMode(false);
      await _enterBackgroundAssistantMode();

      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled &&
            !_isInForeground &&
            hasMic &&
            _wakeWordEnabledByUser,
      );
    }
  }

  Future<void> _openDevConfigSheet() async {
    await openDevConfigSheet(
      context,
      initialApiKey: _devApiKeyOverride,
      initialModel: _devModelOverride,
      initialApiUrl: _devApiUrlOverride,
      initialSystemQuery: _devSystemQuery,
      initialWakeKey: _devWakeKeyOverride,
      initialTtsApiKey: _devTtsApiKeyOverride,
      initialTtsModel: _devTtsModelOverride,
      initialTtsVoice: _devTtsVoiceOverride,
      initialBrevoApiKey: _devBrevoApiKeyOverride,
      onSave: (values) async {
        final prefs = PrefsCache.instance;
        _sp.devApiKeyOverride = values['apiKey']!;
        _sp.devModelOverride = values['model']!;
        _sp.devApiUrlOverride = values['apiUrl']!;
        _sp.devSystemQuery = values['systemQuery']!;
        _sp.devWakeKeyOverride = values['wakeKey']!;
        _sp.devTtsApiKeyOverride = values['ttsApiKey']!;
        _sp.devTtsModelOverride = values['ttsModel']!;
        _sp.devTtsVoiceOverride = values['ttsVoice']!;
        _sp.devBrevoApiKeyOverride = values['brevoApiKey']!;
        await prefs.setString(PrefsKeys.devApiKeyOverride, values['apiKey']!);
        await prefs.setString(PrefsKeys.devModelOverride, values['model']!);
        await prefs.setString(PrefsKeys.devApiUrlOverride, values['apiUrl']!);
        await prefs.setString(PrefsKeys.devSystemQuery, values['systemQuery']!);
        await prefs.setString(PrefsKeys.devWakeKeyOverride, values['wakeKey']!);
        await prefs.setString(
            PrefsKeys.devTtsApiKeyOverride, values['ttsApiKey']!);
        await prefs.setString(
            PrefsKeys.devTtsModelOverride, values['ttsModel']!);
        await prefs.setString(
            PrefsKeys.devTtsVoiceOverride, values['ttsVoice']!);
        await _sp.applyDevConfig(
          brevoApiKey: values['brevoApiKey']!,
        );
        _apiService.configure(
          apiKeyOverride: values['apiKey']!,
          modelOverride: values['model']!,
          urlOverride: values['apiUrl']!,
          brevoApiKeyOverride: values['brevoApiKey']!,
        );
        _speechService.configure(
          apiKeyOverride: values['apiKey']!,
        );
        _wakeWordService.configure(
          accessKeyOverride: values['wakeKey']!,
        );
        final ttsSaveKey = values['ttsApiKey']!.trim().isNotEmpty
            ? values['ttsApiKey']!.trim()
            : (dotenv.env['API_KEY'] ?? '');
        _ttsService.configure(
          apiKeyOverride: ttsSaveKey.isNotEmpty ? ttsSaveKey : null,
          modelOverride: values['ttsModel']!,
          voiceOverride: values['ttsVoice']!,
        );
        await _reloadWakeWordService();
        _checkApiKey();
      },
      onClear: () async {
        final prefs = PrefsCache.instance;
        await prefs.remove(PrefsKeys.devApiKeyOverride);
        await prefs.remove(PrefsKeys.devModelOverride);
        await prefs.remove(PrefsKeys.devApiUrlOverride);
        await prefs.remove(PrefsKeys.devSystemQuery);
        await prefs.remove(PrefsKeys.devWakeKeyOverride);
        await prefs.remove(PrefsKeys.devTtsApiKeyOverride);
        await prefs.remove(PrefsKeys.devTtsModelOverride);
        await prefs.remove(PrefsKeys.devTtsVoiceOverride);
        await _sp.applyDevConfig(
          brevoApiKey: '',
        );
        _sp.devApiKeyOverride = '';
        _sp.devModelOverride = '';
        _sp.devApiUrlOverride = '';
        _sp.devSystemQuery = '';
        _sp.devWakeKeyOverride = '';
        _sp.devTtsApiKeyOverride = '';
        _sp.devTtsModelOverride = '';
        _sp.devTtsVoiceOverride = '';
        _sp.devBrevoApiKeyOverride = '';
        EmailService.instance.resetOverrides();
        _apiService.configure(
          apiKeyOverride: '',
          modelOverride: '',
          urlOverride: '',
          brevoApiKeyOverride: '',
        );
        _speechService.configure(
          apiKeyOverride: '',
        );
        _wakeWordService.configure(accessKeyOverride: '');
        _ttsService.configure(
          apiKeyOverride: '',
          modelOverride: '',
          voiceOverride: '',
        );
        await _reloadWakeWordService();
        _checkApiKey();
      },
    );
  }

  Future<void> _reloadWakeWordService() async {
    try {
      _wakeWordReady = false;
      await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
      if (!_wakeWordEnabledByUser) return;
      if (!mounted || _isDisposed) return;
      await _initWakeWord();
      if (!mounted || _isDisposed) return;
      await _ensureWakeWordActive();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('WakeWord', 'Wake word reload error: $e');
    }
  }

  void _onTitleTap() {
    _titleTapCount += 1;
    _titleTapResetTimer?.cancel();
    _titleTapResetTimer = Timer(const Duration(milliseconds: 1800), () {
      _titleTapCount = 0;
    });

    if (_titleTapCount >= 3) {
      _titleTapCount = 0;
      _titleTapResetTimer?.cancel();
      _openDevConfigSheet();
    }
  }

  void _onLogoTap() {
    _logoTapCount += 1;
    _logoTapResetTimer?.cancel();
    _logoTapResetTimer = Timer(const Duration(milliseconds: 2200), () {
      _logoTapCount = 0;
    });

    if (_logoTapCount == 1) {
      if (mounted) {
        Navigator.of(context).pushNamed('/editable-profile');
      }
    }

    if (_logoTapCount >= 5) {
      _logoTapCount = 0;
      _logoTapResetTimer?.cancel();
      if (mounted) {
        Navigator.of(context).pushNamed(
          '/wake-debug',
          arguments: _wakeWordService,
        );
      }
    }
  }

  void _scrollToBottom() {
    if (_isDisposed || !_autoScrollChat) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && !_isDisposed && _autoScrollChat) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool get _isInForeground => _appLifecycleState == AppLifecycleState.resumed;

  Future<void> _showBackgroundListeningNotification({
    required String status,
    required String transcript,
    bool pulse = false,
  }) async {
    try {
      await _assistantModeService.showListeningNotification(
        status: status,
        transcript: transcript,
        pulse: pulse,
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Notifications', 'Notification update error: $e');
    }
  }

  Future<void> _setBackgroundIdleNotification() async {
    if (_isInForeground) return;
    try {
      await _assistantModeService.setAssistantIdleNotification();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Notifications', 'Idle notification error: $e');
    }
  }

  bool _togglingMic = false;

  Future<void> _toggleManualMic() async {
    if (_togglingMic) return;
    _togglingMic = true;
    // Safety: auto-unlock _togglingMic after 10s so mic isn't permanently blocked
    _togglingMicTimeout?.cancel();
    _togglingMicTimeout = Timer(const Duration(seconds: 10), () {
      if (_togglingMic) {
        if (kDebugMode) AppLogger.debug('Mic', '_togglingMic stuck — force resetting');
        _togglingMic = false;
        _isManualMicSession = false;
        _suspendWakeWord = false;
        if (mounted) setState(() {});
      }
    });
    try {
      await _toggleManualMicInner();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Mic', 'Toggle error: $e');
      // Reset stuck state on any error
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (mounted) setState(() {});
    } finally {
      _togglingMicTimeout?.cancel();
      _togglingMic = false;
    }
  }

  Future<void> _toggleManualMicInner() async {
    if (_isSpeaking) {
      final savedOnComplete = _ttsService.onComplete;
      _ttsService.onComplete = null;
      await _ttsService
          .stop()
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      _ttsService.onComplete = savedOnComplete;
      if (!mounted) return;
      setState(() => _isSpeaking = false);
      _suspendWakeWord = false;
    }

    if (_speechService.listening) {
      await _speechService
          .stopListening()
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (mounted) setState(() {});
      if (!_isAutoListening) {
        await _ensureWakeWordActive();
      }
      return;
    }

    final hasMic = await _ensureMicPermission(requestIfNeeded: true);
    if (!hasMic) return;

    if (_isBusy) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Still processing the previous message…')),
        );
      }
      return;
    }

    _isManualMicSession = true;
    _suspendWakeWord = true;
    if (mounted) {
      setState(() {});
    }
    await _wakeWordService.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
    await _speechService.recover().timeout(const Duration(seconds: 3), onTimeout: () => false);

    if (!_isManualMicSession) return;
    final started = await _speechService.startListening()
        .timeout(const Duration(seconds: 5), onTimeout: () => false);

    if (started) {
      if (mounted) setState(() {});
      return;
    }

    _isManualMicSession = false;
    _suspendWakeWord = false;
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Can't start mic. Try again.")),
      );
    }
    await _ensureWakeWordActive();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        final theme = Theme.of(context);
        final primary = theme.colorScheme.primary;
        final tokens = context.appTokens;
        final colors = theme.colorScheme;
        final wallpaperDimOpacity =
            ((1.0 - _wallpaperBrightness).clamp(0.0, 1.0) * 0.65).toDouble();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, _) {
            if (didPop) return;
            if (_navIndex != 0) {
              if (mounted) {
                setState(() => _navIndex = 0);
              }
            } else if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            extendBody: true,
            extendBodyBehindAppBar: _navIndex == 2 ? false : true,
            drawerEnableOpenDragGesture: true,
            onDrawerChanged: (open) => setState(() => _drawerOpen = open),
            drawer: _buildNavDrawer(themeMode),
            bottomNavigationBar: (_navIndex == 0 || _navIndex > 4)
                ? null
                : MainBottomNav(
                    currentIndex: _navIndex.clamp(0, 4),
                    onTap: (i) => setState(() => _navIndex = i),
                    accentColor: theme.colorScheme.primary,
                  ),
            appBar: _navIndex == 2
                ? null
                : PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    MediaQuery.sizeOf(context).width < 380 ? 12 : 16,
                    6,
                    MediaQuery.sizeOf(context).width < 380 ? 12 : 16,
                    0,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              tokens.panel.withValues(alpha: 0.92),
                              tokens.panelElevated.withValues(alpha: 0.78),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.16),
                            width: 0.9,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(alpha: 0.08),
                              blurRadius: 20,
                              spreadRadius: -8,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 16,
                              spreadRadius: -10,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Menu — frosted 42px
                            Builder(
                              builder: (ctx) => GestureDetector(
                                onTap: () {
                                  if (_hapticFeedbackEnabled) HapticFeedback.selectionClick();
                                  Scaffold.of(ctx).openDrawer();
                                },
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        primary.withValues(alpha: 0.14),
                                        primary.withValues(alpha: 0.06),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: primary.withValues(alpha: 0.18), width: 0.8),
                                  ),
                                  child: Icon(Icons.menu_rounded, color: primary, size: 20),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // ZERO TWO — centered, flexible, never compressed
                            Expanded(
                              child: Center(
                                child: GestureDetector(
                                  onTap: () {
                                    if (_hapticFeedbackEnabled) HapticFeedback.selectionClick();
                                    _onTitleTap();
                                  },
                                  onLongPress: _openDevConfigSheet,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          primary.withValues(alpha: 0.13),
                                          primary.withValues(alpha: 0.04),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: primary.withValues(alpha: 0.18), width: 0.8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: primary.withValues(alpha: 0.16),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(Icons.favorite_rounded, size: 11, color: primary),
                                        ),
                                        const SizedBox(width: 7),
                                        Flexible(
                                          child: Text(
                                            WaifuProfiles.current.aiLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.4,
                                              color: colors.onSurface,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Streak — hide text label on very narrow, keep pill
                            if (AffectionService.instance.streakDays >= 2) ...[
                              AnimatedStreakBadge(streak: AffectionService.instance.streakDays),
                              const SizedBox(width: 6),
                            ],
                            // Notif bell — 42px glass, never clipped
                            GestureDetector(
                              onTap: () {
                                if (_hapticFeedbackEnabled) HapticFeedback.selectionClick();
                                setState(() {
                                  _navIndex = 1;
                                  _hasUnreadNotifs = false;
                                });
                              },
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: _hasUnreadNotifs
                                        ? [primary.withValues(alpha: 0.18), primary.withValues(alpha: 0.08)]
                                        : [tokens.panelElevated.withValues(alpha: 0.9), tokens.panel.withValues(alpha: 0.85)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _hasUnreadNotifs ? primary.withValues(alpha: 0.32) : tokens.outline.withValues(alpha: 0.22),
                                    width: 0.8,
                                  ),
                                  boxShadow: _hasUnreadNotifs
                                      ? [
                                          BoxShadow(
                                            color: primary.withValues(alpha: 0.22),
                                            blurRadius: 14,
                                            spreadRadius: -4,
                                          )
                                        ]
                                      : null,
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Icon(
                                      _hasUnreadNotifs ? Icons.notifications_active_rounded : Icons.notifications_outlined,
                                      color: _hasUnreadNotifs ? primary : colors.onSurface.withValues(alpha: 0.85),
                                      size: 20,
                                    ),
                                    if (_navIndex != 1 && _hasUnreadNotifs)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: Colors.redAccent,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: tokens.panelElevated, width: 1.4),
                                            boxShadow: [
                                              BoxShadow(color: Colors.redAccent.withValues(alpha: 0.5), blurRadius: 6),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            body: Container(
              color: LauncherColors.surfaceDark, // Fallback dark background
              child: Stack(
                children: [
                  finalDecorativeBackground(themeMode),
                  if (_navIndex == 0)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: wallpaperDimOpacity,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          child: const ColoredBox(color: Colors.black),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Builder(
                      builder: (context) {
                        try {
                          return _buildNavBody();
                        } catch (e, st) {
                          AppLogger.info(
                              'General', 'NavBody render error: $e\n$st');
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: Colors.pinkAccent, size: 48),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Render Error',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    e.toString(),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12),
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: () => setState(() {}),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  if (!_liteModeEnabled &&
                      _navIndex == 0 &&
                      _messages.isEmpty &&
                      !_isBusy)
                    Positioned.fill(
                      child: ParticleOverlay(key: _particleKey),
                    ),
                  // ── Multi-Select Delete Action Bar ────────────────────────────
                  if (_isMultiSelectMode) _buildDeleteActionBar(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget finalDecorativeBackground(AppThemeMode themeMode) {
    // Map theme mode to aurora palette
    final palette = switch (themeMode) {
      AppThemeMode.cyberPhantom => BackgroundPalette.cyberBlue,
      AppThemeMode.velvetNoir => BackgroundPalette.voidPurple,
      AppThemeMode.astralDream => BackgroundPalette.voidPurple,
      AppThemeMode.goldenEmperor => BackgroundPalette.goldSunset,
      AppThemeMode.infernoCore => BackgroundPalette.goldSunset,
      AppThemeMode.arcticBlade => BackgroundPalette.cyberBlue,
      _ => BackgroundPalette.neonNight,
    };

    // Use cached particle count — avoids AdaptivePerformanceEngine lookup every build
    final particles = _liteModeEnabled ? 0 : _cachedParticleCount;
    final useParticles = !_liteModeEnabled && particles > 0;
    final useAurora = !_liteModeEnabled && particles > 3;

    return Positioned.fill(
      child: O2AuroraBackground(
        palette: palette,
        enableParticles: useParticles,
        particleCount: particles,
        enableAurora: useAurora,
        active: _navIndex == 0, // pause animation on non-chat pages
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildAvatarArea() {
    return ChatHeaderArea(
      isSpeaking: _isSpeaking,
      isListening: _speechService.listening,
      wakeWordEnabledByUser: _wakeWordEnabledByUser,
      wakeWordRunning: _wakeWordService.isRunning,
      apiKeyStatus: _apiKeyStatus,
      liteModeEnabled: _liteModeEnabled,
      imageProviderFor: _imageProviderFor,
      chatImageAsset: _chatImageAsset,
      effectiveChatCustomPath: _effectiveChatCustomPath,
      onLogoTap: _onLogoTap,
      assistantModeEnabled: _assistantModeEnabled,
      isChatSearchActive: _isChatSearchActive,
      onChatSearchActiveChanged: (v) => setState(() => _isChatSearchActive = v),
      onChatSearchClear: () {
        _chatSearchQuery = '';
        _chatSearchController.clear();
      },
      wakeWordReady: _wakeWordReady,
      initWakeWord: _initWakeWord,
      ensureWakeWordActive: _ensureWakeWordActive,
      mounted: mounted,
      wakeEffectVisible: _wakeEffectVisible,
    );
  }

  Widget _buildChatList() {
    return ChatMessageList(
      messages: _messages,
      pastMessages: _pastMessages,
      chatSearchQuery: _chatSearchQuery,
      isChatSearchActive: _isChatSearchActive,
      chatSearchController: _chatSearchController,
      swipeCount: _swipeCount,
      scrollController: _scrollController,
      isBusy: _isBusy,
      currentMoodLabel: _currentMoodLabel,
      currentVoiceText: _currentVoiceText,
      bubbleBuilder: _buildBubble,
      typingIndicator: EnhancedTypingIndicator(moodLabel: _currentMoodLabel),
      musicBar: const _MiniMusicPlayerBar(),
      mounted: mounted,
      onRefresh: () async {
        if (!mounted) return;
        setState(() => _swipeCount++);
        if (_swipeCount < 2 && _pastMessages.isNotEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Swipe down once more to load older messages...'),
              duration: Duration(seconds: 2),
              backgroundColor: Color(0xFF9B59B6),
            ),
          );
          await Future.delayed(const Duration(milliseconds: 600));
          return;
        }
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        if (_pastMessages.isNotEmpty) {
          setState(() {
            _messages.insertAll(0, _pastMessages);
            _pastMessages.clear();
            _swipeCount = 0;
          });
        }
      },
      onSearchChanged: (q) {
        _searchDebounce?.cancel();
        _scrollDebounceTimer?.cancel();
        _searchDebounce = Timer(
          const Duration(milliseconds: 180),
          () => setState(() => _chatSearchQuery = q),
        );
      },
      onSearchClosed: () {
        setState(() {
          _isChatSearchActive = false;
          _chatSearchQuery = '';
          _chatSearchController.clear();
        });
      },
    );
  }

  // ── Liveliness helpers ─────────────────────────────────────────────────────

  /// Picks a random surprise activity and sends it to chat
  void _fireSurpriseMe() {
    final pick = _surpriseActivities[
        DateTime.now().millisecondsSinceEpoch % _surpriseActivities.length];
    _textController.text = pick;
    unawaited(_handleTextInput());
  }

  /// Lightweight topic classifier for SelfReflectionService behaviour tracking.
  String _detectTopic(String text) {
    final t = text.toLowerCase();
    if (_anyKw(
        t, ['music', 'song', 'playlist', 'spotify', 'youtube', 'sing'])) {
      return 'music';
    }
    if (_anyKw(t, ['anime', 'manga', 'episode', 'watch', 'series'])) {
      return 'anime';
    }
    if (_anyKw(t, ['game', 'play', 'level', 'gaming', 'match'])) return 'games';
    if (_anyKw(t, ['work', 'study', 'exam', 'office', 'college', 'job'])) {
      return 'work';
    }
    if (_anyKw(t, ['love', 'miss', 'feel', 'heart', 'emotion', 'crush'])) {
      return 'feelings';
    }
    if (_anyKw(t, ['food', 'eat', 'cook', 'hungry', 'dinner'])) return 'food';
    if (_anyKw(t, ['sleep', 'tired', 'rest', 'dream', 'night'])) return 'sleep';
    if (_anyKw(t, ['travel', 'trip', 'going', 'visit', 'outside'])) {
      return 'travel';
    }
    return 'general';
  }

  static bool _anyKw(String t, List<String> kw) => kw.any((k) => t.contains(k));

  /// Syncs the current PersonalityEngine mood to _currentMoodLabel
  void _updateMoodLabel() {
    try {
      final label = PersonalityEngine.instance.mood.label;
      if (mounted && label != _currentMoodLabel) {
        setState(() => _currentMoodLabel = label);
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Component', 'error: $e');
    }
  }

  /// Triggers floating particle animation based on message emotion
  void _triggerParticles(String text) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final emotion = EmotionBubbleTheme.detect(text, tokens);
    if (emotion.glowColor.alpha == 0) return; // neutral — no particles
    final emotionName = _emotionName(emotion);
    _particleKey.currentState?.trigger(emotionName);
  }

  String _emotionName(EmotionBubbleTheme theme) {
    if (theme.emoji == '💕') return 'love';
    if (theme.emoji == '😂') return 'amused';
    if (theme.emoji == '🥹') return 'sad';
    if (theme.emoji == '😤') return 'angry';
    if (theme.emoji == '✨') return 'excited';
    return 'love';
  }

  Widget _buildBubble(BuildContext context, ChatMessage msg,
      {required bool isGhost}) {
    return ChatBubbleRenderer(
      msg: msg,
      isGhost: isGhost,
      chatFontSize: _chatFontSize,
      chatSearchQuery: _chatSearchQuery,
      selectedMessageIds: _selectedMessageIds,
      isMultiSelectMode: _isMultiSelectMode,
      onEnterMultiSelectMode: () {
        setState(() {
          _isMultiSelectMode = true;
        });
      },
      onToggleMessageSelection: (id) {
        setState(() {
          if (_selectedMessageIds.contains(id)) {
            _selectedMessageIds.remove(id);
            if (_selectedMessageIds.isEmpty) {
              _isMultiSelectMode = false;
            }
          } else {
            _selectedMessageIds.add(id);
          }
        });
      },
      onTogglePin: (message) {
        setState(() {
          final updated = message.copyWith(isPinned: !message.isPinned);
          final idx = _messages.indexWhere((m) => m.id == message.id);
          if (idx != -1) _messages[idx] = updated;
          final pIdx = _cp.pastMessages.indexWhere((m) => m.id == message.id);
          if (pIdx != -1) _cp.pastMessages[pIdx] = updated;
          if (updated.isPinned) {
            _pinnedMessages.add(updated);
            _showInAppNotificationPopup('Pinned message');
          } else {
            _pinnedMessages.removeWhere((m) => m.id == updated.id);
            _showInAppNotificationPopup('Unpinned');
          }
        });
      },
      onShowReactionPicker: _showReactionPicker,
      onShowNotification: _showInAppNotificationPopup,
      onDownloadImage: _downloadImageFromUrl,
      chatImageAsset: _chatImageAsset,
      effectiveChatCustomPath: _effectiveChatCustomPath,
      imageProviderFor: _imageProviderFor,
    );
  }

  // ── Multi-select Delete Action Bar ────────────────────────────────────────
  Widget _buildDeleteActionBar() {
    final count = _selectedMessageIds.length;
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.black.withValues(alpha: 0.85),
            border: Border.all(
                color: Colors.pinkAccent.withValues(alpha: 0.5), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.pinkAccent.withValues(alpha: 0.18),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ],
          ),
          child: Row(
            children: [
              // Cancel
              GestureDetector(
                onTap: () {
                  setState(() {
                    _isMultiSelectMode = false;
                    _selectedMessageIds.clear();
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text('Cancel',
                      style: GoogleFonts.outfit(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 10),
              // Count indicator
              Expanded(
                child: Text(
                  '$count message${count == 1 ? '' : 's'} selected',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              // Delete
              GestureDetector(
                onTap: count == 0 ? null : _deleteSelectedMessages,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.redAccent.withValues(alpha: 0.18),
                    border: Border.all(
                        color: Colors.redAccent.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.delete_rounded,
                          color: Colors.redAccent, size: 16),
                      const SizedBox(width: 5),
                      Text('Delete',
                          style: GoogleFonts.outfit(
                              color: Colors.redAccent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteSelectedMessages() async {
    if (_selectedMessageIds.isEmpty) return;
    final idsToDelete = Set<String>.from(_selectedMessageIds);

    // 1. Clear selection UI state first
    setState(() {
      _selectedMessageIds.clear();
      _isMultiSelectMode = false;
    });

    // 2. Remove from provider (notifies listeners → UI rebuilds instantly)
    _cp.deleteMessages(idsToDelete);

    // 3. Sync remaining to Firebase so AI prompt context is clean
    final remaining = [..._cp.pastMessages, ..._cp.messages];
    await FirestoreService().saveChatHistory(remaining, personaId: _selectedPersona);
  }

  /// Downloads a network image to the device's Pictures/AnimeWaifu folder
  Future<void> _downloadImageFromUrl(String url) async {
    try {
      final response =
          await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      if (response.statusCode == 200 && response.bodyBytes.length > 500) {
        // Save to app-accessible external storage
        final dir = await getApplicationDocumentsDirectory();
        final imgDir = Directory('${dir.path}/saved_images');
        if (!await imgDir.exists()) await imgDir.create(recursive: true);
        final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File('${imgDir.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);

        // Also try saving to external Pictures folder for gallery visibility
        try {
          final extDir = Platform.isAndroid
              ? Directory('/storage/emulated/0/Pictures/AnimeWaifu')
              : Directory.systemTemp;
          if (!await extDir.exists()) await extDir.create(recursive: true);
          final extFile = File('${extDir.path}/$fileName');
          await extFile.writeAsBytes(response.bodyBytes);
        } catch (_) {
          // External storage may not be accessible, app-internal save is enough
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('💾 Image saved to Pictures/AnimeWaifu!'),
              backgroundColor: Colors.green.shade700,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to download image'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'Image download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('❌ Download failed: ${e.toString().split(':').first}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildInputArea() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final tokens = context.appTokens;
    final isListening = _speechService.listening;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final navPadding = MediaQuery.paddingOf(context).bottom;
    final bottomInset = keyboardHeight > 0 ? 8.0 : (navPadding > 0 ? navPadding + 2 : 10.0);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -400) unawaited(_launchAssistantOverlay());
      },
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.fromLTRB(0, 0, 0, bottomInset),
        child: Container(
          decoration: BoxDecoration(
            // subtle top fade divider — sexy separation from chat
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.06), width: 0.7),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withValues(alpha: 0.06), Colors.transparent],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // BEAST image preview — glass pill with 82x82 + accent remove
                if (_selectedImage != null)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) => Transform.scale(scale: v, child: Opacity(opacity: v.clamp(0.0, 1.0), child: child)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [primary.withValues(alpha: 0.14), Colors.white.withValues(alpha: 0.04)]),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: primary.withValues(alpha: 0.18), width: 0.9),
                            boxShadow: [BoxShadow(color: primary.withValues(alpha: 0.12), blurRadius: 14, spreadRadius: -6)],
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Image.file(_selectedImage!, width: 82, height: 82, fit: BoxFit.cover),
                              ),
                              Positioned(
                                top: -8,
                                right: -8,
                                child: GestureDetector(
                                  onTap: () { HapticFeedback.selectionClick(); _removeSelectedImage(); },
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [primary, LauncherColors.accentSoft]),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: tokens.panelElevated, width: 1.6),
                                      boxShadow: [BoxShadow(color: primary.withValues(alpha: 0.35), blurRadius: 10, spreadRadius: -2)],
                                    ),
                                    child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.62),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.image_rounded, color: Colors.white.withValues(alpha: 0.85), size: 10),
                                      const SizedBox(width: 4),
                                      Text('Attached', style: GoogleFonts.outfit(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // BEAST input bar — perfect alignment, buttery morph
                RepaintBoundary(
                  child: PremiumChatInputBar(
                    controller: _textController,
                    focusNode: _chatFocusNode,
                    onSend: () => unawaited(_handleTextInput()),
                    onMicTap: () => unawaited(_toggleManualMic()),
                    onImagePick: () => unawaited(_pickImage()),
                    onSurpriseMe: _fireSurpriseMe,
                    onAssistantOverlay: () => unawaited(_launchAssistantOverlay()),
                    hasImage: _selectedImage != null,
                    isListening: isListening,
                    isThinking: _isBusy || _isSubmittingText,
                    accentColor: primary,
                    smartReplies: _cp.quickReplies,
                    onSmartReply: (reply) async {
                      HapticFeedback.lightImpact();
                      _cp.quickReplies = [];
                      _textController.text = reply;
                      final ctx = _messages.reversed.take(3).map((m) => m.content).join(' ');
                      await SmartReplyService.instance.recordUsage(reply, ctx);
                      unawaited(_handleTextInput());
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Triggers the floating assistant overlay popup (like Google Assistant).
  Future<void> _launchAssistantOverlay() async {
    try {
      // Check permission first before attempting to show
      if (Platform.isAndroid || Platform.isLinux) {
        final canOverlay = await _assistantModeService.canDrawOverlays();
        if (!canOverlay) {
          // Show a clear dialog explaining why the permission is needed
          if (!mounted) return;
          final granted = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF1A0B2E),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(Icons.layers_rounded, color: Color(0xFFFF4081)),
                  const SizedBox(width: 10),
                  Text('Overlay Permission',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18)),
                ],
              ),
              content: Text(
                '${WaifuProfiles.current.name} needs "Display over other apps" permission to show the assistant popup while you use other apps.\n\nTap "Allow" to open Settings and enable it.',
                style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                    fontSize: 14),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Not Now',
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.54))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF4081),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Allow',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                ),
              ],
            ),
          );
          if (granted != true) {
            // User declined — fall back to in-app mic
            if (mounted) unawaited(_toggleManualMic());
            return;
          }
          await _assistantModeService.requestOverlayPermission();
          // Give user time to grant in Settings, then re-check
          await Future.delayed(const Duration(seconds: 1));
          final nowGranted = await _assistantModeService.canDrawOverlays();
          if (!nowGranted) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      'Permission not granted yet. Enable "Display over other apps" in Settings, then try again.'),
                  duration: Duration(seconds: 4),
                ),
              );
              unawaited(_toggleManualMic());
            }
            return;
          }
        }
      }

      final opened = await _assistantModeService.showAssistantOverlay();
      if (opened) return;

      // Fallback: if native overlay is unavailable, start manual mic session.
      if (mounted) unawaited(_toggleManualMic());
    } catch (e, stackTrace) {
      if (kDebugMode) {
        AppLogger.debug('General', 'Error launching assistant overlay: $e');
        debugPrintStack(stackTrace: stackTrace);
      }
      if (mounted) unawaited(_toggleManualMic());
    }
  }

// ── Notification history helpers ──────────────────────────────────────────
  void _showInAppNotificationPopup(String message) {
    if (!mounted || _isDisposed) return;
    final text = message.trim();
    if (text.isEmpty || !_isInForeground) return;

    _inAppNotifHideTimer?.cancel();
    if (mounted) {
      setState(() {
        _inAppNotifText = text;
        _showInAppNotif = true;
        _hasUnreadNotifs = true; // light up the bell badge
      });
    } else {
      _inAppNotifText = text;
      _showInAppNotif = true;
      _hasUnreadNotifs = true; // light up the bell badge
    }

    _inAppNotifHideTimer = Timer(const Duration(milliseconds: 2400), () {
      if (_isDisposed || !mounted) return;
      setState(() => _showInAppNotif = false);
      Future<void>.delayed(const Duration(milliseconds: 280), () {
        if (_isDisposed || !mounted || _showInAppNotif) return;
        setState(() => _inAppNotifText = '');
      });
    });
  }

  Future<void> _loadNotifHistory() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList('notif_history') ?? [];
    if (!mounted) return;
    setState(() {
      _notifHistory = raw.map((s) {
        try {
          final decoded = jsonDecode(s);
          if (decoded is Map) {
            return Map<String, String>.from(decoded);
          }
          return {'msg': s, 'ts': ''};
        } catch (_) {
          return {'msg': s, 'ts': ''};
        }
      }).toList();
    });
  }

  Future<void> _addNotifToHistory(String message) async {
    final entry = {
      'msg': message,
      'ts': DateTime.now().toIso8601String(),
    };
    if (mounted) setState(() => _notifHistory.insert(0, entry));
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList('notif_history') ?? [];
    raw.insert(0, jsonEncode(entry));
    if (raw.length > 100) raw.removeLast();
    await prefs.setStringList('notif_history', raw);
  }

  Future<void> _clearNotifHistory() async {
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A0A2E),
        title: Text('Clear Notifications?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: const Text('This will clear all notification history.',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Clear',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _notifHistory.clear());
    final prefs = PrefsCache.instance;
    await prefs.remove('notif_history');
  }

  Future<void> _removeNotifAt(int index) async {
    if (!mounted) return;
    setState(() => _notifHistory.removeAt(index));
    final prefs = PrefsCache.instance;
    final items = _notifHistory.map((e) => jsonEncode(e)).toList();
    await prefs.setStringList('notif_history', items);
  }

// ── Nav body switcher ─────────────────────────────────────────────────────
  Widget _buildNavBody() {
    switch (_navIndex) {
      case 0:
        return SlideTransition(
          position: const AlwaysStoppedAnimation(Offset.zero),
          child: FadeTransition(
            opacity: const AlwaysStoppedAnimation(1.0),
            child: SafeArea(
              top: false,
              bottom: false,
              child: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.viewInsetsOf(context).bottom > 0
                            ? 0
                            : 0),
                    child: Column(
                      children: [
                        SizedBox(height: MediaQuery.paddingOf(context).top + 60),
                        _buildAvatarArea(),
                        _buildChatList(),
                        _buildInputArea(),
                      ],
                    ),
                  ),
                  // Scroll-to-bottom button
                  Positioned(
                    right: 16,
                    bottom:
                        MediaQuery.viewInsetsOf(context).bottom > 0 ? 80 : 120,
                    child: AnimatedSlide(
                      offset: _showScrollToBottom
                          ? Offset.zero
                          : const Offset(0, 2),
                      duration: const Duration(milliseconds: 200),
                      child: AnimatedOpacity(
                        opacity: _showScrollToBottom ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: !_showScrollToBottom,
                          child: FloatingActionButton.small(
                            heroTag: 'scroll_to_bottom',
                            backgroundColor: Colors.white.withValues(alpha: 0.15),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _scrollToBottom();
                            },
                            child: const Icon(Icons.arrow_downward_rounded,
                                color: Colors.white70),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case 1:
        return _buildNotificationsPage();
      case 2:
        return FeaturesHubPage(
          onBack: () => setState(() => _navIndex = 0),
          onOpenCloudinary: () => setState(() => _navIndex = 12),
        );
      case 3:
        return _buildSettingsPage();
      case 4:
        return const ThemesPage();
      case 5:
        return _buildDevConfigPage();
      case 6:
        return _buildDebugPage();
      case 7:
        return _buildAboutPage();
      case 12:
        return _buildComingSoonPage();
      default:
        return const SizedBox.shrink();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Heart — heartbeat pulse + breathing glow for empty chat state
// ─────────────────────────────────────────────────────────────────────────────
class _AnimatedHeart extends StatefulWidget {
  const _AnimatedHeart();
  @override
  State<_AnimatedHeart> createState() => _AnimatedHeartState();
}

class _AnimatedHeartState extends State<_AnimatedHeart>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _glowCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _opacityAnim;

  @override
  void initState() {
    super.initState();
    // Heartbeat double-pulse: dum-dum pause dum-dum…
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.22), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 1.0), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.13), weight: 13),
      TweenSequenceItem(tween: Tween(begin: 1.13, end: 1.0), weight: 55),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Slow glow breathe
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _opacityAnim = Tween<double>(begin: 0.30, end: 0.75)
        .animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _glowCtrl]),
      builder: (_, _) => Transform.scale(
        scale: _scaleAnim.value,
        child: Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: _opacityAnim.value * 0.55),
                blurRadius: 20.0,
                spreadRadius: 2.0,
              ),
            ],
            gradient: RadialGradient(colors: [
              primary.withValues(alpha: 0.22),
              primary.withValues(alpha: 0.04),
            ]),
            border: Border.all(
              color: primary.withValues(alpha: _opacityAnim.value * 0.65),
              width: 1.8,
            ),
          ),
          child: Icon(
            Icons.favorite_rounded,
            color: primary.withValues(alpha: 0.88),
            size: 38,
          ),
        ),
      ),
    );
  }
}

// ── Typing Indicator (3-dot bounce animation) ─────────────────────────────────
class _TypingIndicator extends StatefulWidget {
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      ),
    );
    _anims = _controllers
        .map((c) => Tween<double>(begin: 0, end: -6)
            .animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)))
        .toList();

    _startBounce();
  }

  void _startBounce() async {
    while (mounted) {
      for (int i = 0; i < 3; i++) {
        if (!mounted) break;
        unawaited(
            _controllers[i].forward().then((_) => _controllers[i].reverse()));
        await Future.delayed(const Duration(milliseconds: 130));
      }
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          return AnimatedBuilder(
            animation: _anims[i],
            builder: (_, _) => Transform.translate(
              offset: Offset(0, _anims[i].value),
              child: Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Mini Music Player Bar (auto-hides 20s after pause) ────────────────────────
class _MiniMusicPlayerBar extends StatefulWidget {
  const _MiniMusicPlayerBar();
  @override
  State<_MiniMusicPlayerBar> createState() => _MiniMusicPlayerBarState();
}

class _MiniMusicPlayerBarState extends State<_MiniMusicPlayerBar> {
  Timer? _hideTimer;
  bool _visible = true;
  bool? _lastPlaying;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _onPlayingChanged(bool playing) {
    if (!mounted) return;
    if (playing) {
      _hideTimer?.cancel();
      if (!_visible) setState(() => _visible = true);
    } else {
      _hideTimer?.cancel();
      _hideTimer = Timer(const Duration(seconds: 20), () {
        if (mounted) setState(() => _visible = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = MusicPlayerService.instance;
    return ValueListenableBuilder<SongModel?>(
      valueListenable: svc.currentSong,
      builder: (context, song, _) {
        if (song == null) return const SizedBox.shrink();
        if (!_visible) return const SizedBox.shrink();
        return ValueListenableBuilder<bool>(
          valueListenable: svc.isPlaying,
          builder: (context, playing, _) {
            if (_lastPlaying != playing) {
              _lastPlaying = playing;
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _onPlayingChanged(playing));
            }
            return AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              child: Container(
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1A1225),
                      Colors.pinkAccent.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.pinkAccent.withValues(alpha: 0.30)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.pinkAccent.withValues(alpha: 0.08),
                        blurRadius: 14,
                        spreadRadius: 1)
                  ],
                ),
                child: Row(children: [
                  const SizedBox(width: 12),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.pinkAccent.withValues(alpha: 0.18)),
                    child: Icon(
                        playing
                            ? Icons.equalizer_rounded
                            : Icons.music_note_rounded,
                        color: Colors.pinkAccent,
                        size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                          Text(
                              playing
                                  ? '\u266a Now Playing'
                                  : '\u23f8 Paused — vanishes in 20s',
                              style: GoogleFonts.outfit(
                                  color: playing
                                      ? Colors.pinkAccent
                                          .withValues(alpha: 0.80)
                                      : Colors.white38,
                                  fontSize: 10)),
                        ]),
                  ),
                  IconButton(
                    icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.pinkAccent,
                        size: 26),
                    onPressed: playing ? svc.pause : svc.play,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded,
                        color: Colors.white54, size: 22),
                    onPressed: svc.skipToNext,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white24, size: 16),
                    onPressed: () {
                      _hideTimer?.cancel();
                      if (!mounted) return;
                      setState(() => _visible = false);
                    },
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                  ),
                  const SizedBox(width: 4),
                ]),
              ),
            );
          },
        );
      },
    );
  }
}

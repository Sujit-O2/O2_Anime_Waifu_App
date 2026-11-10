import 'package:home_widget/home_widget.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/services/user_profile/affection_service.dart';

// Background callback when a widget button is clicked and the app is dead.
// Voice taps arrive as `anime_waifu://action/voice_chat`; persist a pending
// flag so the next foreground launch can deep-link to the voice screen.
@pragma('vm:entry-point')
Future<void> interactiveCallback(Uri? data) async {
  if (data?.host == 'action' && data!.pathSegments.isNotEmpty) {
    final action = data.pathSegments.first;
    if (kDebugMode)
      AppLogger.debug('Auto', 'Widget action clicked: $action');
    if (action == 'voice_chat') {
      try {
        await HomeWidget.saveWidgetData<String>(
          'pending_voice_action',
          'voice_chat',
        );
        await HomeWidget.saveWidgetData<String>(
          'pending_voice_route',
          HomeWidgetService.voiceRoute,
        );
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', 'Widget voice action save failed: $e');
      }
    }
  }
}

/// All 6 widget provider class names on the Android side
const _allProviders = [
  'WaifuDashboardWidgetProvider',
  'WaifuStatusMonitorWidgetProvider',
  'WaifuWeatherTimeWidgetProvider',
  'WaifuActionsHubWidgetProvider',
  'WaifuQuoteBannerWidgetProvider',
  'AssistantWidgetProvider',
];

class HomeWidgetService {
  // Android: use package name as the group identifier
  static const String appGroupId = 'com.example.anime_waifu';
  static const String androidProviderName = 'WaifuDashboardWidgetProvider';
  static const String assistantProviderName = 'AssistantWidgetProvider';

  /// In-app route the assistant widget's voice button deep-links to
  /// (see [AppRouter.voiceCall]).
  static const String voiceRoute = '/voice-call';

  /// Tap URI carried by the assistant widget's voice button; handled by
  /// [interactiveCallback] when the app is dead.
  static const String voiceActionUri = 'anime_waifu://action/voice_chat';

  static Future<void> initialize() async {
    try {
      await HomeWidget.setAppGroupId(appGroupId);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[HomeWidget] setAppGroupId failed: $e');
    }
    try {
      await HomeWidget.registerInteractivityCallback(interactiveCallback);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[HomeWidget] registerInteractivityCallback failed: $e',
        );
    }
  }

  /// Save a key-value pair
  static Future<void> _save<T>(String key, T value) async {
    try {
      await HomeWidget.saveWidgetData<T>(key, value);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'HomeWidget save error for $key: $e');
    }
  }

  /// Trigger all widget providers to redraw — failures are swallowed individually
  static Future<void> _triggerAll() async {
    for (final provider in _allProviders) {
      try {
        await HomeWidget.updateWidget(androidName: provider);
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', 'HomeWidget update error for $provider: $e');
      }
    }
  }

  /// Pushes the current relationship status to all widgets
  static Future<void> updateAffectionWidget() async {
    try {
      final svc = AffectionService.instance;
      await _save<String>('affection_level', svc.levelName);
      await _save<int>('affection_points', svc.points);
      await _save<int>('affection_progress', (svc.levelProgress * 100).toInt());
      await _triggerAll();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Affection Widget: $e');
    }
  }

  /// Pushes a new quote string to the Quote Banner widget
  static Future<void> updateQuoteWidget(String quote) async {
    try {
      await _save<String>('daily_quote', quote);
      await _triggerAll();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Quote Widget: $e');
    }
  }

  /// Pushes latest chat message to the Dashboard widget
  static Future<void> updateLatestMessage(String message) async {
    try {
      await _save<String>('latest_chat', message);
      await HomeWidget.updateWidget(
        androidName: 'WaifuDashboardWidgetProvider',
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating latest message: $e');
    }
  }

  /// Pushes weather data to the Weather widget
  static Future<void> updateWeather(String temp, String description) async {
    try {
      await _save<String>('weather_temp', temp);
      await _save<String>('weather_desc', description);
      await HomeWidget.updateWidget(
        androidName: 'WaifuWeatherTimeWidgetProvider',
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Weather Widget: $e');
    }
  }

  /// Pushes music player state to the Dashboard widget
  static Future<void> updateMusicWidget({
    required String title,
    required String artist,
    required bool isPlaying,
  }) async {
    try {
      await _save<String>('music_title', title);
      await _save<String>('music_artist', artist);
      await _save<bool>('music_playing', isPlaying);
      await HomeWidget.updateWidget(
        androidName: 'WaifuDashboardWidgetProvider',
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Music Widget: $e');
    }
  }

  /// Update Anime of the Day widget
  static Future<void> updateAnimeOfDay(String title, String imageUrl) async {
    try {
      await _save<String>('anime_of_day_title', title);
      await _save<String>('anime_of_day_image', imageUrl);
      await HomeWidget.updateWidget(
        androidName: 'WaifuDashboardWidgetProvider',
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Anime of Day Widget: $e');
    }
  }

  /// Update Streak and Mood widget (Home Screen)
  static Future<void> updateStreakAndMood(
    int streak,
    String moodName,
    String moodEmoji,
  ) async {
    try {
      await _save<int>('user_login_streak', streak);
      await _save<String>('waifu_mood_name', moodName);
      await _save<String>('waifu_mood_emoji', moodEmoji);
      await HomeWidget.updateWidget(
        androidName: 'WaifuStatusMonitorWidgetProvider',
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Streak/Mood Widget: $e');
    }
  }

  /// Lock Screen Live Activity: Update currently watching anime progress
  static Future<void> updateLockScreenWatchProgress(
    String animeTitle,
    int currentEp,
    int totalEps,
    double progressPercent,
  ) async {
    try {
      // For iOS Live Activities / Android Media Style notifications
      await _save<String>('lock_anime_title', animeTitle);
      await _save<int>('lock_current_ep', currentEp);
      await _save<int>('lock_total_eps', totalEps);
      await _save<double>('lock_progress_pct', progressPercent);

      // Trigger a specific update for the lock screen activity provider
      await HomeWidget.updateWidget(iOSName: 'WaifuWatchProgressActivity');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          'Error updating Lock Screen Watch Progress: $e',
        );
    }
  }

  /// Pushes battery level to the Assistant widget (`battery_level` /
  /// `battery_text` keys; the native provider falls back to
  /// [WidgetSupport.batteryPercent] when no Dart value was ever saved).
  static Future<void> updateBatteryLevel(int level) async {
    try {
      final clamped = level.clamp(0, 100);
      await _save<int>('assistant_battery_level', clamped);
      await _save<String>('assistant_battery_text', '$clamped%');
      await HomeWidget.updateWidget(androidName: assistantProviderName);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Battery Widget: $e');
    }
  }

  /// Arms the assistant widget's one-tap voice button: saves the enabled
  /// flag, deep-link route and tap URI the native provider reads, then
  /// redraws the widget. Tap handling lives in [interactiveCallback] /
  /// the provider's PendingIntent (route extra + [voiceActionUri]).
  static Future<void> updateVoiceAction({bool enabled = true}) async {
    try {
      await _save<bool>('assistant_voice_enabled', enabled);
      await _save<String>('assistant_voice_route', voiceRoute);
      await _save<String>('assistant_voice_uri', voiceActionUri);
      await HomeWidget.updateWidget(androidName: assistantProviderName);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error updating Voice Widget Action: $e');
    }
  }

  /// One-shot refresh of the Assistant widget's live fields (battery,
  /// streak, mood). Each argument is optional; omitted values keep their
  /// previously saved widget data.
  static Future<void> refreshAssistantWidget({
    int? batteryLevel,
    int? streak,
    String? moodName,
    String? moodEmoji,
  }) async {
    try {
      if (batteryLevel != null) {
        final clamped = batteryLevel.clamp(0, 100);
        await _save<int>('assistant_battery_level', clamped);
        await _save<String>('assistant_battery_text', '$clamped%');
      }
      if (streak != null) await _save<int>('user_login_streak', streak);
      if (moodName != null) await _save<String>('waifu_mood_name', moodName);
      if (moodEmoji != null)
        await _save<String>('waifu_mood_emoji', moodEmoji);
      await HomeWidget.updateWidget(androidName: assistantProviderName);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'Error refreshing Assistant Widget: $e');
    }
  }

  /// Force-refresh all widgets
  static Future<void> forceUpdateAll() async {
    await _triggerAll();
  }
}

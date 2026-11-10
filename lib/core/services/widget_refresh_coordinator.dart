import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/network/secure_http_client.dart';
import 'package:anime_waifu/core/repositories/user_settings_repository.dart';
import 'package:anime_waifu/core/services/battery_aware_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_state_engine.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/widgets/launcher_experience/widget_refresh_debouncer.dart';

/// OpenWeather's documented default endpoint, used whenever [AppConfig]
/// carries no usable value.
const String defaultOpenWeatherBaseUrl =
    'https://api.openweathermap.org/data/2.5/weather';

class WidgetRefreshCoordinator {
  /// Resolves the OpenWeather endpoint to request.
  ///
  /// [AppConfig.openWeatherBaseUrl] is non-nullable, so a `??` against this
  /// default was statically dead and its safety net could never fire. The
  /// fallback that was intended is "no usable endpoint configured", which for a
  /// non-nullable getter means empty/whitespace — resolving that here means a
  /// blank config can no longer send the request to an empty host.
  @visibleForTesting
  static String resolveWeatherBaseUrl(AppConfig config) {
    final configured = config.openWeatherBaseUrl.trim();
    return configured.isEmpty ? defaultOpenWeatherBaseUrl : configured;
  }

  /// Fetches weather directly from OpenWeatherMap and pushes to widget
  static Future<void> refreshWeatherWidget() async {
    if (!WeatherService.isConfigured) {
      AppLogger.info('Weather', 'OPENWEATHER_API_KEY not set, skipping');
      return;
    }
    try {
      final apiKey =
          (const bool.hasEnvironment('OPENWEATHER_API_KEY') ? const String.fromEnvironment('OPENWEATHER_API_KEY') : null)?.replaceAll('"', '').trim() ?? '';
      if (apiKey.isEmpty) return;
      final baseUrl = resolveWeatherBaseUrl(sl<AppConfig>());
      final uri = Uri.parse(
        '$baseUrl?q=${sl<UserSettingsRepository>().defaultCity}&appid=$apiKey&units=metric&lang=en',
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
        final descCap = desc.toString().isNotEmpty
            ? '${desc.toString()[0].toUpperCase()}${desc.toString().substring(1)}'
            : 'Unknown';
        await HomeWidgetService.updateWeather('$temp°C', descCap);
        if (kDebugMode) {
          AppLogger.debug('Weather', 'Widget updated: $temp°C, $descCap');
        }
      } else {
        if (kDebugMode) {
          AppLogger.debug('Weather', 'API returned ${res.statusCode}');
        }
        await HomeWidgetService.updateWeather('--°', 'Unable to fetch');
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Weather', 'Widget refresh error: $e');
    }
  }

  /// Emoji shown next to the companion's live mood on widgets.
  static const Map<CompanionMood, String> _moodEmoji = {
    CompanionMood.joy: '😄',
    CompanionMood.tsundere: '😤',
    CompanionMood.melancholy: '😔',
    CompanionMood.affectionate: '💖',
    CompanionMood.sleepy: '😴',
    CompanionMood.neutral: '😐',
  };

  /// Refreshes ALL widget data — called on startup and periodically
  static Future<void> refreshAllWidgets() async {
    await refreshWeatherWidget();
    try {
      final svc = AffectionService.instance;
      // Live companion mood (time-of-day drift applied) — not the
      // affection level name, which only changes on level-ups.
      final moodEngine = MoodStateEngine.instance;
      moodEngine.load();
      final mood = moodEngine.tick();
      final moodName = mood.label;
      final moodEmoji = _moodEmoji[mood] ?? '😐';
      // Canonical gamification streak, falling back to the affection
      // streak for users who never recorded a streak activity.
      final streakInfo = await StreakService.getStreak();
      final streak = streakInfo.current > 0
          ? streakInfo.current
          : svc.streakDays;
      await HomeWidgetService.updateStreakAndMood(
        streak,
        moodName,
        moodEmoji,
      );
      // Assistant widget: live battery + same streak/mood, plus arming
      // the one-tap voice button on every refresh cycle.
      final batteryLevel = BatteryAwareService.instance.batteryLevel;
      await HomeWidgetService.refreshAssistantWidget(
        batteryLevel: batteryLevel,
        streak: streak,
        moodName: moodName,
        moodEmoji: moodEmoji,
      );
      await HomeWidgetService.updateVoiceAction();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Streak/Mood widget update error: $e');
      }
    }
    try {
      await HomeWidgetService.updateAffectionWidget();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Affection widget update error: $e');
      }
    }
    try {
      await HomeWidgetService.updateQuoteWidget(QuoteService.getDailyQuote());
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Quote widget update error: $e');
      }
    }
  }

  /// LAUNCH-002, LAUNCH-013: Requests a debounced, rate-limited refresh of all widgets
  static Future<void> requestCoalescedRefresh([
    WidgetTriggerSetting trigger = WidgetTriggerSetting.appResumed,
  ]) async {
    await WidgetRefreshDebouncer.instance.requestRefresh(
      refreshCallback: refreshAllWidgets,
      trigger: trigger,
    );
  }
}

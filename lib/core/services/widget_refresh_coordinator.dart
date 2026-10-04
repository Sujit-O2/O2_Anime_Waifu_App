import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/repositories/user_settings_repository.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/services/waifu_system/affection_service.dart';
import 'package:anime_waifu/services/utilities_core/quote_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/integrations/home_widget_service.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/network/secure_http_client.dart';

class WidgetRefreshCoordinator {
  /// Fetches weather directly from OpenWeatherMap and pushes to widget
  static Future<void> refreshWeatherWidget() async {
    if (!WeatherService.isConfigured) {
      AppLogger.info('Weather', 'OPENWEATHER_API_KEY not set, skipping');
      return;
    }
    try {
      final apiKey = dotenv.env['OPENWEATHER_API_KEY']?.replaceAll('"', '').trim() ?? '';
      if (apiKey.isEmpty) return;
      final baseUrl = sl<AppConfig>().openWeatherBaseUrl ?? 'https://api.openweathermap.org/data/2.5/weather';
      final uri = Uri.parse(
        '$baseUrl?q=${sl<UserSettingsRepository>().defaultCity}&appid=$apiKey&units=metric&lang=en',
      );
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
    } catch (e, st) {
      if (kDebugMode) AppLogger.debug('Weather', 'Widget refresh error: $e');
    }
  }

  /// Refreshes ALL widget data — called on startup and periodically
  static Future<void> refreshAllWidgets() async {
    await refreshWeatherWidget();
    try {
      final svc = AffectionService.instance;
      final levelName = svc.levelName;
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
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Streak/Mood widget update error: $e');
      }
    }
    try {
      await HomeWidgetService.updateAffectionWidget();
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Affection widget update error: $e');
      }
    }
    try {
      await HomeWidgetService.updateQuoteWidget(QuoteService.getDailyQuote());
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug('Widgets', 'Quote widget update error: $e');
      }
    }
  }
}

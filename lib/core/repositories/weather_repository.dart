import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/repositories/user_settings_repository.dart';
import 'dart:convert';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/security/network_security.dart';
import 'package:anime_waifu/services/security/secure_log.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class WeatherData {
  final String temperature;
  final String description;

  WeatherData({required this.temperature, required this.description});
}

abstract class IWeatherRepository {
  Future<WeatherData?> fetchCurrentWeather();
}

class WeatherRepository implements IWeatherRepository {
  final String? _apiKeyOverride;

  WeatherRepository({String? apiKeyOverride})
    : _apiKeyOverride = apiKeyOverride;

  @override
  Future<WeatherData?> fetchCurrentWeather() async {
    final apiKey =
        _apiKeyOverride ??
        (const bool.hasEnvironment('OPENWEATHER_API_KEY') ? const String.fromEnvironment('OPENWEATHER_API_KEY') : null)?.replaceAll('"', '').trim() ??
        '';
    // AO10: presence-only logging — never print the key itself.
    if (apiKey.isEmpty) {
      AppLogger.info(
        'Weather',
        'OPENWEATHER_API_KEY ${SecureLog.presence(apiKey)}, skipping',
      );
      return null;
    }

    try {
      // AO5: OpenWeatherMap only accepts `appid` as a query param (provider
      // limitation) — mitigate with forced-https + pinned client + no key
      // logging. Where a provider supports it, prefer
      // NetworkSecurity.bearerHeaders (header) or POST body instead of URL.
      final uri = NetworkSecurity.requireHttps(
        Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?q=${sl<UserSettingsRepository>().defaultCity}&appid=$apiKey&units=metric&lang=en',
        ),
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

        return WeatherData(temperature: temp, description: descCap);
      }
    } catch (e) {
      AppLogger.debug('WeatherRepository', 'Failed to fetch weather: $e');
    }
    return null;
  }
}

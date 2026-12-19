import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:geolocator/geolocator.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/app_config.dart';

class WeatherService {
  static const String _baseUrl =
      'https://api.openweathermap.org/data/2.5/weather';
  static const String _wttrBaseUrl = 'https://wttr.in';

  static bool get isConfigured => true; // wttr.in works without any key

  static String _cityOverride = '';
  static String _unit = 'C';
  static Map<String, dynamic>? _companionLightingCache;
  static String _companionLightingCacheCity = '';
  static DateTime? _companionLightingCacheAt;

  // AB54: once the OS reports permanently-denied, never call
  // requestPermission() again from polling paths (getWeather/getForecast may
  // run on every chatbot turn). Reset via [resetLocationPermissionCache],
  // e.g. after the user returns from system settings.
  static bool _locationPermanentlyDenied = false;

  /// AB54: clears the permanently-denied latch so GPS may be tried again.
  static void resetLocationPermissionCache() {
    _locationPermanentlyDenied = false;
  }

  /// AB54: whether location is latched as permanently denied.
  static bool get isLocationPermanentlyDenied => _locationPermanentlyDenied;

  static void configure({String? city, String? unit}) {
    if (city != null) _cityOverride = city;
    if (unit != null) _unit = unit;
  }

  static Future<Map<String, dynamic>?> getCompanionLightingProfile() async {
    final city = _cityOverride.trim();
    if (city.isEmpty) {
      // Local device clock fallback so companion lighting uniforms always adapt to diurnal cycle
      final now = DateTime.now();
      final hour = now.hour;
      final minute = now.minute;
      final isPm = hour >= 12;
      final displayHour = hour % 12 == 0 ? 12 : hour % 12;
      final timeStr =
          '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
      return {
        'cloudCover': 0.1,
        'precipitationMm': 0.0,
        'condition': 'Clear',
        'sunrise': '06:00 AM',
        'sunset': '06:30 PM',
        'localTime': timeStr,
        'fetchedAtEpochMs': now.millisecondsSinceEpoch,
      };
    }

    final cached = _companionLightingCache;
    final cachedAt = _companionLightingCacheAt;
    if (cached != null &&
        _companionLightingCacheCity == city &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < const Duration(minutes: 30)) {
      return Map<String, dynamic>.from(cached);
    }

    try {
      final uri = Uri.parse(
        '$_wttrBaseUrl/${Uri.encodeComponent(city)}?format=j1',
      );
      final response = await secureHttpClient
          .get(uri, headers: const {'User-Agent': 'O2Waifu/1.0'})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final currentList = decoded['current_condition'] as List?;
      final current =
          currentList != null &&
              currentList.isNotEmpty &&
              currentList.first is Map
          ? Map<String, dynamic>.from(currentList.first as Map)
          : const <String, dynamic>{};
      final forecast = decoded['weather'] as List?;
      final today =
          forecast != null && forecast.isNotEmpty && forecast.first is Map
          ? Map<String, dynamic>.from(forecast.first as Map)
          : const <String, dynamic>{};
      final astronomyList = today['astronomy'] as List?;
      final astronomy =
          astronomyList != null &&
              astronomyList.isNotEmpty &&
              astronomyList.first is Map
          ? Map<String, dynamic>.from(astronomyList.first as Map)
          : const <String, dynamic>{};
      final descriptionList = current['weatherDesc'] as List?;
      final description =
          descriptionList != null &&
              descriptionList.isNotEmpty &&
              descriptionList.first is Map
          ? Map<String, dynamic>.from(
              descriptionList.first as Map,
            )['value']?.toString()
          : null;
      final profile = <String, dynamic>{
        'cloudCover':
            ((num.tryParse(current['cloudcover']?.toString() ?? '') ?? 0) / 100)
                .clamp(0.0, 1.0),
        'precipitationMm':
            num.tryParse(current['precipMM']?.toString() ?? '')?.toDouble() ??
            0.0,
        'condition': description ?? '',
        'sunrise': astronomy['sunrise']?.toString() ?? '',
        'sunset': astronomy['sunset']?.toString() ?? '',
        'localTime': current['localObsDateTime']?.toString() ?? '',
        'fetchedAtEpochMs': DateTime.now().millisecondsSinceEpoch,
      };
      _companionLightingCache = profile;
      _companionLightingCacheCity = city;
      _companionLightingCacheAt = DateTime.now();
      return Map<String, dynamic>.from(profile);
    } catch (error) {
      if (kDebugMode) {
        AppLogger.debug('Auto', 'Companion lighting weather failed: $error');
      }
      return null;
    }
  }

  static Future<String> getWeather([String? cityParam]) async {
    final effectiveCity = cityParam?.trim().isNotEmpty == true
        ? cityParam!
        : _cityOverride.trim().isNotEmpty
        ? _cityOverride
        : '';

    // Try GPS first
    Position? position;
    try {
      position = await _getCurrentPosition();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'WeatherService GPS error: $e');
    }

    // Try OpenWeatherMap with a runtime user key if one is configured.
    final apiKey = await AppConfig().readSecret('OPENWEATHER_API_KEY');
    if (apiKey.isNotEmpty) {
      if (position != null) {
        final byCoords = await _fetchByCoords(
          position.latitude,
          position.longitude,
          apiKey,
        );
        if (byCoords != null) return byCoords;
      }
      if (effectiveCity.isNotEmpty) {
        final byCity = await _fetchByCity(effectiveCity, apiKey);
        if (byCity != null) return byCity;
      }
    }

    // Fall back to wttr.in (free, no key needed)
    if (position != null) {
      final wttrByCoords = await _fetchWttr(
        '${position.latitude},${position.longitude}',
      );
      if (wttrByCoords != null) return wttrByCoords;
    }

    if (effectiveCity.isNotEmpty) {
      final wttrByCity = await _fetchWttr(effectiveCity);
      if (wttrByCity != null) return wttrByCity;
    }

    // Try auto IP-based as last resort
    final wttrAuto = await _fetchWttr('');
    if (wttrAuto != null) return wttrAuto;

    return 'Weather unavailable right now. Enable GPS or set a city in settings.';
  }

  static Future<Position?> _getCurrentPosition() async {
    // AB54: fast-path out when permanently denied — no re-request loops.
    if (_locationPermanentlyDenied) return null;
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    var permission = await Geolocator.checkPermission();
    // AB54: permanently denied → latch and return. Re-requesting can never
    // succeed; the user must flip it in system settings.
    if (permission == LocationPermission.deniedForever) {
      _locationPermanentlyDenied = true;
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          'WeatherService location permanently denied — will not re-request',
        );
      }
      return null;
    }
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) {
        _locationPermanentlyDenied = true;
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            'WeatherService location permanently denied — will not re-request',
          );
        }
        return null;
      }
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
  }

  static Future<String?> _fetchByCoords(
    double lat,
    double lon,
    String apiKey,
  ) async {
    try {
      final units = _unit == 'F' ? 'imperial' : 'metric';
      final uri = Uri.parse(
        '$_baseUrl?lat=$lat&lon=$lon&appid=$apiKey&units=$units&lang=en',
      );
      final res = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          return _parseOpenWeather(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'WeatherService coord fetch error: $e');
    }
    return null;
  }

  static Future<String?> _fetchByCity(String city, String apiKey) async {
    try {
      final units = _unit == 'F' ? 'imperial' : 'metric';
      final uri = Uri.parse(
        '$_baseUrl?q=${Uri.encodeQueryComponent(city)}&appid=$apiKey&units=$units&lang=en',
      );
      final res = await secureHttpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          return _parseOpenWeather(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'WeatherService city fetch error: $e');
    }
    return null;
  }

  static Future<String?> _fetchWttr(String location) async {
    try {
      final unitParam = _unit == 'F' ? '?format=j1&uF' : '?format=j1';
      final encodedLoc = location.isEmpty ? '' : Uri.encodeFull(location);
      final loc = location.isEmpty ? '/' : '/$encodedLoc';
      final uri = Uri.parse('$_wttrBaseUrl$loc$unitParam');
      final res = await secureHttpClient
          .get(uri, headers: const {'User-Agent': 'O2Waifu/1.0'})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          return _parseWttr(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'WeatherService wttr fetch error: $e');
    }
    return null;
  }

  static String _parseOpenWeather(Map<String, dynamic> data) {
    final unit = _unit;
    final name = data['name']?.toString() ?? 'Your Location';
    final mainRaw = data['main'];
    final main = mainRaw is Map
        ? Map<String, dynamic>.from(mainRaw)
        : const <String, dynamic>{};
    final weatherList = data['weather'] as List?;
    final weather =
        (weatherList != null &&
            weatherList.isNotEmpty &&
            weatherList.first is Map)
        ? Map<String, dynamic>.from(weatherList.first as Map)
        : const <String, dynamic>{};
    final temp = (main['temp'] as num?)?.toStringAsFixed(1) ?? '?';
    final feels = (main['feels_like'] as num?)?.toStringAsFixed(1) ?? '?';
    final humidity = main['humidity']?.toString() ?? '?';
    final desc = weather['description']?.toString() ?? 'unknown';
    final wind = (data['wind'] as Map?)?['speed']?.toString() ?? '?';
    final windUnit = unit == 'F' ? 'mph' : 'm/s';
    return '$name: $desc, $temp °$unit (feels $feels °$unit), humidity $humidity%, wind $wind $windUnit.';
  }

  /// Fetches structured 3-day forecast from wttr.in
  static Future<List<Map<String, dynamic>>> getForecast([
    String? cityParam,
  ]) async {
    final effectiveCity = cityParam?.trim().isNotEmpty == true
        ? cityParam!
        : _cityOverride.trim().isNotEmpty
        ? _cityOverride
        : '';

    String location = effectiveCity;
    if (location.isEmpty) {
      try {
        final pos = await _getCurrentPosition();
        if (pos != null) {
          location = '${pos.latitude},${pos.longitude}';
        }
      } catch (e, st) {
        AppLogger.warn('WeatherService', 'Caught: $e', e, st);
      }
    }

    try {
      final encodedLoc = location.isEmpty ? '' : Uri.encodeFull(location);
      final loc = location.isEmpty ? '/' : '/$encodedLoc';
      final uri = Uri.parse('$_wttrBaseUrl$loc?format=j1');
      final res = await secureHttpClient
          .get(uri, headers: const {'User-Agent': 'O2Waifu/1.0'})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is! Map) return [];
        final data = Map<String, dynamic>.from(decoded);
        final forecast = (data['weather'] as List?) ?? [];
        return forecast.take(5).map<Map<String, dynamic>>((day) {
          if (day is! Map) return <String, dynamic>{};
          final hourly = (day['hourly'] as List?) ?? [];
          final midDayRaw = hourly.length > 3
              ? hourly[3]
              : (hourly.isNotEmpty ? hourly.last : null);
          final midDay = midDayRaw is Map
              ? Map<String, dynamic>.from(midDayRaw)
              : <String, dynamic>{};
          final weatherCodeList = midDay['weatherCode'] as List?;
          final weatherCodeMap =
              (weatherCodeList != null &&
                  weatherCodeList.isNotEmpty &&
                  weatherCodeList.first is Map)
              ? Map<String, dynamic>.from(weatherCodeList.first as Map)
              : null;
          final weatherCode = weatherCodeMap?['value']?.toString() ?? '';

          final weatherDescList = midDay['weatherDesc'] as List?;
          final weatherDescMap =
              (weatherDescList != null &&
                  weatherDescList.isNotEmpty &&
                  weatherDescList.first is Map)
              ? Map<String, dynamic>.from(weatherDescList.first as Map)
              : null;
          final desc = weatherDescMap?['value']?.toString() ?? 'Clear';
          final maxTemp = day['maxtempC']?.toString() ?? '25';
          final minTemp = day['mintempC']?.toString() ?? '15';
          final dateStr = day['date']?.toString() ?? '';
          return {
            'date': dateStr,
            'highTemp': int.tryParse(maxTemp) ?? 25,
            'lowTemp': int.tryParse(minTemp) ?? 15,
            'condition': desc,
            'iconCode': _wttrEmoji(weatherCode, desc),
          };
        }).toList();
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'WeatherService forecast error: $e');
    }
    return [];
  }

  static String _wttrEmoji(String code, String desc) {
    final c = code.isEmpty ? desc.toLowerCase() : code;
    if (c.contains('113') || c.contains('sunny') || c.contains('clear'))
      return '☀️';
    if (c.contains('116') || c.contains('partly')) return '⛅';
    if (c.contains('119') || c.contains('cloudy') || c.contains('overcast'))
      return '☁️';
    if (c.contains('185') ||
        c.contains('296') ||
        c.contains('rain') ||
        c.contains('drizzle'))
      return '🌧️';
    if (c.contains('200') || c.contains('thunder') || c.contains('storm'))
      return '⛈️';
    if (c.contains('179') || c.contains('snow') || c.contains('sleet'))
      return '🌨️';
    if (c.contains('143') ||
        c.contains('fog') ||
        c.contains('mist') ||
        c.contains('haze'))
      return '🌫️';
    return '☀️';
  }

  static String _parseWttr(Map<String, dynamic> data) {
    final unit = _unit;
    final currentList = data['current_condition'] as List?;
    final current =
        (currentList != null &&
            currentList.isNotEmpty &&
            currentList.first is Map)
        ? Map<String, dynamic>.from(currentList.first as Map)
        : const <String, dynamic>{};
    final nearestList = data['nearest_area'] as List?;
    final nearestArea =
        (nearestList != null &&
            nearestList.isNotEmpty &&
            nearestList.first is Map)
        ? Map<String, dynamic>.from(nearestList.first as Map)
        : const <String, dynamic>{};
    final areaNameList = nearestArea['areaName'] as List?;
    final areaNameMap =
        (areaNameList != null &&
            areaNameList.isNotEmpty &&
            areaNameList.first is Map)
        ? Map<String, dynamic>.from(areaNameList.first as Map)
        : null;
    final areaName = areaNameMap?['value']?.toString() ?? 'Your Location';

    final weatherDescList = current['weatherDesc'] as List?;
    final weatherDescMap =
        (weatherDescList != null &&
            weatherDescList.isNotEmpty &&
            weatherDescList.first is Map)
        ? Map<String, dynamic>.from(weatherDescList.first as Map)
        : null;
    final weather = weatherDescMap?['value']?.toString() ?? 'unknown';
    final temp = unit == 'F'
        ? current['temp_F']?.toString() ?? '?'
        : current['temp_C']?.toString() ?? '?';
    final feels = unit == 'F'
        ? current['FeelsLikeF']?.toString() ?? '?'
        : current['FeelsLikeC']?.toString() ?? '?';
    final humidity = current['humidity']?.toString() ?? '?';
    final wind = unit == 'F'
        ? current['windspeedMiles']?.toString() ?? '?'
        : current['windspeedKmph']?.toString() ?? '?';
    final windUnit = unit == 'F' ? 'mph' : 'km/h';
    return '$areaName: $weather, $temp °$unit (feels $feels °$unit), humidity $humidity%, wind $wind $windUnit.';
  }
}

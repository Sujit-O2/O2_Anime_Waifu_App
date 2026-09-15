import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

class WeatherService {
  static const String _baseUrl =
      'https://api.openweathermap.org/data/2.5/weather';
  static const String _wttrBaseUrl = 'https://wttr.in';

  static String get _apiKey => dotenv.env['OPENWEATHER_API_KEY'] ?? '';

  static bool get isConfigured => true; // wttr.in works without any key

  static String _cityOverride = '';
  static String _unit = 'C';

  static http.Client get _client {
    if (Platform.isLinux) {
      final ioClient = HttpClient()
        ..badCertificateCallback = (cert, host, port) => true;
      return IOClient(ioClient);
    }
    return http.Client();
  }

  static void configure({String? city, String? unit}) {
    if (city != null) _cityOverride = city;
    if (unit != null) _unit = unit;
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
      if (kDebugMode) debugPrint('WeatherService GPS error: $e');
    }

    // Try OpenWeatherMap if key exists
    if (_apiKey.isNotEmpty) {
      if (position != null) {
        final byCoords = await _fetchByCoords(
          position.latitude,
          position.longitude,
        );
        if (byCoords != null) return byCoords;
      }
      if (effectiveCity.isNotEmpty) {
        final byCity = await _fetchByCity(effectiveCity);
        if (byCity != null) return byCity;
      }
    }

    // Fall back to wttr.in (free, no key needed)
    if (position != null) {
      final wttrByCoords =
          await _fetchWttr('${position.latitude},${position.longitude}');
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
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
  }

  static Future<String?> _fetchByCoords(double lat, double lon) async {
    try {
      final units = _unit == 'F' ? 'imperial' : 'metric';
      final uri = Uri.parse(
        '$_baseUrl?lat=$lat&lon=$lon&appid=$_apiKey&units=$units&lang=en',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return _parseOpenWeather(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('WeatherService coord fetch error: $e');
    }
    return null;
  }

  static Future<String?> _fetchByCity(String city) async {
    try {
      final units = _unit == 'F' ? 'imperial' : 'metric';
      final uri = Uri.parse(
        '$_baseUrl?q=${Uri.encodeQueryComponent(city)}&appid=$_apiKey&units=$units&lang=en',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return _parseOpenWeather(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('WeatherService city fetch error: $e');
    }
    return null;
  }

  static Future<String?> _fetchWttr(String location) async {
    try {
      final unitParam = _unit == 'F' ? '?format=j1&uF' : '?format=j1';
      final encodedLoc = location.isEmpty ? '' : Uri.encodeFull(location);
      final loc = location.isEmpty ? '/' : '/$encodedLoc';
      final uri = Uri.parse('$_wttrBaseUrl$loc$unitParam');
      final res = await _client.get(
        uri,
        headers: const {'User-Agent': 'O2Waifu/1.0'},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return _parseWttr(jsonDecode(res.body) as Map<String, dynamic>);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('WeatherService wttr fetch error: $e');
    }
    return null;
  }

  static String _parseOpenWeather(Map<String, dynamic> data) {
    final unit = _unit;
    final name = data['name']?.toString() ?? 'Your Location';
    final main = data['main'] as Map<String, dynamic>? ?? const {};
    final weatherList = data['weather'] as List?;
    final weather = (weatherList != null && weatherList.isNotEmpty)
        ? weatherList.first as Map<String, dynamic>
        : const {};
    final temp = (main['temp'] as num?)?.toStringAsFixed(1) ?? '?';
    final feels = (main['feels_like'] as num?)?.toStringAsFixed(1) ?? '?';
    final humidity = main['humidity']?.toString() ?? '?';
    final desc = weather['description']?.toString() ?? 'unknown';
    final wind = (data['wind'] as Map?)?['speed']?.toString() ?? '?';
    final windUnit = unit == 'F' ? 'mph' : 'm/s';
    return '$name: $desc, $temp °$unit (feels $feels °$unit), humidity $humidity%, wind $wind $windUnit.';
  }

  /// Fetches structured 3-day forecast from wttr.in
  static Future<List<Map<String, dynamic>>> getForecast([String? cityParam]) async {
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
      } catch (_) {}
    }

    try {
      final encodedLoc = location.isEmpty ? '' : Uri.encodeFull(location);
      final loc = location.isEmpty ? '/' : '/$encodedLoc';
      final uri = Uri.parse('$_wttrBaseUrl$loc?format=j1');
      final res = await _client.get(
        uri,
        headers: const {'User-Agent': 'O2Waifu/1.0'},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final forecast = (data['weather'] as List?) ?? [];
        return forecast.take(5).map<Map<String, dynamic>>((day) {
          final hourly = (day['hourly'] as List?) ?? [];
          final midDay = hourly.length > 3 ? hourly[3] : (hourly.isNotEmpty ? hourly.last : null) as Map<String, dynamic>? ?? {};
          final weatherCode = ((midDay['weatherCode'] as List?)?.first as Map<String, dynamic>?)?['value']?.toString() ?? '';
          final desc = ((midDay['weatherDesc'] as List?)?.first as Map<String, dynamic>?)?['value']?.toString() ?? 'Clear';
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
      if (kDebugMode) debugPrint('WeatherService forecast error: $e');
    }
    return [];
  }

  static String _wttrEmoji(String code, String desc) {
    final c = code.isEmpty ? desc.toLowerCase() : code;
    if (c.contains('113') || c.contains('sunny') || c.contains('clear')) return '☀️';
    if (c.contains('116') || c.contains('partly')) return '⛅';
    if (c.contains('119') || c.contains('cloudy') || c.contains('overcast')) return '☁️';
    if (c.contains('185') || c.contains('296') || c.contains('rain') || c.contains('drizzle')) return '🌧️';
    if (c.contains('200') || c.contains('thunder') || c.contains('storm')) return '⛈️';
    if (c.contains('179') || c.contains('snow') || c.contains('sleet')) return '🌨️';
    if (c.contains('143') || c.contains('fog') || c.contains('mist') || c.contains('haze')) return '🌫️';
    return '☀️';
  }

  static String _parseWttr(Map<String, dynamic> data) {
    final unit = _unit;
    final currentList = data['current_condition'] as List?;
    final current = (currentList != null && currentList.isNotEmpty)
        ? currentList.first as Map<String, dynamic>
        : const {};
    final nearestArea =
        (data['nearest_area'] as List?)?.first as Map<String, dynamic>? ??
            const {};
    final areaName = ((nearestArea['areaName'] as List?)?.first
                as Map<String, dynamic>?)?['value']
            ?.toString() ??
        'Your Location';
    final weather = ((current['weatherDesc'] as List?)?.first
                as Map<String, dynamic>?)?['value']
            ?.toString() ??
        'unknown';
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



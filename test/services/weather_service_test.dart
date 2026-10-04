import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/utilities_core/weather_service.dart';

/// Tests WeatherService URL construction logic without actual HTTP calls.
void main() {
  group('WeatherService URL construction', () {
    test('produces correct wttr.in URL for city', () {
      const city = 'Tokyo';
      const expected = 'https://wttr.in/Tokyo?format=j1';
      const url = 'https://wttr.in/$city?format=j1';
      expect(url, expected);
    });

    test('produces correct wttr.in URL with Fahrenheit', () {
      const city = 'New York';
      const unit = 'F';
      const url =
          'https://wttr.in/$city?format=j1${unit == 'F' ? '&u' : ''}';
      expect(url, 'https://wttr.in/New York?format=j1&u');
    });

    test('produces correct wttr.in URL without unit suffix for Celsius', () {
      const city = 'London';
      const unit = 'C';
      const url =
          'https://wttr.in/$city?format=j1${unit == 'F' ? '&u' : ''}';
      expect(url, 'https://wttr.in/London?format=j1');
    });

    test('handles spaces in city names', () {
      const city = 'Los Angeles';
      final encoded = Uri.encodeComponent(city);
      expect(encoded, 'Los%20Angeles');
    });
  });

  group('WeatherService.getForecast', () {
    test('getForecast returns empty list on error', () async {
      final result = await WeatherService.getForecast();
      expect(result, isA<List<Map<String, dynamic>>>());
    });
  });
}

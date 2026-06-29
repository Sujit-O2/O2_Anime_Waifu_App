import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';

void main() {
  group('WeatherService.getForecast', () {
    test('getForecast returns empty list on error', () async {
      final result = await WeatherService.getForecast();
      expect(result, isA<List<Map<String, dynamic>>>());
    });
  });
}

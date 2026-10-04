import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/services/widget_refresh_coordinator.dart';

class _StubConfig extends AppConfig {
  _StubConfig(this.endpoint);

  final String endpoint;

  @override
  String get openWeatherBaseUrl => endpoint;
}

void main() {
  group('WidgetRefreshCoordinator.resolveWeatherBaseUrl', () {
    test('uses the configured endpoint when it carries a value', () {
      expect(
        WidgetRefreshCoordinator.resolveWeatherBaseUrl(
          _StubConfig('https://weather.example.test/v1/now'),
        ),
        'https://weather.example.test/v1/now',
      );
    });

    test('falls back to the OpenWeather default when none is configured', () {
      // Regression: the fallback used to be `config.openWeatherBaseUrl ?? default`,
      // and the getter is non-nullable, so the fallback could never run and a
      // blank configured endpoint became the request host.
      expect(
        WidgetRefreshCoordinator.resolveWeatherBaseUrl(_StubConfig('')),
        defaultOpenWeatherBaseUrl,
      );
      expect(
        WidgetRefreshCoordinator.resolveWeatherBaseUrl(_StubConfig('   ')),
        defaultOpenWeatherBaseUrl,
      );
    });

    test('trims surrounding whitespace off a configured endpoint', () {
      expect(
        WidgetRefreshCoordinator.resolveWeatherBaseUrl(
          _StubConfig('  https://weather.example.test/v1/now\n'),
        ),
        'https://weather.example.test/v1/now',
      );
    });

    test('the shipped AppConfig default is the documented OpenWeather host', () {
      expect(AppConfig().openWeatherBaseUrl, defaultOpenWeatherBaseUrl);
    });
  });
}
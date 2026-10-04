import 'package:anime_waifu/core/constants.dart' show PrefsCache;
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unit tests for [SettingsProvider.toggleAdultMode].
///
/// Verifies the toggle flips [SettingsProvider.adultModeEnabled] and
/// persists the value under the 'adult_mode_enabled' key.
void main() {
  group('SettingsProvider.toggleAdultMode', () {
    setUp(() async {
      PrefsCache.reset();
      SharedPreferences.setMockInitialValues({});
      await PrefsCache.ensureInitialized();
    });

    tearDown(() {
      PrefsCache.reset();
    });

    test('initial adultModeEnabled is false', () {
      final provider = SettingsProvider();
      expect(provider.adultModeEnabled, isFalse);
      provider.dispose();
    });

    test('toggle flips false -> true and persists true', () async {
      final provider = SettingsProvider();
      expect(provider.adultModeEnabled, isFalse);

      await provider.toggleAdultMode();

      expect(provider.adultModeEnabled, isTrue);
      expect(
        PrefsCache.instance.getBool('adult_mode_enabled'),
        isTrue,
      );
      provider.dispose();
    });

    test('toggle twice flips back to false and persists false', () async {
      final provider = SettingsProvider();

      await provider.toggleAdultMode();
      expect(provider.adultModeEnabled, isTrue);
      expect(
        PrefsCache.instance.getBool('adult_mode_enabled'),
        isTrue,
      );

      await provider.toggleAdultMode();
      expect(provider.adultModeEnabled, isFalse);
      expect(
        PrefsCache.instance.getBool('adult_mode_enabled'),
        isFalse,
      );
      provider.dispose();
    });

    test('toggle notifies listeners', () async {
      final provider = SettingsProvider();
      var notified = false;
      provider.addListener(() => notified = true);

      await provider.toggleAdultMode();

      expect(notified, isTrue);
      provider.dispose();
    });

    test('persisted value is loaded by loadNewSettings', () async {
      final provider = SettingsProvider();

      await provider.toggleAdultMode();
      expect(
        PrefsCache.instance.getBool('adult_mode_enabled'),
        isTrue,
      );

      final fresh = SettingsProvider();
      await fresh.loadNewSettings();
      expect(fresh.adultModeEnabled, isTrue);

      provider.dispose();
      fresh.dispose();
    });
  });
}

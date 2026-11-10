// FEAT-SEC-002 — unit tests for PrivacyModePolicy / PrivacyModeService
// toggle persistence and the network gate.
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PrefsCache.reset();
    // Never touch Firebase from unit tests.
    PrivacyModeService.instance.crashlyticsOverride = (_) async {};
  });
  tearDown(() {
    PrefsCache.reset();
    PrivacyModeService.instance.crashlyticsOverride = null;
  });

  group('PrivacyModePolicy', () {
    test('network gate is the inverse of the toggle', () {
      expect(PrivacyModePolicy.shouldUseNetwork(enabled: false), isTrue);
      expect(PrivacyModePolicy.shouldUseNetwork(enabled: true), isFalse);
    });

    test('crashlytics collects only when off and consent holds', () {
      expect(
        PrivacyModePolicy.shouldCollectCrashlytics(
            enabled: false, consentGiven: true),
        isTrue,
      );
      expect(
        PrivacyModePolicy.shouldCollectCrashlytics(
            enabled: false, consentGiven: false),
        isFalse,
      );
      expect(
        PrivacyModePolicy.shouldCollectCrashlytics(
            enabled: true, consentGiven: true),
        isFalse,
      );
    });
  });

  group('PrivacyModeService', () {
    test('defaults to off and allows network', () {
      expect(PrivacyModeService.instance.isEnabled, isFalse);
      expect(PrivacyModeService.instance.shouldUseNetwork(), isTrue);
    });

    test('setEnabled persists and flips the network gate', () async {
      final svc = PrivacyModeService.instance;
      await svc.setEnabled(true);
      expect(svc.isEnabled, isTrue);
      expect(svc.shouldUseNetwork(), isFalse);
      expect(PrefsCache.getBool(PrefsKeys.zeroTelemetryMode), isTrue);

      await svc.setEnabled(false);
      expect(svc.isEnabled, isFalse);
      expect(svc.shouldUseNetwork(), isTrue);
      expect(PrefsCache.getBool(PrefsKeys.zeroTelemetryMode), isFalse);
    });

    test('persisted value survives a PrefsCache reset + re-init', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();
      await PrivacyModeService.instance.setEnabled(true);

      // Simulate a cold restart: drop the in-memory cache, reload from disk.
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();
      expect(PrivacyModeService.instance.isEnabled, isTrue);
      expect(PrivacyModeService.instance.shouldUseNetwork(), isFalse);
    });

    test('setEnabled notifies listeners', () async {
      var notifications = 0;
      void listener() => notifications++;
      final svc = PrivacyModeService.instance;
      svc.addListener(listener);
      addTearDown(() => svc.removeListener(listener));

      await svc.setEnabled(true);
      await svc.setEnabled(false);
      expect(notifications, 2);
    });
  });
}

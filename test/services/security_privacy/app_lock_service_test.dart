// FEAT-SEC-004 — pure-logic tests for AppLockPolicy/AppLockService.
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/security_privacy/app_lock_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PrefsCache.reset();
    AppLockService.instance.authenticatorOverride = null;
  });
  tearDown(() {
    PrefsCache.reset();
    AppLockService.instance.authenticatorOverride = null;
  });

  group('AppLockPolicy', () {
    test('locks on pause only when enabled and authenticated', () {
      expect(
          AppLockPolicy.shouldLockOnPause(enabled: true, authenticated: true),
          isTrue);
      expect(
          AppLockPolicy.shouldLockOnPause(enabled: true, authenticated: false),
          isFalse);
      expect(
          AppLockPolicy.shouldLockOnPause(enabled: false, authenticated: true),
          isFalse);
    });

    test('challenges on resume only when enabled and not authenticated', () {
      expect(
          AppLockPolicy.shouldChallengeOnResume(
              enabled: true, authenticated: false),
          isTrue);
      expect(
          AppLockPolicy.shouldChallengeOnResume(
              enabled: true, authenticated: true),
          isFalse);
      expect(
          AppLockPolicy.shouldChallengeOnResume(
              enabled: false, authenticated: false),
          isFalse);
    });

    test('pin hashing is deterministic and verifies', () {
      final hash = AppLockPolicy.hashPin('1234');
      expect(hash, AppLockPolicy.hashPin('1234'));
      expect(hash, isNot(AppLockPolicy.hashPin('5678')));
      expect(AppLockPolicy.verifyPin(pin: '1234', storedHash: hash), isTrue);
      expect(AppLockPolicy.verifyPin(pin: '0000', storedHash: hash), isFalse);
      expect(AppLockPolicy.verifyPin(pin: '', storedHash: hash), isFalse);
      expect(AppLockPolicy.verifyPin(pin: '1234', storedHash: ''), isFalse);
    });
  });

  group('AppLockService', () {
    test('enable requires successful biometric, persists state', () async {
      AppLockService.instance.authenticatorOverride =
          ({required String localizedReason}) async => true;
      expect(await AppLockService.instance.enableWithBiometrics(), isTrue);
      expect(AppLockService.instance.isEnabled, isTrue);
      expect(AppLockService.instance.isLocked, isTrue);
    });

    test('failed biometric does not enable', () async {
      AppLockService.instance.authenticatorOverride =
          ({required String localizedReason}) async => false;
      expect(await AppLockService.instance.enableWithBiometrics(), isFalse);
      expect(AppLockService.instance.isEnabled, isFalse);
    });

    test('disable clears enabled + locked', () async {
      await AppLockService.instance.setEnabled(true);
      await AppLockService.instance.markLocked();
      await AppLockService.instance.disable();
      expect(AppLockService.instance.isEnabled, isFalse);
      expect(AppLockService.instance.isLocked, isFalse);
    });

    test('pin round-trip unlocks', () async {
      await AppLockService.instance.setPin('9999');
      await AppLockService.instance.markLocked();
      expect(await AppLockService.instance.verifyPin('1111'), isFalse);
      expect(AppLockService.instance.isLocked, isTrue);
      expect(await AppLockService.instance.verifyPin('9999'), isTrue);
      expect(AppLockService.instance.isLocked, isFalse);
    });

    test('lifecycle: pause locks, resume challenges when enabled', () async {
      final svc = AppLockService.instance;
      await svc.setEnabled(true);
      await svc.markUnlocked();
      await svc.handleAppLifecycleState(AppLifecycleState.paused);
      expect(svc.isLocked, isTrue);
      expect(
          await svc.handleAppLifecycleState(AppLifecycleState.resumed), isTrue);
      await svc.disable();
      expect(
          await svc.handleAppLifecycleState(AppLifecycleState.resumed), isFalse);
    });
  });
}

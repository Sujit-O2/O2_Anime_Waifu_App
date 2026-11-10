import 'package:anime_waifu/screens/utilities/app_vault_page.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('vaultUnlockPolicy', () {
    test('unlocks only when authenticated and device-supported', () {
      expect(
        vaultUnlockPolicy(authenticated: true, deviceSupported: true),
        isTrue,
      );
      expect(
        vaultUnlockPolicy(authenticated: false, deviceSupported: true),
        isFalse,
      );
      expect(
        vaultUnlockPolicy(authenticated: true, deviceSupported: false),
        isFalse,
        reason: 'vault must fail closed on unsupported devices',
      );
      expect(
        vaultUnlockPolicy(authenticated: false, deviceSupported: false),
        isFalse,
      );
    });
  });

  group('sortVaultApps / isVaultable', () {
    test('sorts case-insensitively and does not mutate the input', () {
      final apps = [
        const AppInfo(packageName: 'b.app', appName: 'beta'),
        const AppInfo(packageName: 'a.app', appName: 'Alpha'),
        const AppInfo(packageName: 'c.app', appName: 'charlie'),
      ];
      final sorted = sortVaultApps(apps);
      expect(
        sorted.map((a) => a.appName),
        ['Alpha', 'beta', 'charlie'],
      );
      expect(apps.first.appName, 'beta');
    });

    test('apps without a package name are not vaultable', () {
      expect(isVaultable(const AppInfo(appName: 'NoPkg')), isFalse);
      expect(isVaultable(const AppInfo(packageName: '', appName: 'Empty')), isFalse);
      expect(isVaultable(const AppInfo(packageName: 'x.app', appName: 'X')), isTrue);
    });
  });
}

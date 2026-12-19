import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('native persona surfaces', () {
    late String manifest;
    late String profiles;
    late String widgetSupport;
    late String notificationEnhancer;

    setUpAll(() {
      manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      profiles = File(
        'android/app/src/main/kotlin/com/example/anime_waifu/NativeWaifuProfile.kt',
      ).readAsStringSync();
      widgetSupport = File(
        'android/app/src/main/kotlin/com/example/anime_waifu/WidgetSupport.kt',
      ).readAsStringSync();
      notificationEnhancer = File(
        'android/app/src/main/kotlin/com/example/anime_waifu/NotificationEnhancer.kt',
      ).readAsStringSync();
    });

    test('all built-ins have a launcher alias', () {
      for (final alias in <String>[
        '.IconZeroTwo',
        '.IconRem',
        '.IconCelty',
        '.IconMikasa',
      ]) {
        expect(manifest, contains('android:name="$alias"'));
      }
      expect(
        RegExp(r'<activity-alias').allMatches(manifest).length,
        greaterThanOrEqualTo(4),
      );
    });

    test('native profile catalog uses canonical ids and WebP avatars', () {
      for (final id in <String>['zero_two', 'rem', 'celty', 'mikasa']) {
        expect(profiles, contains('"$id"'));
      }
      expect(profiles, contains('"zero-2"'));
      expect(profiles, contains('"zerotwo"'));
      expect(profiles, contains('avatar.webp'));
      expect(profiles, isNot(contains('avatar.jpg')));
    });

    test('widget artwork follows the current persona', () {
      expect(widgetSupport, contains('NativeWaifuProfiles.current(context)'));
      expect(widgetSupport, contains('profile.avatarAsset'));
      expect(widgetSupport, isNot(contains('zero_two/avatar.jpg')));
    });

    test('notification icon follows the current persona', () {
      expect(
        notificationEnhancer,
        contains('NativeWaifuProfiles.current(context)'),
      );
      expect(notificationEnhancer, contains('profile.launcherIcon'));
      expect(notificationEnhancer, contains('personaIcon(context)'));
    });
  });
}

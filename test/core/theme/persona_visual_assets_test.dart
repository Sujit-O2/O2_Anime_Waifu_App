import 'dart:io';

import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('persona visual assets', () {
    test('every built-in persona visual path resolves to a bundled file', () {
      for (final profile in WaifuProfiles.all) {
        final paths = <String>[
          profile.avatar,
          profile.outfit,
          ...profile.backgrounds,
          profile.greetingGif,
          profile.sleepGif,
          profile.notificationGif,
          profile.sidebarTop,
          profile.sidebarBg,
          profile.debugGif,
          profile.appIcon,
        ];
        for (final path in paths) {
          expect(
            File(path).existsSync(),
            isTrue,
            reason: '$path is missing for ${profile.id}',
          );
          expect(
            path.endsWith('.webp'),
            isTrue,
            reason: '$path should be a bundled WebP for ${profile.id}',
          );
        }
      }
    });

    test('native profile paths match bundled WebP avatars', () {
      final source = File(
        'android/app/src/main/kotlin/com/example/anime_waifu/NativeWaifuProfile.kt',
      ).readAsStringSync();
      expect(source, contains('avatar.webp'));
      expect(source, isNot(contains('avatar.jpg')));
    });

    test('custom personas keep their avatar without replacing visual skin', () {
      const custom = CustomPersona(
        id: 'custom_visual_check',
        name: 'Custom',
        gender: 'other',
        relationship: 'companion',
        traits: <String>['kind'],
        avatarPath: '/tmp/personas/custom_visual_check.png',
      );
      final visual = WaifuProfileApplier.resolveVisualIdentity(custom);
      expect(visual.id, WaifuProfiles.zeroTwo.id);
      expect(custom.avatarPath, endsWith('.png'));
    });

    test('notification copy covers all built-in personas and custom fallback',
        () {
      for (final profile in WaifuProfiles.all) {
        final checkIn = SmartNotificationService.getDailyCheckInMessage(
          profile.personaKey,
        );
        final streak = SmartNotificationService.getStreakReminderMessage(
          profile.personaKey,
        );
        expect(checkIn, isNotEmpty);
        expect(streak, isNotEmpty);
      }
      expect(
        SmartNotificationService.getDailyCheckInMessage('unknown_custom'),
        isNot(contains('darling')),
      );
      expect(
        SmartNotificationService.getStreakReminderMessage('unknown_custom'),
        isNot(contains('darling')),
      );
    });
  });
}

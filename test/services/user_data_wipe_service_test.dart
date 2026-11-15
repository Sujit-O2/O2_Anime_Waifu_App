// T1 / DATA-007 — logging out must not send the user back through onboarding,
// and must not leak the previous account's data to the next one.
import 'package:anime_waifu/services/database_storage/user_data_wipe_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Keys that must be wiped because they belong to the *account*, not the
/// device. Anything added to [UserDataWipeService.deviceScopedKeys] that shows
/// up here breaks ACCNT-003 (one account seeing another's data).
const Map<String, Object> _accountScopedData = <String, Object>{
  'user_profile_name': 'Aoi',
  'user_profile_gender': 'female',
  'user_profile_dob': '2000-01-01T00:00:00.000',
  'user_profile_location': 'Tokyo',
  'user_profile_email': 'aoi@example.com',
  'user_profile_bio': 'secret bio',
  'user_profile_avatar': 'https://example.com/a.png',
  'profile_cache_v1': '{"name":"Aoi"}',
  'affectionPoints': 900,
  'affection.aff-user.affectionPoints': 900,
  'affectionLegacyOwnerUid': 'aff-user',
  'mood_entries': '[{"mood":"happy"}]',
  'custom_personas_list_v1': '["Mine"]',
  'memory_note': 'remember my birthday',
  'chat_draft': 'half written thought',
  'local_chat_cache_v1': '[]',
  'songs_played_count': 7,
  'tarot_draws': 4,
  'night_chats': 3,
  'heart_reactions_given': 12,
  'total_message_count': 421,
  'flutter.total_message_count': 421,
  'last_celebrated_milestone_v1': <String>['100'],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The wipe steps (long-term memory, profiles, blobs) open SQLite. Without a
  // factory the `databaseFactory not initialized` Bad state escapes through
  // LongTermMemoryDb's completer as an unhandled zone error and fails every
  // test — same rationale as offline_first_database_service_test.
  databaseFactory = databaseFactoryFfi;

  Future<void> seed(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(<String, Object>{...values});
  }

  Future<void> logoutWipe() async {
    final result = await UserDataWipeService.instance.wipeOnLogout();
    expect(
      result.failedSteps,
      isNot(contains('prefs')),
      reason: 'the prefs step must survive an environment with no SQLite',
    );
  }

  group('resolvePreservedKeys', () {
    test('unions the caller keys instead of replacing the device flags', () {
      final resolved = UserDataWipeService.resolvePreservedKeys(<String>{
        'my_extra_flag',
      });
      expect(resolved, containsAll(UserDataWipeService.deviceScopedKeys));
      expect(resolved, contains('my_extra_flag'));
    });

    test(
      'a caller cannot remove a device-scoped flag by passing its own set',
      () {
        final resolved = UserDataWipeService.resolvePreservedKeys(<String>{
          'onboarding_completed_v1',
        });
        expect(resolved, containsAll(UserDataWipeService.deviceScopedKeys));
      },
    );

    test('preserves every flag named in the audit (DATA-007)', () {
      expect(
        UserDataWipeService.deviceScopedKeys,
        containsAll(<String>[
          'onboarding_completed_v1',
          'profile_setup_complete',
          'selected_persona_v1',
          'onboarding_tour_page_v1',
          'onboarding_profile_step_v1',
        ]),
      );
    });
  });

  group('wipeOnLogout preservation', () {
    test(
      'device-scoped onboarding flags survive a bare wipeOnLogout()',
      () async {
        await seed(<String, Object>{
          'onboarding_completed_v1': true,
          'onboarding_tour_page_v1': 2,
          'onboarding_profile_step_v1': 4,
          'profile_setup_complete': true,
          'profile_setup_owner_uid': 'uid-a',
          'selected_persona_v1': 'Yandere',
        });

        await logoutWipe();
        final prefs = await SharedPreferences.getInstance();

        expect(prefs.getBool('onboarding_completed_v1'), isTrue);
        expect(prefs.getInt('onboarding_tour_page_v1'), 2);
        expect(prefs.getInt('onboarding_profile_step_v1'), 4);
        expect(prefs.getBool('profile_setup_complete'), isTrue);
        expect(prefs.getString('profile_setup_owner_uid'), 'uid-a');
        expect(prefs.getString('selected_persona_v1'), 'Yandere');
      },
    );

    test('no caller-supplied preserveKeys are needed to keep them', () async {
      await seed(<String, Object>{'onboarding_completed_v1': true});

      await logoutWipe();
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
    });

    test(
      'an absent device flag is not resurrected as null-with-value',
      () async {
        await seed(<String, Object>{'user_profile_name': 'Aoi'});

        await logoutWipe();
        final prefs = await SharedPreferences.getInstance();

        expect(prefs.containsKey('onboarding_completed_v1'), isFalse);
        expect(prefs.getString('user_profile_name'), isNull);
      },
    );

    test('account-scoped data is wiped while device flags survive', () async {
      await seed(<String, Object>{
        ..._accountScopedData,
        'onboarding_completed_v1': true,
        'selected_persona_v1': 'Yandere',
        'profile_setup_complete': true,
        'profile_setup_owner_uid': 'uid-a',
      });

      await logoutWipe();
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
      expect(prefs.getBool('profile_setup_complete'), isTrue);
      expect(prefs.getString('selected_persona_v1'), 'Yandere');

      for (final key in _accountScopedData.keys) {
        expect(
          prefs.get(key),
          isNull,
          reason: '$key is account-scoped and must not survive logout',
        );
      }
    });

    test('caller preserveKeys are additive to the device flags', () async {
      await seed(<String, Object>{
        'onboarding_completed_v1': true,
        'caller_flag': 'keep me',
        'user_profile_name': 'Aoi',
      });

      final result = await UserDataWipeService.instance.wipeOnLogout(
        preserveKeys: <String>{'caller_flag'},
      );
      expect(result.failedSteps, isNot(contains('prefs')));
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getString('caller_flag'), 'keep me');
      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
      expect(prefs.getString('user_profile_name'), isNull);
    });

    test('string-list preserved values round-trip through the wipe', () async {
      await seed(<String, Object>{
        'onboarding_completed_v1': true,
        'caller_list_flag': <String>['a', 'b'],
        'user_profile_name': 'Aoi',
      });

      final result = await UserDataWipeService.instance.wipeOnLogout(
        preserveKeys: <String>{'caller_list_flag'},
      );
      expect(result.failedSteps, isNot(contains('prefs')));
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getStringList('caller_list_flag'), <String>['a', 'b']);
      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
      expect(prefs.getString('user_profile_name'), isNull);
    });

    test('an unlisted list key is still wiped', () async {
      await seed(<String, Object>{
        'mood_entries': <String>['{"mood":"happy"}'],
        'onboarding_completed_v1': true,
      });

      await logoutWipe();
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.get('mood_entries'), isNull);
      expect(prefs.getBool('onboarding_completed_v1'), isTrue);
    });
  });
}

// T2 / APP-005 — profile setup must fail CLOSED.
//
// The previous `isSetupComplete()` called `markSetupComplete()` on every
// Firestore timeout and permission error, so a flaky network silently skipped
// profile setup for good. These tests pin the three-way resolution and, above
// all, the "no evidence ⇒ not complete" rule.
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const flagKey = 'profile_setup_complete';
  const ownerKey = 'profile_setup_owner_uid';

  Future<void> seed(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(<String, Object>{...values});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  }

  group('resolveSetupStatus', () {
    test('no local evidence at all ⇒ incomplete, never complete', () async {
      await seed(<String, Object>{});

      final status = await UserProfileService.instance.resolveSetupStatus();

      expect(status, ProfileSetupStatus.incomplete);
      expect(await UserProfileService.instance.isSetupComplete(), isFalse);
    });

    test('an undeterminable remote check never marks setup complete',
        () async {
      // No Firebase in unit tests, so any remote path is unreachable. The
      // contract under test is that the service refuses to upgrade the
      // unknown/incomplete case into a persisted "complete".
      await seed(<String, Object>{});

      await UserProfileService.instance.resolveSetupStatus();

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(flagKey),
        isNot(true),
        reason: 'the flag must stay unset unless the profile was positively '
            'identified',
      );
      expect(
        await UserProfileService.instance.isSetupComplete(),
        isFalse,
        reason: 'a network failure must not teleport the user past onboarding',
      );
    });

    test('a real local profile resolves to complete without a remote read',
        () async {
      await seed(<String, Object>{'user_profile_name': 'Aoi'});

      expect(
        await UserProfileService.instance.resolveSetupStatus(),
        ProfileSetupStatus.complete,
      );
      expect(await UserProfileService.instance.isSetupComplete(), isTrue);
    });

    test('a whitespace-only name is not a profile', () async {
      await seed(<String, Object>{'user_profile_name': '   '});

      expect(
        await UserProfileService.instance.resolveSetupStatus(),
        ProfileSetupStatus.incomplete,
      );
    });

    test('the setup flag is scoped to the account that earned it', () async {
      await seed(<String, Object>{
        flagKey: true,
        ownerKey: 'uid-a',
        'user_profile_name': '',
      });

      // No signed-in user in unit tests ⇒ uid null ⇒ the owner stamp cannot
      // match, so this account must still be sent through setup.
      expect(
        await UserProfileService.instance.resolveSetupStatus(),
        ProfileSetupStatus.incomplete,
      );
      expect(await UserProfileService.instance.isSetupComplete(), isFalse);
    });

    test('a legacy flag with no owner stamp is trusted once and backfilled',
        () async {
      await seed(<String, Object>{flagKey: true});

      expect(
        await UserProfileService.instance.resolveSetupStatus(),
        ProfileSetupStatus.complete,
        reason: 'upgrading an existing install must not re-run the wizard',
      );
    });

    test('markSetupComplete writes the flag, resetSetupComplete clears both',
        () async {
      await seed(<String, Object>{});
      final svc = UserProfileService.instance;

      await svc.markSetupComplete();
      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(flagKey), isTrue);

      await svc.resetSetupComplete();
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(flagKey), isNull);
      expect(prefs.getString(ownerKey), isNull);
    });

    test('an empty in-memory name never substitutes for a wiped mirror',
        () async {
      await seed(<String, Object>{});
      final svc = UserProfileService.instance;
      // Simulate a leftover in-memory name from a previous session.
      await svc.update(name: 'PreviousUser');

      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.reset();
      await PrefsCache.ensureInitialized();

      expect(
        await svc.resolveSetupStatus(),
        ProfileSetupStatus.incomplete,
        reason: 'a logout-wiped profile must not read as set up for the next '
            'account just because the old name is still in memory',
      );
    });
  });
}

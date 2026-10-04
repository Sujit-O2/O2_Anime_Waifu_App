import 'dart:convert';

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/screens/utilities/reward_system_page.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seed([
  Map<String, Object> values = const <String, Object>{},
]) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

void main() {
  group('RewardClaimLedger', () {
    final DateTime today = DateTime(2026, 10, 4, 19, 5);
    final DateTime tomorrow = DateTime(2026, 10, 5, 9);

    test('nothing is claimed on a fresh install', () async {
      await _seed();

      expect(
        RewardClaimLedger.claimedToday(PrefsCache.instance, today),
        isEmpty,
      );
      expect(
        RewardClaimLedger.isClaimed(PrefsCache.instance, 'warmup', today),
        isFalse,
      );
    });

    test('a boost cannot be claimed twice on the same day', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await RewardClaimLedger.markClaimed(prefs, 'warmup', today);

      expect(RewardClaimLedger.isClaimed(prefs, 'warmup', today), isTrue);
      expect(RewardClaimLedger.isClaimed(prefs, 'warmup', today), isTrue);
      expect(RewardClaimLedger.claimedToday(prefs, today), <String>{'warmup'});
    });

    test('each boost is tracked separately', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await RewardClaimLedger.markClaimed(prefs, 'warmup', today);

      expect(
        RewardClaimLedger.isClaimed(prefs, 'sweet_spot', today),
        isFalse,
        reason: 'claiming one boost must not lock out the others',
      );
    });

    test('yesterdays claims do not block today', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await RewardClaimLedger.markClaimed(prefs, 'warmup', today);

      expect(RewardClaimLedger.isClaimed(prefs, 'warmup', tomorrow), isFalse);
      expect(RewardClaimLedger.claimedToday(prefs, tomorrow), isEmpty);
      // Re-claiming today must not resurrect yesterday's entry either.
      await RewardClaimLedger.markClaimed(prefs, 'devotion', today);
      expect(
        RewardClaimLedger.readClaims(prefs).keys,
        unorderedEquals(<String>['warmup', 'devotion']),
      );
    });

    test('a corrupt ledger reads as nothing claimed', () async {
      await _seed(<String, Object>{RewardClaimLedger.claimsKey: 'not json'});

      expect(
        RewardClaimLedger.claimedToday(PrefsCache.instance, today),
        isEmpty,
      );
      await RewardClaimLedger.markClaimed(PrefsCache.instance, 'warmup', today);
      expect(
        RewardClaimLedger.claimedToday(PrefsCache.instance, today),
        <String>{'warmup'},
        reason: 'the corrupt value is replaced by a valid ledger',
      );
    });

    test('claims are stored as reward id → ISO day', () async {
      await _seed();

      await RewardClaimLedger.markClaimed(PrefsCache.instance, 'warmup', today);

      final stored =
          jsonDecode(
                PrefsCache.instance.getString(RewardClaimLedger.claimsKey)!,
              )
              as Map<String, dynamic>;
      expect(stored, <String, dynamic>{'warmup': StreakService.isoDate(today)});
    });
  });
}

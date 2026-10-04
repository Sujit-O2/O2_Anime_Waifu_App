import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/screens/rituals/daily_challenge_page.dart';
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
  group('DailyChallengeLedger', () {
    final DateTime today = DateTime(2026, 10, 4, 8, 30);

    test('nothing is granted on a fresh install', () async {
      await _seed();

      expect(
        DailyChallengeLedger.alreadyGranted(PrefsCache.instance, today),
        isFalse,
      );
    });

    test('the reward is granted at most once per day', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      expect(DailyChallengeLedger.alreadyGranted(prefs, today), isFalse);
      await DailyChallengeLedger.markGranted(prefs, today);
      expect(DailyChallengeLedger.alreadyGranted(prefs, today), isTrue);
      // A rebuild, a retry or a second tap must not grant again.
      expect(DailyChallengeLedger.alreadyGranted(prefs, today), isTrue);
    });

    test('a new day can be granted again', () async {
      await _seed();
      final prefs = PrefsCache.instance;

      await DailyChallengeLedger.markGranted(prefs, today);

      expect(
        DailyChallengeLedger.alreadyGranted(
          prefs,
          today.add(const Duration(days: 1)),
        ),
        isFalse,
      );
    });

    test('an earlier grant from a previous day does not block today', () async {
      await _seed(<String, Object>{
        DailyChallengeLedger.lastGrantedKey: StreakService.isoDate(
          today.subtract(const Duration(days: 3)),
        ),
      });

      expect(
        DailyChallengeLedger.alreadyGranted(PrefsCache.instance, today),
        isFalse,
      );
    });

    test('the stored value is an ISO date, not a timestamp', () async {
      await _seed();

      await DailyChallengeLedger.markGranted(PrefsCache.instance, today);

      expect(
        PrefsCache.instance.getString(DailyChallengeLedger.lastGrantedKey),
        '2026-10-04',
      );
    });
  });
}

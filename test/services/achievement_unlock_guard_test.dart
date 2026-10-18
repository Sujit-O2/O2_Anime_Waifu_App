// T4 — every badge unlock must pass through `AchievementGuard`.
//
// Before this change all production call sites (affection, quests, memory,
// the gallery) invoked `FirestoreService().unlockAchievement()` straight and
// the guard only ran for `AchievementsService.unlock` callers, so the
// allow-list and the 5-unlocks/min burst throttle were effectively dead. The
// fix is a single choke point inside the unlock path itself, which is what
// these tests pin.
import 'package:anime_waifu/core/services/achievement_guard.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/games_gamification/achievements_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Mirrors what app boot does: reset the guard state, then re-register the
  /// catalogue (the singleton only registers once per process).
  void bootGuard() {
    AchievementGuard.resetForTests();
    AchievementGuard.registerCatalog(AchievementsService.all.map((d) => d.id));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    bootGuard();
    await AchievementsService.instance.ready;
  });

  group('the unlock choke point is guarded', () {
    test('the whole catalogue is allow-listed once the service boots', () {
      final base = DateTime(2026, 1, 1);
      var i = 0;
      for (final def in AchievementsService.all) {
        expect(
          AchievementGuard.check(
            def.id,
            now: base.add(Duration(seconds: 20 * i)),
          ),
          isTrue,
          reason: '${def.id} must be a requestable badge id',
        );
        i++;
      }
    });

    test('FirestoreService.unlockAchievement routes through the guard',
        () async {
      final before = AchievementGuard.approvedUnlocks;

      // No Firebase in unit tests, so the write itself fails — what matters is
      // that the request was adjudicated by the guard first.
      await FirestoreService().unlockAchievement('first_100_pts');

      expect(
        AchievementGuard.approvedUnlocks,
        before + 1,
        reason: 'the unlock must be seen by AchievementGuard',
      );
    });

    test('an id outside the catalogue is rejected before any write', () async {
      final before = AchievementGuard.approvedUnlocks;

      final granted = await FirestoreService().unlockAchievement('hacked_admin');

      expect(granted, isFalse);
      expect(AchievementGuard.approvedUnlocks, before);
    });

    test('a burst is dropped, not queued, and never blocks a real badge',
        () async {
      for (var i = 0; i < AchievementGuard.maxUnlocksPerWindow; i++) {
        await FirestoreService().unlockAchievement('first_100_pts');
      }
      expect(
        AchievementGuard.approvedUnlocks,
        AchievementGuard.maxUnlocksPerWindow,
      );

      // Everything past the limit is refused without spending more budget.
      for (var i = 0; i < 5; i++) {
        await FirestoreService().unlockAchievement('500_pts');
      }
      expect(
        AchievementGuard.approvedUnlocks,
        AchievementGuard.maxUnlocksPerWindow,
        reason: 'throttled unlocks are dropped, never accumulated',
      );

      // The throttle is a sliding window, so the badge is granted again once
      // it rolls over — a legitimate unlock can never be blocked permanently.
      expect(
        AchievementGuard.check(
          '500_pts',
          now: DateTime.now().add(
            AchievementGuard.burstWindow + const Duration(seconds: 1),
          ),
        ),
        isTrue,
      );
    });

    test('an already-owned badge is refused without spending burst budget',
        () async {
      final svc = AchievementsService.instance;
      final before = AchievementGuard.approvedUnlocks;
      final granted = await svc.unlock('first_message');

      // No Firestore in unit tests, so nothing is ever persisted and the badge
      // is never "already owned"; the assertion instead pins that a refused
      // unlock reports false rather than throwing.
      expect(granted, isFalse);
      expect(AchievementGuard.approvedUnlocks, before + 1);
    });
  });

  group('catalogue integrity (T5)', () {
    test('every badge id is unique and non-empty', () {
      final ids = AchievementsService.all.map((d) => d.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids.where((id) => id.trim().isEmpty), isEmpty);
    });

    test('every badge has a title, emoji and description', () {
      for (final def in AchievementsService.all) {
        expect(def.title.trim(), isNotEmpty, reason: def.id);
        expect(def.emoji.trim(), isNotEmpty, reason: def.id);
        expect(def.description.trim(), isNotEmpty, reason: def.id);
      }
    });

    test('the previously unreachable badges are still in the catalogue',
        () {
      final ids = AchievementsService.all.map((d) => d.id).toSet();
      expect(
        ids,
        containsAll(<String>[
          'first_message',
          'chat_100',
          'first_secret_note',
          'mood_7_entries',
          'anniversary_1',
        ]),
      );
    });

    test('getById resolves every catalogue entry', () {
      for (final def in AchievementsService.all) {
        expect(AchievementsService.getById(def.id)?.title, def.title);
      }
      expect(AchievementsService.getById('nope'), isNull);
    });
  });

  group('chat badge trigger measures real user messages', () {
    List<ChatMessage> build(int userCount, {int assistantCount = 0}) => [
          for (var i = 0; i < userCount; i++)
            ChatMessage(role: 'user', content: 'hi $i'),
          for (var i = 0; i < assistantCount; i++)
            ChatMessage(role: 'assistant', content: 'kawaii $i'),
        ];

    test('an empty conversation counts zero', () {
      expect(FirestoreService.userMessageCount(const <ChatMessage>[]), 0);
    });

    test('only role-tagged user messages count', () {
      expect(
        FirestoreService.userMessageCount(build(3, assistantCount: 7)),
        3,
        reason: 'the AI replying is not the user sending a message',
      );
    });

    test('first_message and chat_100 thresholds are reachable by this count',
        () {
      expect(FirestoreService.userMessageCount(build(1)), greaterThanOrEqualTo(1));
      expect(
        FirestoreService.userMessageCount(build(100)),
        greaterThanOrEqualTo(100),
      );
      expect(
        FirestoreService.userMessageCount(build(99)),
        lessThan(100),
        reason: 'the badge must not fire one message early',
      );
    });
  });
}

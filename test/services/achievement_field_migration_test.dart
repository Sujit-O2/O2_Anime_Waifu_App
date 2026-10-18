// T3 / FIREBASE-007 — one canonical field on `achievements/{uid}`.
//
// `badges` (written by FirestoreService) and `unlocked` (written by the old
// gallery page) could disagree, so the gallery count, the year-in-review count
// and the catalogue total were all computed from different lists.
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('canonical field', () {
    test('`badges` is canonical and `unlocked` is the legacy field', () {
      expect(FirestoreService.achievementsField, 'badges');
      expect(FirestoreService.legacyAchievementsField, 'unlocked');
    });
  });

  group('mergeAchievementBadges', () {
    test('returns empty for a missing document', () {
      expect(FirestoreService.mergeAchievementBadges(null), isEmpty);
      expect(FirestoreService.mergeAchievementBadges(<String, dynamic>{}),
          isEmpty);
    });

    test('reads the canonical field when only it is present', () {
      expect(
        FirestoreService.mergeAchievementBadges(<String, dynamic>{
          'badges': <Object>['first_100_pts', '500_pts'],
          'updatedAt': 'ts',
        }),
        <String>['first_100_pts', '500_pts'],
      );
    });

    test('unions legacy-only ids instead of losing them', () {
      expect(
        FirestoreService.mergeAchievementBadges(<String, dynamic>{
          'badges': <Object>['first_100_pts'],
          'unlocked': <Object>['first_message', 'chat_100'],
        }),
        <String>['first_100_pts', 'first_message', 'chat_100'],
      );
    });

    test('deduplicates ids present in both fields, canonical order first', () {
      expect(
        FirestoreService.mergeAchievementBadges(<String, dynamic>{
          'unlocked': <Object>['chat_100', 'first_message', 'chat_100'],
          'badges': <Object>['first_100_pts', 'chat_100'],
        }),
        <String>['first_100_pts', 'chat_100', 'first_message'],
      );
    });

    test('tolerates malformed field shapes without throwing', () {
      expect(
        FirestoreService.mergeAchievementBadges(<String, dynamic>{
          'badges': 'not-a-list',
          'unlocked': <Object>['', 'ok'],
        }),
        <String>['ok'],
      );
      expect(
        FirestoreService.mergeAchievementBadges(<String, dynamic>{
          'badges': <Object?>[null],
        }),
        isEmpty,
      );
    });
  });

  group('needsAchievementMigration', () {
    test('false when the legacy field is absent or empty', () {
      expect(
        FirestoreService.needsAchievementMigration(<String, dynamic>{
          'badges': <Object>['first_100_pts'],
        }),
        isFalse,
      );
      expect(
        FirestoreService.needsAchievementMigration(<String, dynamic>{
          'badges': <Object>['first_100_pts'],
          'unlocked': <Object>[],
        }),
        isFalse,
      );
      expect(FirestoreService.needsAchievementMigration(null), isFalse);
    });

    test('false once the canonical field already holds every legacy id', () {
      expect(
        FirestoreService.needsAchievementMigration(<String, dynamic>{
          'badges': <Object>['first_100_pts', 'chat_100'],
          'unlocked': <Object>['chat_100', 'first_100_pts'],
        }),
        isFalse,
        reason: 'the write already landed — re-running must be a no-op',
      );
    });

    test('true while the legacy field holds ids the canonical one lacks', () {
      expect(
        FirestoreService.needsAchievementMigration(<String, dynamic>{
          'badges': <Object>['first_100_pts'],
          'unlocked': <Object>['first_100_pts', 'anniversary_1'],
        }),
        isTrue,
      );
    });
  });

  group('migration is idempotent', () {
    test('re-running the union never grows or loses the list', () {
      final doc = <String, dynamic>{
        'badges': <Object>['first_100_pts'],
        'unlocked': <Object>['first_100_pts', 'anniversary_1'],
      };

      // Pass 1 — migrate, then drop the legacy field exactly as the service
      // does once the canonical write has landed.
      final first = FirestoreService.mergeAchievementBadges(doc);
      doc[FirestoreService.achievementsField] = List<Object>.of(first);
      doc.remove(FirestoreService.legacyAchievementsField);

      // Pass 2 — nothing left to do.
      expect(FirestoreService.needsAchievementMigration(doc), isFalse);
      expect(FirestoreService.mergeAchievementBadges(doc), first);
    });

    test('the legacy field survives while the canonical write is pending', () {
      // Simulates a crash between read and write: the legacy data is still on
      // the doc, so the next read re-derives the same union and retries.
      final doc = <String, dynamic>{
        'badges': <Object>[],
        'unlocked': <Object>['chat_100'],
      };
      expect(FirestoreService.needsAchievementMigration(doc), isTrue);
      expect(FirestoreService.mergeAchievementBadges(doc), <String>['chat_100']);
      expect(doc.containsKey(FirestoreService.legacyAchievementsField), isTrue);
    });
  });
}

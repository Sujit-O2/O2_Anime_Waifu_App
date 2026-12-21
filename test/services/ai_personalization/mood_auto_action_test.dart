import 'package:anime_waifu/services/ai_personalization/mood_auto_action.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoodAutoAction.decide', () {
    test('coming / location -> maps', () {
      for (final t in [
        'I am coming',
        "i'm coming home",
        'on my way',
        'please track my location',
        'trace my location',
      ]) {
        final d = MoodAutoAction.decide(t);
        expect(d?.key, 'maps', reason: t);
        expect(d?.syntheticAction, contains('MAPS_NAVIGATE'));
      }
    });

    test('angry -> calming music', () {
      for (final t in ['I am angry', 'so frustrated right now', 'annoyed']) {
        final d = MoodAutoAction.decide(t);
        expect(d?.key, 'angry-music', reason: t);
        expect(d?.syntheticAction, contains('MUSIC_PLAY'));
      }
    });

    test('sad/bored -> funny video', () {
      for (final t in ['I feel sad', 'I am bored', 'so lonely', 'down today']) {
        final d = MoodAutoAction.decide(t);
        expect(d?.key, 'sad-video', reason: t);
        expect(d?.syntheticAction, contains('YOUTUBE_PLAY'));
      }
    });

    test('neutral text -> null', () {
      expect(MoodAutoAction.decide('hello there'), isNull);
      expect(MoodAutoAction.decide('what is the weather'), isNull);
      expect(MoodAutoAction.decide(''), isNull);
    });

    test('coming takes priority over mood words', () {
      final d = MoodAutoAction.decide('I am angry, I am coming now');
      expect(d?.key, 'maps');
    });
  });

  group('MoodAutoAction.shouldAllow (5-min cooldown)', () {
    final now = DateTime(2026, 12, 21, 12);

    test('first time allowed', () {
      expect(
        MoodAutoAction.shouldAllow(key: 'maps', lastKey: '', lastAt: null, now: now),
        isTrue,
      );
    });

    test('same key within cooldown blocked', () {
      expect(
        MoodAutoAction.shouldAllow(
          key: 'maps',
          lastKey: 'maps',
          lastAt: now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        isFalse,
      );
    });

    test('same key after cooldown allowed', () {
      expect(
        MoodAutoAction.shouldAllow(
          key: 'maps',
          lastKey: 'maps',
          lastAt: now.subtract(const Duration(minutes: 6)),
          now: now,
        ),
        isTrue,
      );
    });

    test('different key allowed immediately', () {
      expect(
        MoodAutoAction.shouldAllow(
          key: 'sad-video',
          lastKey: 'maps',
          lastAt: now,
          now: now,
        ),
        isTrue,
      );
    });
  });
}

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/ai_personalization/mood_state_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unit tests for FEAT-AI-002 Affective Mood State Engine.
///
/// The engine's transition logic is injected with a fake affection level
/// and clock so every signal can be driven deterministically.
void main() {
  final midday = DateTime(2026, 11, 10, 12, 0);
  final lateNight = DateTime(2026, 11, 10, 23, 30);
  final morning = DateTime(2026, 11, 11, 8, 0);

  MoodStateEngine engine({int affectionLevel = 1, DateTime? at}) {
    return MoodStateEngine(
      affectionLevelProvider: () => affectionLevel,
      clock: () => at ?? midday,
    );
  }

  setUp(() async {
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues({});
    await PrefsCache.ensureInitialized();
  });

  tearDown(() {
    PrefsCache.reset();
  });

  group('CompanionMood helpers', () {
    test('fromName round-trips every mood and defaults unknown to neutral',
        () {
      for (final mood in CompanionMood.values) {
        expect(CompanionMoodX.fromName(mood.name), mood);
      }
      expect(CompanionMoodX.fromName('bogus'), CompanionMood.neutral);
      expect(CompanionMoodX.fromName(null), CompanionMood.neutral);
      expect(CompanionMoodX.fromName(''), CompanionMood.neutral);
    });

    test('TTS pitch/rate mapping is defined for every mood', () {
      for (final mood in CompanionMood.values) {
        expect(mood.ttsPitch, inInclusiveRange(0.5, 2.0));
        expect(mood.ttsRate, inInclusiveRange(0.5, 2.0));
        expect(mood.promptHint, startsWith('[Mood:'));
      }
      expect(CompanionMood.neutral.ttsPitch, 1.0);
      expect(CompanionMood.neutral.ttsRate, 1.0);
      expect(
        CompanionMood.sleepy.ttsRate,
        lessThan(CompanionMood.joy.ttsRate),
      );
    });
  });

  group('MoodStateEngine transitions', () {
    test('joy keywords shift to joy', () {
      final e = engine();
      expect(
        e.updateFromMessage('that was amazing, i am so happy', now: midday),
        CompanionMood.joy,
      );
      expect(e.currentMood.value, CompanionMood.joy);
    });

    test('affection words with high affection shift to affectionate', () {
      final e = engine(affectionLevel: 5);
      expect(
        e.updateFromMessage('i love you darling', now: midday),
        CompanionMood.affectionate,
      );
    });

    test('affection words with low affection shift to joy', () {
      final e = engine(affectionLevel: 1);
      expect(
        e.updateFromMessage('i love you darling', now: midday),
        CompanionMood.joy,
      );
    });

    test('teasing words shift to tsundere', () {
      final e = engine();
      expect(
        e.updateFromMessage('you are such a baka, blush already', now: midday),
        CompanionMood.tsundere,
      );
    });

    test('sad words shift to melancholy', () {
      final e = engine();
      expect(
        e.updateFromMessage('i feel so sad and lonely today', now: midday),
        CompanionMood.melancholy,
      );
    });

    test('melancholy outranks other signals in the same message', () {
      final e = engine(affectionLevel: 9);
      expect(
        e.updateFromMessage('i love you but i am so sad', now: midday),
        CompanionMood.melancholy,
      );
    });

    test('sleepy words shift to sleepy', () {
      final e = engine();
      expect(
        e.updateFromMessage('i am so tired, time for bed', now: midday),
        CompanionMood.sleepy,
      );
    });

    test('late-night tick drifts to sleepy, morning tick recovers', () {
      final e = engine();
      expect(e.tick(now: lateNight), CompanionMood.sleepy);
      expect(e.tick(now: morning), CompanionMood.neutral);
    });

    test('message with no signal keeps the current mood', () {
      final e = engine();
      e.updateFromMessage('that was amazing', now: midday);
      expect(e.currentMood.value, CompanionMood.joy);
      expect(
        e.updateFromMessage('what is the weather like', now: midday),
        CompanionMood.joy,
      );
    });

    test('very high affection biases a neutral message to affectionate', () {
      final e = engine(affectionLevel: 7);
      expect(
        e.updateFromMessage('what is the weather like', now: midday),
        CompanionMood.affectionate,
      );
    });

    test('frequent interactions bias a neutral message to joy', () {
      final e = engine();
      for (var i = 0; i < 10; i++) {
        e.recordInteraction(now: midday);
      }
      expect(e.interactionsToday, 10);
      expect(
        e.updateFromMessage('what is the weather like', now: midday),
        CompanionMood.joy,
      );
    });

    test('interaction counter resets on day change', () {
      final e = engine();
      e.recordInteraction(now: midday);
      e.recordInteraction(now: midday);
      expect(e.interactionsToday, 2);
      e.recordInteraction(now: morning);
      expect(e.interactionsToday, 1);
    });
  });

  group('MoodStateEngine persistence and readout', () {
    test('mood persists and reloads via PrefsCache', () async {
      final e = engine();
      e.updateFromMessage('you are such a baka', now: midday);
      expect(
        PrefsCache.instance.getString(PrefsKeys.companionMood),
        'tsundere',
      );

      final reloaded = engine();
      reloaded.load();
      expect(reloaded.currentMood.value, CompanionMood.tsundere);
      expect(reloaded.lastUpdatedAt, midday);
    });

    test('load with no persisted state defaults to neutral', () {
      final e = engine();
      e.load();
      expect(e.currentMood.value, CompanionMood.neutral);
      expect(e.lastUpdatedAt, isNull);
    });

    test('debug readout includes mood, affection and TTS mapping', () {
      final e = engine(affectionLevel: 3);
      e.updateFromMessage('that was amazing', now: midday);
      final readout = e.debugReadout();
      expect(readout, contains('mood=joy'));
      expect(readout, contains('affectionLevel=3'));
      expect(readout, contains('ttsPitch='));
      expect(readout, contains('ttsRate='));
      expect(readout, contains('hint='));
    });

    test('updateFromUserMessage records interaction and updates mood', () {
      final e = engine();
      final mood = e.updateFromUserMessage('i am so happy', now: midday);
      expect(mood, CompanionMood.joy);
      expect(e.interactionsToday, 1);
    });
  });
}

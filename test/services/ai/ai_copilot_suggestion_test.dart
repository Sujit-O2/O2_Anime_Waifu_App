// AI-019 — tests for the derived confidence + deterministic reason on
// AICopilotService suggestions, and the reasoned personalized recommendations.

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/ai_copilot_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsCache.reset();
    await PrefsCache.ensureInitialized();
  });

  final copilot = AICopilotService();

  group('deriveSuggestionConfidence (pure)', () {
    test('stays inside 0..1 for every bucket', () {
      for (final bucket in [
        'mood',
        'mood_trend',
        'activity',
        'learned_topic',
        'time_of_day',
        'fallback',
        'unknown-bucket',
      ]) {
        final c = AICopilotService.deriveSuggestionConfidence(
          bucket: bucket,
          message: 'Wind down with a cozy anime episode',
        );
        expect(c, greaterThanOrEqualTo(0.0));
        expect(c, lessThanOrEqualTo(1.0));
      }
    });

    test('unknown buckets fall back to the weakest relevance', () {
      expect(
        AICopilotService.deriveSuggestionConfidence(
          bucket: 'mystery',
          message: 'Something to say',
        ),
        closeTo(0.08, 0.001),
      );
    });

    test('stronger bucket relevance ranks higher with equal text', () {
      final mood = AICopilotService.deriveSuggestionConfidence(
        bucket: 'mood',
        message: 'no learned topic here',
      );
      final timeOfDay = AICopilotService.deriveSuggestionConfidence(
        bucket: 'time_of_day',
        message: 'no learned topic here',
      );
      expect(mood, greaterThan(timeOfDay));
      // mood == 0.50 relevance × 0.40 strength, time_of_day == 0.30 × 0.40
      expect(mood, closeTo(0.20, 0.0001));
      expect(timeOfDay, closeTo(0.12, 0.0001));
    });

    test('topic match raises confidence (documented scale)', () {
      final without = AICopilotService.deriveSuggestionConfidence(
        bucket: 'learned_topic',
        message: 'Something unrelated',
      );
      final withTopic = AICopilotService.deriveSuggestionConfidence(
        bucket: 'learned_topic',
        message: 'You keep talking about anime',
        topicFrequency: {'anime': 4},
      );
      expect(withTopic, greaterThan(without));
      // 0.40 relevance × (0.40 + 0.10) = 0.20
      expect(withTopic, closeTo(0.20, 0.0001));
    });

    test('deterministic: same inputs → same confidence', () {
      final a = AICopilotService.deriveSuggestionConfidence(
        bucket: 'mood',
        message: 'talk about anime',
        topicFrequency: {'anime': 2},
      );
      final b = AICopilotService.deriveSuggestionConfidence(
        bucket: 'mood',
        message: 'talk about anime',
        topicFrequency: {'anime': 2},
      );
      expect(a, b);
    });
  });

  group('deriveSuggestionReason (pure, deterministic)', () {
    test('names the bucket source and never differs for same inputs', () {
      final a = AICopilotService.deriveSuggestionReason(
        bucket: 'time_of_day',
        source: 'hour:06:00-09:00',
        message: 'Good morning! Are you ready for anime?',
      );
      final b = AICopilotService.deriveSuggestionReason(
        bucket: 'time_of_day',
        source: 'hour:06:00-09:00',
        message: 'Good morning! Are you ready for anime?',
      );
      expect(a, b);
      expect(a, contains('time-of-day'));
      expect(a, contains('06:00-09:00'));
    });

    test('mood bucket surfaces the mood signal', () {
      final reason = AICopilotService.deriveSuggestionReason(
        bucket: 'mood',
        source: 'mood:sad',
        message: 'Something quiet',
      );
      expect(reason, contains('mood signal'));
      expect(reason, contains('sad'));
    });

    test('learned_topic bucket surfaces the matched topic text', () {
      final reason = AICopilotService.deriveSuggestionReason(
        bucket: 'learned_topic',
        source: 'topic:anime',
        message: 'I noticed you love talking about anime',
      );
      expect(reason, contains('"anime"'));
    });

    test('fallback bucket explains no stronger signals existed', () {
      final reason = AICopilotService.deriveSuggestionReason(
        bucket: 'fallback',
        source: 'fallback:empty-pool',
        message: 'Hi there!',
      );
      expect(reason, contains('general opener'));
    });

    test('messages mentioning learned topics get an explicit match clause',
        () {
      final reason = AICopilotService.deriveSuggestionReason(
        bucket: 'activity',
        source: 'activity:work',
        message: 'Manga time after work',
      );
      expect(reason, contains('match'));
      expect(reason, contains('"manga"'));
    });
  });

  group('generateProactiveSuggestion end-to-end', () {
    setUpAll(() async {
      await copilot.initialize();
    });

    test('never returns the stale hardcoded confidence', () async {
      final suggestion = await copilot.generateProactiveSuggestion(
        currentTime: DateTime(2026, 10, 18, 21, 30),
        currentMood: 'happy',
        currentActivity: 'copilot',
      );
      expect(suggestion.confidence, inExclusiveRange(0.0, 1.0));
      expect(suggestion.reason, isNotEmpty);
      expect(suggestion.reason, contains('Chosen'));
    });

    test('deterministic given identical inputs (except message choice)',
        () async {
      final one = await copilot.generateProactiveSuggestion(
        currentTime: DateTime(2026, 10, 18, 7, 0),
        currentMood: 'sad',
        currentActivity: 'work',
      );
      final two = await copilot.generateProactiveSuggestion(
        currentTime: DateTime(2026, 10, 18, 7, 0),
        currentMood: 'sad',
        currentActivity: 'work',
      );
      expect(one.confidence, inExclusiveRange(0.0, 1.0));
      expect(two.confidence, inExclusiveRange(0.0, 1.0));
      // Whichever message is chosen, its reason matches its bucket family.
      if (one.message.startsWith('Going to bed') ||
          one.message.startsWith('How was your day')) {
        expect(one.reason, contains('time-of-day'));
      }
      expect(two.reason, isNotEmpty);
    });

    test('learned topics raise reason/match consistency', () async {
      await copilot.recordMessage(
        userMessage: 'Can we talk about anime again?',
        copilotResponse: 'Of course!',
        sentiment: copilot.analyzeSentiment('Can we talk about anime again?'),
      );
      final suggestion = await copilot.generateProactiveSuggestion(
        currentTime: DateTime(2026, 10, 18, 13, 0),
        currentMood: 'neutral',
        currentActivity: 'copilot',
      );
      expect(suggestion.confidence, inExclusiveRange(0.0, 1.0));
      expect(suggestion.reason, isNotEmpty);
    });
  });

  group('getPersonalizedRecommendationsWithReasons', () {
    test('empty profile → empty list (page falls back to generic chips)',
        () {
      final recs = copilot.getPersonalizedRecommendationsWithReasons();
      expect(recs, isEmpty);
    });

    test('reasons are deterministic and cite the learned data', () async {
      await copilot.learnPreference(topic: 'anime', score: 0.9);
      await copilot.learnPreference(topic: 'manga', score: 0.7);

      final recs = copilot.getPersonalizedRecommendationsWithReasons();
      expect(recs, isNotEmpty);
      expect(recs.first.topic, 'anime');
      for (final rec in recs) {
        expect(rec.reason, contains('rated'));
        expect(rec.reason, contains('"${rec.topic}"'));
      }

      final again = copilot.getPersonalizedRecommendationsWithReasons();
      expect(
        {for (final r in again) r.topic: r.reason},
        {for (final r in recs) r.topic: r.reason},
      );
    });

    test('chat counts get an explicit "learned from N chats" clause',
        () async {
      await copilot.recordMessage(
        userMessage: 'Let us discuss anime',
        copilotResponse: 'Ok!',
        sentiment: copilot.analyzeSentiment('Let us discuss anime'),
      );
      await copilot.learnPreference(topic: 'anime', score: 0.8);

      final rec = copilot
          .getPersonalizedRecommendationsWithReasons()
          .firstWhere((r) => r.topic == 'anime');
      // The singleton accumulates chats across the whole test run, so the
      // count itself varies — assert the "learned from N chats" clause form.
      expect(
        RegExp(r'Learned from \d+ chats? about "anime"').hasMatch(rec.reason),
        isTrue,
        reason: 'reason was "${rec.reason}"',
      );
    });

    test('legacy list API still ranks the same topics', () {
      final legacy = copilot.getPersonalizedRecommendations();
      final reasoned = copilot.getPersonalizedRecommendationsWithReasons();
      expect(legacy.take(reasoned.length), reasoned.map((r) => r.topic));
    });
  });
}

// test/services/companion/spontaneous_message_service_test.dart
//
// Unit tests for FEAT-AI-003 Spontaneous Companion Messages.
// The picker is pure; the service is tested with an injected fake sender.

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/companion/spontaneous_message_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // 2026-11-10 is a Tuesday.
  final midday = DateTime(2026, 11, 10, 12, 0);
  final quietNight = DateTime(2026, 11, 10, 23, 30);
  final quietEarly = DateTime(2026, 11, 10, 6, 30);
  final weekdayMorning = DateTime(2026, 11, 10, 9, 0);

  group('SpontaneousMessagePicker — quiet hours & cooldown', () {
    test('never sends during quiet hours (23-07)', () {
      expect(
        SpontaneousMessagePicker.pick(
          now: quietNight,
          lastDrink: quietNight.subtract(const Duration(hours: 5)),
        ),
        isNull,
      );
      expect(
        SpontaneousMessagePicker.pick(
          now: quietEarly,
          lastDrink: quietEarly.subtract(const Duration(hours: 5)),
        ),
        isNull,
      );
    });

    test('cooldown blocks a second message within 4 hours', () {
      expect(
        SpontaneousMessagePicker.pick(
          now: midday,
          lastDrink: midday.subtract(const Duration(hours: 5)),
          lastSpontaneous: midday.subtract(const Duration(hours: 1)),
        ),
        isNull,
      );
    });

    test('cooldown expires after 4 hours', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastDrink: midday.subtract(const Duration(hours: 5)),
        lastSpontaneous: midday.subtract(const Duration(hours: 5)),
      );
      expect(out, isNotNull);
    });

    test('no signals at a non-morning time → null', () {
      expect(SpontaneousMessagePicker.pick(now: midday), isNull);
    });
  });

  group('SpontaneousMessagePicker — habit triggers', () {
    test('water reminder after a 90+ minute drink gap', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastDrink: midday.subtract(const Duration(minutes: 100)),
      );
      expect(out?.kind, SpontaneousKind.water);
      expect(out?.body, isNotEmpty);
    });

    test('hydration nudge after a 3+ hour drink gap outranks water', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastDrink: midday.subtract(const Duration(hours: 4)),
      );
      expect(out?.kind, SpontaneousKind.hydration);
      expect(out?.reason, contains('since last drink'));
    });

    test('recent drink → no hydration message', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastDrink: midday.subtract(const Duration(minutes: 30)),
      );
      expect(out, isNull);
    });

    test('mood check after 6+ hours of silence', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastInteraction: midday.subtract(const Duration(hours: 8)),
      );
      expect(out?.kind, SpontaneousKind.moodCheck);
    });

    test('focus break right after a pomodoro session', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastFocus: midday.subtract(const Duration(minutes: 5)),
      );
      expect(out?.kind, SpontaneousKind.focusBreak);
    });

    test('stale focus session (hours ago) does not trigger a break', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastFocus: midday.subtract(const Duration(hours: 3)),
      );
      expect(out, isNull);
    });

    test('exam luck on weekday mornings', () {
      final out = SpontaneousMessagePicker.pick(now: weekdayMorning);
      expect(out?.kind, SpontaneousKind.examLuck);
    });

    test('no exam luck on weekends', () {
      // 2026-11-14 is a Saturday.
      final saturday = DateTime(2026, 11, 14, 9, 0);
      expect(SpontaneousMessagePicker.pick(now: saturday), isNull);
    });

    test('highest score wins when several signals fire', () {
      final out = SpontaneousMessagePicker.pick(
        now: midday,
        lastDrink: midday.subtract(const Duration(hours: 5)),
        lastInteraction: midday.subtract(const Duration(hours: 7)),
      );
      expect(out?.kind, SpontaneousKind.hydration);
    });
  });

  group('SpontaneousMessageService', () {
    setUp(() async {
      PrefsCache.reset();
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await PrefsCache.ensureInitialized();
    });

    tearDown(() {
      PrefsCache.reset();
    });

    test('sends via injected sender and records cooldown', () async {
      final sent = <String>[];
      final service = SpontaneousMessageService(
        sender: (title, body) async {
          sent.add('$title|$body');
        },
        clock: () => midday,
      );
      await PrefsCache.instance.setInt(
        kHydrationLastDrinkMs,
        midday.subtract(const Duration(hours: 4)).millisecondsSinceEpoch,
      );

      final out = await service.maybeSend();
      expect(out?.kind, SpontaneousKind.hydration);
      expect(sent, hasLength(1));
      expect(service.latestBanner?.kind, SpontaneousKind.hydration);
      expect(
        PrefsCache.getInt(kSpontaneousLastSentMs),
        midday.millisecondsSinceEpoch,
      );

      // Second immediate call is blocked by the recorded cooldown.
      expect(await service.maybeSend(), isNull);
      expect(sent, hasLength(1));
    });

    test('quiet hours → nothing sent', () async {
      final sent = <String>[];
      final service = SpontaneousMessageService(
        sender: (title, body) async {
          sent.add(title);
        },
        clock: () => quietNight,
      );
      await PrefsCache.instance.setInt(
        kHydrationLastDrinkMs,
        quietNight.subtract(const Duration(hours: 5)).millisecondsSinceEpoch,
      );
      expect(await service.maybeSend(), isNull);
      expect(sent, isEmpty);
    });

    test('sender failure does not record cooldown', () async {
      final service = SpontaneousMessageService(
        sender: (title, body) async {
          throw Exception('plugin unavailable');
        },
        clock: () => midday,
      );
      await PrefsCache.instance.setInt(
        kHydrationLastDrinkMs,
        midday.subtract(const Duration(hours: 4)).millisecondsSinceEpoch,
      );
      expect(await service.maybeSend(), isNull);
      expect(PrefsCache.getInt(kSpontaneousLastSentMs), isNull);
    });

    test('recordInteraction / recordFocusEnded persist timestamps', () async {
      final service = SpontaneousMessageService(
        sender: (title, body) async {},
        clock: () => midday,
      );
      await service.recordInteraction();
      await service.recordFocusEnded();
      expect(
        PrefsCache.getInt(kSpontaneousLastInteractionMs),
        midday.millisecondsSinceEpoch,
      );
      expect(
        PrefsCache.getInt(kSpontaneousLastFocusMs),
        midday.millisecondsSinceEpoch,
      );
    });
  });
}

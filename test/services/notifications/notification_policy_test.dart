import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seed(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  PrefsCache.reset();
  await PrefsCache.ensureInitialized();
}

void main() {
  tearDown(() => NotificationPolicy.clockOverride = null);

  group('isWithinQuietHours', () {
    test('the default 22:00-07:00 window wraps midnight', () {
      for (final hour in <int>[22, 23, 0, 3, 6]) {
        expect(
          isWithinQuietHours(DateTime(2026, 10, 4, hour)),
          isTrue,
          reason: '\$hour:00 must be quiet',
        );
      }
    });

    test('the hours just outside the default window are allowed', () {
      for (final hour in <int>[0 + 7, 8, 12, 19, 21]) {
        expect(
          isWithinQuietHours(DateTime(2026, 10, 4, hour)),
          isFalse,
          reason: '\$hour:00 must not be quiet',
        );
      }
    });

    test('a same-day window (09:00-17:00) is honoured', () {
      expect(isWithinQuietHours(DateTime(2026, 10, 4, 10), startHour: 9, endHour: 17), isTrue);
      expect(isWithinQuietHours(DateTime(2026, 10, 4, 8), startHour: 9, endHour: 17), isFalse);
      expect(isWithinQuietHours(DateTime(2026, 10, 4, 17), startHour: 9, endHour: 17), isFalse);
    });

    test('a degenerate window (start == end) never blocks', () {
      expect(isWithinQuietHours(DateTime(2026, 10, 4, 3), startHour: 3, endHour: 3), isFalse);
    });

    test('out-of-range hours are clamped instead of throwing', () {
      expect(isWithinQuietHours(DateTime(2026, 10, 4, 23), startHour: -5, endHour: 99), isFalse);
    });
  });

  group('evaluateNotificationPolicy (pure)', () {
    NotificationDecision decide({
      bool notificationsEnabled = true,
      bool kindEnabled = true,
      bool consented = true,
      bool sleepMode = false,
      bool appInForeground = false,
      int? hour,
    }) => evaluateNotificationPolicy(
      now: DateTime(2026, 10, 4, hour ?? 14),
      notificationsEnabled: notificationsEnabled,
      kindEnabled: kindEnabled,
      consented: consented,
      sleepMode: sleepMode,
      appInForeground: appInForeground,
    );

    test('everything agreed → allowed', () {
      expect(decide().isAllowed, isTrue);
    });

    test('master switch off blocks first', () {
      final d = decide(notificationsEnabled: false, hour: 23);
      expect(d.reason, NotificationBlockReason.notificationsDisabled);
    });

    test('a disabled feature blocks', () {
      expect(
        decide(kindEnabled: false).reason,
        NotificationBlockReason.kindDisabled,
      );
    });

    test('a user who never consented is not opted in silently', () {
      expect(
        decide(consented: false).reason,
        NotificationBlockReason.notConsented,
      );
    });

    test('quiet hours block', () {
      for (final hour in <int>[22, 23, 2, 6]) {
        expect(
          decide(hour: hour).reason,
          NotificationBlockReason.quietHours,
          reason: '$hour:00',
        );
      }
    });

    test('sleep mode blocks', () {
      expect(decide(sleepMode: true).reason, NotificationBlockReason.sleepMode);
    });

    test('a foreground app blocks the tray notification', () {
      expect(
        decide(appInForeground: true).reason,
        NotificationBlockReason.appInForeground,
      );
    });
  });

  group('NotificationPolicy.resolve (prefs)', () {
    // Everything below pins the clock so the suite is deterministic no matter
    // when it runs; 14:00 is outside the default 22:00-07:00 quiet window.
    void at(int hour) {
      NotificationPolicy.clockOverride = () async =>
          DateTime(2026, 10, 4, hour, 30);
    }

    test('proactive OS notification needs an explicit answer', () async {
      at(14);
      await _seed(<String, Object>{});
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.reason, NotificationBlockReason.notConsented);
      expect(NotificationPolicy.osNotificationConsented, isFalse);
    });

    test('a stored proactiveEnabled=true is honoured as consent', () async {
      at(14);
      await _seed(<String, Object>{PrefsKeys.proactiveEnabled: true});
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.isAllowed, isTrue);
    });

    test('an explicit OS-consent answer overrides proactiveEnabled=false', () async {
      at(14);
      await _seed(<String, Object>{
        PrefsKeys.proactiveEnabled: false,
        NotificationPolicy.osConsentKey: true,
      });
      expect(NotificationPolicy.osNotificationConsented, isTrue);
      // The feature itself is still off, so the kind switch blocks it.
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.reason, NotificationBlockReason.kindDisabled);
    });

    test('a stored proactiveEnabled=false is honoured and blocks everything', () async {
      at(14);
      await _seed(<String, Object>{PrefsKeys.proactiveEnabled: false});
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.reason, NotificationBlockReason.kindDisabled);
      expect(d.isBlocked, isTrue);
    });

    test('quiet hours from the clock block the resolution', () async {
      await _seed(<String, Object>{PrefsKeys.proactiveEnabled: true});
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 4, 23, 30);
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.reason, NotificationBlockReason.quietHours);
    });

    test('a user-set quiet-hours window is honoured', () async {
      await _seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        NotificationPolicy.quietStartKey: 13,
        NotificationPolicy.quietEndKey: 15,
      });
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 4, 14);
      expect(
        (await NotificationPolicy.resolve(NotificationKind.proactive)).reason,
        NotificationBlockReason.quietHours,
      );
      NotificationPolicy.clockOverride = () async => DateTime(2026, 10, 4, 16);
      expect(
        (await NotificationPolicy.resolve(NotificationKind.proactive)).isAllowed,
        isTrue,
      );
    });

    test('sleep mode (the key the settings screen writes) blocks', () async {
      at(14);
      await _seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        PrefsKeys.sleepModeEnabled: true,
      });
      expect(
        (await NotificationPolicy.resolve(NotificationKind.proactive)).reason,
        NotificationBlockReason.sleepMode,
      );
    });

    test('the legacy un-suffixed sleep-mode key is still honoured', () async {
      at(14);
      await _seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        NotificationPolicy.legacySleepModeKey: true,
      });
      expect(
        (await NotificationPolicy.resolve(NotificationKind.proactive)).reason,
        NotificationBlockReason.sleepMode,
      );
    });

    test('the master notification switch blocks', () async {
      at(14);
      await _seed(<String, Object>{
        PrefsKeys.proactiveEnabled: true,
        NotificationPolicy.notificationsEnabledKey: false,
      });
      expect(
        (await NotificationPolicy.resolve(NotificationKind.proactive)).reason,
        NotificationBlockReason.notificationsDisabled,
      );
    });

    test('reminders are opt-in: off unless the user enabled them', () async {
      at(14);
      await _seed(<String, Object>{});
      expect(
        NotificationPolicy.kindEnabled(NotificationKind.hydration),
        isFalse,
      );
      expect(
        (await NotificationPolicy.resolve(NotificationKind.hydration)).reason,
        NotificationBlockReason.kindDisabled,
      );
      expect(NotificationPolicy.requiresConsent(NotificationKind.hydration), isFalse);
    });

    test('a missing prefs layer fails closed', () async {
      at(14);
      PrefsCache.reset();
      final d = await NotificationPolicy.resolve(NotificationKind.proactive);
      expect(d.isBlocked, isTrue);
      await _seed(<String, Object>{});
    });
  });

  group('idempotency claims (NOTIF-012)', () {
    test('claimOnce succeeds exactly once until released', () async {
      await _seed(<String, Object>{});
      expect(await NotificationPolicy.claimOnce('k'), isTrue);
      expect(await NotificationPolicy.claimOnce('k'), isFalse);
      await NotificationPolicy.releaseClaim('k');
      expect(await NotificationPolicy.claimOnce('k'), isTrue);
    });

    test('claimOncePerDay is per calendar day', () async {
      await _seed(<String, Object>{});
      final day1 = DateTime(2026, 10, 4, 12);
      expect(await NotificationPolicy.claimOncePerDay('k', now: day1), isTrue);
      expect(
        await NotificationPolicy.claimOncePerDay(
          'k',
          now: DateTime(2026, 10, 4, 23),
        ),
        isFalse,
      );
      expect(
        await NotificationPolicy.claimOncePerDay(
          'k',
          now: DateTime(2026, 10, 5, 1),
        ),
        isTrue,
      );
    });

    test('claimWithCooldown blocks a repeat inside the window', () async {
      await _seed(<String, Object>{});
      final t0 = DateTime(2026, 10, 4, 12);
      expect(
        await NotificationPolicy.claimWithCooldown(
          'k',
          const Duration(minutes: 30),
          now: t0,
        ),
        isTrue,
      );
      expect(
        await NotificationPolicy.claimWithCooldown(
          'k',
          const Duration(minutes: 30),
          now: t0.add(const Duration(minutes: 5)),
        ),
        isFalse,
      );
      expect(
        await NotificationPolicy.claimWithCooldown(
          'k',
          const Duration(minutes: 30),
          now: t0.add(const Duration(minutes: 31)),
        ),
        isTrue,
      );
    });

    test('claims fail closed when prefs are unavailable', () async {
      PrefsCache.reset();
      expect(await NotificationPolicy.claimOnce('k'), isFalse);
      expect(await NotificationPolicy.claimOncePerDay('k'), isFalse);
      await _seed(<String, Object>{});
    });

    test('dayKey is a stable yyyy-MM-dd string', () {
      expect(NotificationPolicy.dayKey(DateTime(2026, 1, 5)), '2026-01-05');
    });
  });
}

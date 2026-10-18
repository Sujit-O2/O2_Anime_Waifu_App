/// Single source of truth for "what time is it for the user".
///
/// Shared by `NotificationService` (which schedules) and `NotificationPolicy`
/// (which decides whether a quiet-hours window is active) so both agree on the
/// zone. Kept in its own library so the policy does not have to depend on the
/// whole notification/FCM/router stack just to read a clock.
library;

import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Loads the IANA time-zone database and points `tz.local` at the device zone.
/// Without this `tz.local` stays UTC and every `zonedSchedule` fires at the
/// wrong wall-clock time.
///
/// Resolution order: `flutter_timezone` IANA id → fixed UTC offset derived from
/// `DateTime.now().timeZoneOffset` → UTC (last resort, still valid for
/// immediate `show()` calls). Idempotent and safe to call concurrently — the
/// first caller runs the work, everyone else awaits the same future.
///
/// Returns `true` when `tz.local` is the real device zone (IANA or fixed
/// offset), `false` when it fell back to UTC.
class NotificationTimeZone {
  const NotificationTimeZone._();

  static const String _tag = 'NotifTimeZone';

  static Future<bool>? _pending;

  static Future<bool> ensureInitialized() => _pending ??= _load();

  /// Current time in the user's own zone, falling back to the device clock when
  /// the zone database cannot be loaded.
  static Future<DateTime> now() async =>
      await ensureInitialized() ? tz.TZDateTime.now(tz.local) : DateTime.now();

  static Future<bool> _load() async {
    // Must happen *before* `setLocalLocation` — re-initialising the database
    // resets `tz.local` back to UTC.
    try {
      tzdata.initializeTimeZones();
    } catch (e, st) {
      AppLogger.warn(_tag, 'tz database init failed: $e', e, st);
      return false;
    }

    var resolved = false;
    try {
      final deviceZone = await FlutterTimezone.getLocalTimezone();
      final identifier = _identifier(deviceZone.identifier);
      if (identifier == null) {
        AppLogger.warn(_tag, 'Device time-zone id unavailable, using offset');
      } else {
        tz.setLocalLocation(tz.getLocation(identifier));
        resolved = true;
      }
    } catch (e, st) {
      AppLogger.warn(_tag, 'flutter_timezone lookup failed: $e', e, st);
    }

    if (!resolved) resolved = _applyOffsetFallback();

    AppLogger.info(_tag, 'Notification time zone: ${tz.local.name}');
    return resolved;
  }

  static String? _identifier(Object? raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Last-resort zone: a fixed offset taken from the device clock. No DST
  /// awareness, but far better than scheduling everything in UTC.
  static bool _applyOffsetFallback() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    if (offset == Duration.zero) return false; // Already UTC — nothing to gain.
    try {
      final abbreviation = _identifier(now.timeZoneName) ?? 'LOCAL';
      tz.setLocalLocation(
        tz.Location(
          'Fixed$offset',
          const <int>[tz.minTime],
          const <int>[0],
          <tz.TimeZone>[
            tz.TimeZone(offset, isDst: false, abbreviation: abbreviation),
          ],
        ),
      );
      return true;
    } catch (e, st) {
      AppLogger.warn(_tag, 'Fixed-offset zone rejected: $e', e, st);
      return false;
    }
  }
}

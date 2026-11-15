import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/services/notifications/companion_glance_text.dart'
    as glance;
import 'package:anime_waifu/services/notifications/fcm_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// FEAT-OS-004 — Lock Screen Companion Glance.
///
/// Posts a high-priority local notification (chat channel) whose body is a
/// short greeting + reminder, so it is readable at a glance on the lock
/// screen. The waifu avatar is used as the notification's small icon source
/// via [imageUrl] (BigPicture when resolvable, BigText otherwise — the
/// same degradation contract as `NotificationService.showLocal`).
///
/// Scheduling note: the app has no daily scheduler wired into
/// `NotificationService` (no `zonedSchedule` helper is exposed; only
/// `showLocal` immediate posting). [scheduleDailyMorningGlance] therefore
/// documents that limitation and falls back to an immediate glance when
/// called — callers wanting a true daily schedule should invoke
/// [showGlance] from their own morning trigger (e.g. app start).
class CompanionGlanceService {
  CompanionGlanceService._();
  static final CompanionGlanceService instance = CompanionGlanceService._();

  static const String _tag = 'CompanionGlance';

  /// Builds the glance title/body. Pure — unit-testable.
  static ({String title, String body}) buildGlanceText({
    required String greeting,
    String? reminder,
  }) =>
      glance.buildGlanceText(greeting: greeting, reminder: reminder);

  static bool isEnabled() =>
      PrefsCache.getBool(PrefsKeys.companionGlanceEnabled) ?? false;

  static Future<void> setEnabled(bool enabled) =>
      PrefsCache.setBool(PrefsKeys.companionGlanceEnabled, enabled);

  /// Posts the glance immediately. No-op (with a log) when the user has
  /// disabled the glance in settings.
  Future<void> showGlance({
    required String greeting,
    String? reminder,
    String? imageUrl,
  }) async {
    if (!isEnabled()) {
      AppLogger.info(_tag, 'Glance disabled — skipping');
      return;
    }
    final text = buildGlanceText(greeting: greeting, reminder: reminder);
    try {
      await NotificationService().showLocal(
        title: text.title,
        body: text.body,
        channel: NotifChannels.chat,
        imageUrl: imageUrl,
      );
    } catch (e, st) {
      AppLogger.warn(_tag, 'showGlance failed: $e', e, st);
    }
  }

  /// Daily-morning entry point.
  ///
  /// No background scheduler exists in the notification infra, so this is
  /// immediate-only: it posts today's glance right away. Documented here
  /// rather than silently pretending a schedule exists.
  Future<void> scheduleDailyMorningGlance({
    required String greeting,
    String? reminder,
    String? imageUrl,
  }) => showGlance(greeting: greeting, reminder: reminder, imageUrl: imageUrl);
}

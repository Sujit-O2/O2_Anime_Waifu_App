import 'dart:async';

import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AF2 + AF3 — Notification Grouping Service
//
// Groups push notifications by category using flutter_local_notifications
// InboxStyle (AF2) with expandable BigTextStyle summaries (AF3).
//
// Each category maintains an in-memory list of recent lines (capped at
// [_maxLinesPerGroup]).  When a new notification arrives the service:
//   1. Shows the individual notification with BigText (AF3).
//   2. Updates the group summary notification (InboxStyle, AF2).
// ─────────────────────────────────────────────────────────────────────────────

/// Well-known notification categories. Add new ones as the app grows.
enum NotifCategory { chat, system, reminder, achievement, social, media, alert }

extension NotifCategoryX on NotifCategory {
  String get channelId => 'cat_$name';
  String get channelName => switch (this) {
    NotifCategory.chat => 'Chat',
    NotifCategory.system => 'System',
    NotifCategory.reminder => 'Reminders',
    NotifCategory.achievement => 'Achievements',
    NotifCategory.social => 'Social',
    NotifCategory.media => 'Media',
    NotifCategory.alert => 'Alerts',
  };
  String get groupKey => 'group_$name';

  /// Android notification ID reserved for this category's group summary.
  int get summaryId => 9000 + index;
}

/// A single grouped notification payload.
class GroupedNotifPayload {
  const GroupedNotifPayload({
    required this.category,
    required this.title,
    required this.body,
    this.id,
    this.payload,
  });

  final NotifCategory category;
  final String title;

  /// The individual notification body — also used as a line in InboxStyle.
  final String body;

  /// Optional explicit Android notification ID. Auto-assigned if null.
  final int? id;

  /// Optional string payload forwarded to the tap handler.
  final String? payload;
}

/// Manages grouped local notifications with InboxStyle + BigTextStyle.
///
/// Call [initialize] once during app boot (after FlutterLocalNotifications
/// is set up), then call [show] whenever you want to display a notification.
///
/// ```dart
/// await NotificationGroupingService.instance.initialize(flnPlugin);
/// await NotificationGroupingService.instance.show(
///   GroupedNotifPayload(
///     category: NotifCategory.chat,
///     title: 'Zero Two',
///     body: 'Darling~ where are you? 💕',
///   ),
/// );
/// ```
class NotificationGroupingService {
  NotificationGroupingService._();
  static final NotificationGroupingService instance =
      NotificationGroupingService._();

  static const String _tag = 'NotifGrouping';

  /// Maximum lines kept per group in InboxStyle summary.
  static const int _maxLinesPerGroup = 5;

  /// Running counter for auto-generated notification IDs (stays below 9000
  /// to avoid clashing with [NotifCategoryX.summaryId] values).
  int _idCounter = 1;

  FlutterLocalNotificationsPlugin? _plugin;

  /// Per-category circular line buffer used for InboxStyle.
  final Map<NotifCategory, List<String>> _lines = {};

  /// Per-category count of notifications shown (used in summary sub-text).
  final Map<NotifCategory, int> _counts = {};

  // ── Bootstrap ─────────────────────────────────────────────────────────────

  /// Must be called once with an already-initialised [FlutterLocalNotificationsPlugin].
  Future<void> initialize(FlutterLocalNotificationsPlugin plugin) async {
    _plugin = plugin;

    // Create one Android notification channel per category.
    final androidPlugin = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      for (final cat in NotifCategory.values) {
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            cat.channelId,
            cat.channelName,
            description: 'Notifications for ${cat.channelName.toLowerCase()} updates',
            importance: cat == NotifCategory.alert
                ? Importance.max
                : Importance.defaultImportance,
            enableVibration: true,
          ),
        );
      }
    }
    AppLogger.info(
      _tag,
      'Initialized — ${NotifCategory.values.length} channels created',
    );
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Shows [payload] as a grouped notification.
  ///
  /// - Individual notification uses **BigTextStyle** for the full body (AF3).
  /// - Group summary uses **InboxStyle** listing the last [_maxLinesPerGroup]
  ///   messages in this category (AF2).
  ///
  /// Quiet hours, sleep mode and the master notification switch are honoured
  /// (NOTIF-020); a category notification is not treated as a companion nudge,
  /// so it does not require the separate proactive opt-in.
  Future<void> show(GroupedNotifPayload payload) async {
    assert(_plugin != null, 'Call initialize() before show()');
    if (_plugin == null) {
      AppLogger.warn(_tag, 'Plugin not initialized — dropping notification');
      return;
    }

    final decision = await NotificationPolicy.resolve(
      NotificationKind.proactive,
      requireConsent: false,
    );
    if (decision.isBlocked) {
      AppLogger.info(
        _tag,
        'Suppressed ${payload.category.name} notification: '
        '${decision.reason.name}',
      );
      return;
    }

    final cat = payload.category;
    final notifId = payload.id ?? _nextId();

    // 1. Track lines for InboxStyle summary.
    final categoryLines = _lines.putIfAbsent(cat, () => []);
    _counts[cat] = (_counts[cat] ?? 0) + 1;

    final lineEntry = '${payload.title}: ${payload.body}';
    categoryLines.add(lineEntry);
    if (categoryLines.length > _maxLinesPerGroup) {
      categoryLines.removeAt(0);
    }

    // 2. Show the individual notification with BigTextStyle (AF3).
    await _showIndividual(payload, notifId);

    // 3. Update (or create) the group summary with InboxStyle (AF2).
    await _updateGroupSummary(cat);
  }

  /// Cancels all notifications for a given category and clears its buffer.
  Future<void> clearCategory(NotifCategory category) async {
    final plugin = _plugin;
    if (plugin == null) return;
    await plugin.cancel(id: category.summaryId);
    _lines.remove(category);
    _counts.remove(category);
    AppLogger.info(_tag, 'Cleared category=${category.name}');
  }

  /// Cancels every notification and resets all buffers.
  Future<void> clearAll() async {
    final plugin = _plugin;
    if (plugin == null) return;
    await plugin.cancelAll();
    _lines.clear();
    _counts.clear();
    _idCounter = 1;
    AppLogger.info(_tag, 'Cleared all notifications');
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Shows a single notification using BigTextStyle so long bodies are
  /// readable when the user expands the notification shade (AF3).
  Future<void> _showIndividual(GroupedNotifPayload payload, int notifId) async {
    final cat = payload.category;

    // AF3 — BigTextStyle: shows the full body when expanded.
    final bigText = BigTextStyleInformation(
      payload.body,
      htmlFormatBigText: false,
      contentTitle: payload.title,
      summaryText: cat.channelName,
    );

    final androidDetails = AndroidNotificationDetails(
      cat.channelId,
      cat.channelName,
      importance: cat == NotifCategory.alert
          ? Importance.max
          : Importance.defaultImportance,
      priority: Priority.defaultPriority,
      groupKey: cat.groupKey,
      setAsGroupSummary: false,
      styleInformation: bigText,
      channelDescription: 'Individual ${cat.channelName.toLowerCase()} notification',
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin!.show(
      id: notifId,
      title: payload.title,
      body: payload.body,
      notificationDetails: details,
      payload: payload.payload,
    );
    AppLogger.info(
      _tag,
      'Shown individual id=$notifId cat=${cat.name} title="${payload.title}"',
    );
  }

  /// Creates / replaces the group summary notification using InboxStyle (AF2).
  Future<void> _updateGroupSummary(NotifCategory cat) async {
    final lines = _lines[cat] ?? [];
    final count = _counts[cat] ?? lines.length;

    if (lines.isEmpty) return;

    // AF2 — InboxStyle: one line per recent notification in the summary.
    final inbox = InboxStyleInformation(
      lines,
      htmlFormatLines: false,
      contentTitle: cat.channelName,
      // AF3 — expandable summary text shows the total count.
      summaryText: '$count notification${count == 1 ? '' : 's'}',
    );

    final androidDetails = AndroidNotificationDetails(
      cat.channelId,
      cat.channelName,
      importance: cat == NotifCategory.alert
          ? Importance.max
          : Importance.defaultImportance,
      priority: Priority.defaultPriority,
      groupKey: cat.groupKey,
      setAsGroupSummary: true,
      styleInformation: inbox,
      subText: '$count new',
      channelDescription: 'Grouped ${cat.channelName.toLowerCase()} summary',
    );

    final details = NotificationDetails(android: androidDetails);

    await _plugin!.show(
      id: cat.summaryId,
      title: cat.channelName,
      body: lines.last,
      notificationDetails: details,
    );
    AppLogger.info(
      _tag,
      'Updated summary cat=${cat.name} lines=${lines.length} count=$count',
    );
  }

  int _nextId() {
    final id = _idCounter;
    _idCounter = (_idCounter + 1) % 8999; // stay below summaryId range
    if (_idCounter == 0) _idCounter = 1;
    return id;
  }
}

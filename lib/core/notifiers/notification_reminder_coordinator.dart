import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Notification delivery mode controlled by user preferences (NOTIF-003).
enum NotificationDeliveryMode {
  all,
  mentionsOnly,
  urgentOnly,
  none,
}

/// Notification category classification (NOTIF-008, NOTIF-011).
enum NotificationCategory {
  chat,
  reminder,
  alarm,
  achievement,
  system,
  promotional,
}

/// Notification delivery priority (NOTIF-008, NOTIF-016).
enum NotificationPriority {
  urgent, // Heads-up, bypasses quiet hours and frequency caps
  high,   // Sound, vibration, important user alerts
  normal, // Standard notifications
  low,    // Silent in tray, no sound/vibrate
  min,    // Ambient / subtle only
}

/// Notification preview privacy style on lock screen (NOTIF-011).
enum NotificationPreviewStyle {
  detailed, // Full title and body
  titleOnly, // Title visible, body hidden
  private,   // "New notification from Waifu"
}

/// OS notification permission status (NOTIF-007, NOTIF-013).
enum NotificationPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  provisional,
}

/// Standardized notification channel specification across OS versions (NOTIF-004).
class NotificationChannelSpec {
  final String id;
  final String name;
  final String description;
  final int importance; // 0 (min) to 5 (max)
  final bool enableVibration;
  final bool playSound;
  final bool showBadge;

  const NotificationChannelSpec({
    required this.id,
    required this.name,
    required this.description,
    this.importance = 3,
    this.enableVibration = true,
    this.playSound = true,
    this.showBadge = true,
  });
}

/// In-app notification fallback representation (NOTIF-007, NOTIF-009).
class InAppNotification {
  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final NotificationPriority priority;
  final Map<String, dynamic>? payload;
  final DateTime timestamp;

  const InAppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    this.priority = NotificationPriority.normal,
    this.payload,
    required this.timestamp,
  });
}

/// Scheduled reminder status (NOTIF-002, NOTIF-010).
enum ReminderStatus {
  pending,
  delivered,
  missed,
  cancelled,
  deferred,
}

/// Persistent scheduled reminder model (NOTIF-002, NOTIF-010, NOTIF-012).
class ScheduledReminder {
  final String id;
  final String? idempotencyKey;
  final String title;
  final String body;
  final DateTime scheduledTime;
  final NotificationCategory category;
  final NotificationPriority priority;
  final bool requiresExactAlarm;
  final Map<String, dynamic>? payload;
  ReminderStatus status;
  DateTime? deferredUntil;

  ScheduledReminder({
    required this.id,
    this.idempotencyKey,
    required this.title,
    required this.body,
    required this.scheduledTime,
    this.category = NotificationCategory.reminder,
    this.priority = NotificationPriority.normal,
    this.requiresExactAlarm = false,
    this.payload,
    this.status = ReminderStatus.pending,
    this.deferredUntil,
  });

  ScheduledReminder copyWith({
    String? id,
    String? idempotencyKey,
    String? title,
    String? body,
    DateTime? scheduledTime,
    NotificationCategory? category,
    NotificationPriority? priority,
    bool? requiresExactAlarm,
    Map<String, dynamic>? payload,
    ReminderStatus? status,
    DateTime? deferredUntil,
  }) {
    return ScheduledReminder(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      title: title ?? this.title,
      body: body ?? this.body,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      requiresExactAlarm: requiresExactAlarm ?? this.requiresExactAlarm,
      payload: payload ?? this.payload,
      status: status ?? this.status,
      deferredUntil: deferredUntil ?? this.deferredUntil,
    );
  }
}

/// Structured notification payload with schema versioning and expiration (NOTIF-015).
class NotificationPayload {
  final int schemaVersion;
  final String route;
  final Map<String, dynamic> arguments;
  final DateTime? expiresAt;

  const NotificationPayload({
    this.schemaVersion = 1,
    required this.route,
    this.arguments = const {},
    this.expiresAt,
  });

  bool isExpired(DateTime now) {
    if (expiresAt == null) return false;
    return now.isAfter(expiresAt!);
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'route': route,
        'arguments': arguments,
        'expiresAt': expiresAt?.toIso8601String(),
      };

  factory NotificationPayload.fromJson(Map<String, dynamic> json) {
    return NotificationPayload(
      schemaVersion: json['schemaVersion'] as int? ?? 1,
      route: json['route'] as String? ?? '/',
      arguments: Map<String, dynamic>.from(json['arguments'] as Map? ?? {}),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
    );
  }
}

/// Quiet hours and low-disturbance mode configuration (NOTIF-003, NOTIF-020).
class QuietHoursConfig {
  final bool enabled;
  final int startHour; // e.g. 22 (10 PM)
  final int startMinute;
  final int endHour;   // e.g. 7 (7 AM)
  final int endMinute;
  final bool silentDeliveryOnly; // Deliver without sound/vibration instead of deferring

  const QuietHoursConfig({
    this.enabled = true,
    this.startHour = 22,
    this.startMinute = 0,
    this.endHour = 7,
    this.endMinute = 0,
    this.silentDeliveryOnly = false,
  });

  bool isInQuietHours(DateTime time) {
    if (!enabled) return false;

    final currentMinutes = time.hour * 60 + time.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    if (startMinutes <= endMinutes) {
      // Quiet hours within the same day
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    } else {
      // Quiet hours spanning overnight (e.g., 22:00 to 07:00)
      return currentMinutes >= startMinutes || currentMinutes < endMinutes;
    }
  }

  DateTime calculateQuietHoursEnd(DateTime time) {
    final nextEnd = DateTime(
      time.year,
      time.month,
      time.day,
      endHour,
      endMinute,
    );
    if (nextEnd.isAfter(time)) {
      return nextEnd;
    }
    // If end time already passed today, it ends tomorrow
    return nextEnd.add(const Duration(days: 1));
  }
}

/// Notification user preferences (NOTIF-003, NOTIF-011).
class NotificationUserPreferences {
  final NotificationDeliveryMode deliveryMode;
  final NotificationPreviewStyle previewStyle;
  final QuietHoursConfig quietHours;
  final int maxPerHour;
  final int maxPerDay;
  final Set<NotificationCategory> enabledCategories;
  final bool allowUrgentBypass;

  const NotificationUserPreferences({
    this.deliveryMode = NotificationDeliveryMode.all,
    this.previewStyle = NotificationPreviewStyle.detailed,
    this.quietHours = const QuietHoursConfig(),
    this.maxPerHour = 10,
    this.maxPerDay = 50,
    this.enabledCategories = const {
      NotificationCategory.chat,
      NotificationCategory.reminder,
      NotificationCategory.alarm,
      NotificationCategory.achievement,
      NotificationCategory.system,
    },
    this.allowUrgentBypass = true,
  });

  NotificationUserPreferences copyWith({
    NotificationDeliveryMode? deliveryMode,
    NotificationPreviewStyle? previewStyle,
    QuietHoursConfig? quietHours,
    int? maxPerHour,
    int? maxPerDay,
    Set<NotificationCategory>? enabledCategories,
    bool? allowUrgentBypass,
  }) {
    return NotificationUserPreferences(
      deliveryMode: deliveryMode ?? this.deliveryMode,
      previewStyle: previewStyle ?? this.previewStyle,
      quietHours: quietHours ?? this.quietHours,
      maxPerHour: maxPerHour ?? this.maxPerHour,
      maxPerDay: maxPerDay ?? this.maxPerDay,
      enabledCategories: enabledCategories ?? this.enabledCategories,
      allowUrgentBypass: allowUrgentBypass ?? this.allowUrgentBypass,
    );
  }
}

/// Analytics interaction record for notifications (NOTIF-018).
class NotificationAnalyticsEvent {
  final String id;
  final String? reminderId;
  final String eventType; // scheduled, delivered, opened, dismissed, suppressed, actionTapped
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  const NotificationAnalyticsEvent({
    required this.id,
    this.reminderId,
    required this.eventType,
    required this.timestamp,
    this.metadata = const {},
  });
}

/// App events mapped to standardized notifications (NOTIF-017).
enum AppNotificationEvent {
  waifuMessageReceived,
  streakExpiringWarning,
  hydrationCheckIn,
  morningWakeUpAlarm,
  achievementUnlocked,
  securityWarning,
}

/// Notification template specification for event-to-notification mapping (NOTIF-017).
class NotificationTemplate {
  final AppNotificationEvent event;
  final String defaultTitle;
  final String bodyTemplate;
  final NotificationCategory category;
  final NotificationPriority priority;
  final String channelId;

  const NotificationTemplate({
    required this.event,
    required this.defaultTitle,
    required this.bodyTemplate,
    required this.category,
    required this.priority,
    required this.channelId,
  });
}

/// Notification Group Container (NOTIF-001, NOTIF-019).
class NotificationGroupBucket {
  final String groupId;
  final List<InAppNotification> items;
  static const int maxGroupStack = 5;

  NotificationGroupBucket({
    required this.groupId,
    List<InAppNotification>? items,
  }) : items = items ?? [];

  void add(InAppNotification item) {
    // NOTIF-001: Deduplicate identical IDs in stack
    items.removeWhere((existing) => existing.id == item.id);
    items.add(item);
    if (items.length > maxGroupStack) {
      items.removeAt(0); // Evict oldest
    }
  }

  String buildSummaryText() {
    if (items.isEmpty) return 'No notifications';
    if (items.length == 1) return items.first.title;
    return '${items.length} new updates in $groupId';
  }
}

/// Coordinator for push notifications, scheduled reminders, user preferences,
/// channel consistency, and quiet-hours enforcement (NOTIF-001 through NOTIF-020).
class NotificationReminderCoordinator {
  NotificationReminderCoordinator._() {
    _initializeDefaultChannels();
    _initializeDefaultTemplates();
  }

  static final NotificationReminderCoordinator instance =
      NotificationReminderCoordinator._();

  static const String _tag = 'NotificationReminderCoordinator';

  // App lifecycle state (NOTIF-009)
  bool isForeground = false;

  // OS Notification permission status (NOTIF-007, NOTIF-013)
  NotificationPermissionStatus permissionStatus =
      NotificationPermissionStatus.granted;

  // User preferences (NOTIF-003, NOTIF-011)
  NotificationUserPreferences _preferences = const NotificationUserPreferences();
  NotificationUserPreferences get preferences => _preferences;

  void updatePreferences(NotificationUserPreferences newPreferences) {
    _preferences = newPreferences;
    AppLogger.info(_tag, 'Notification preferences updated');
  }

  // Channel registry (NOTIF-004)
  final Map<String, NotificationChannelSpec> _channelRegistry = {};
  Map<String, NotificationChannelSpec> get channelRegistry =>
      Map.unmodifiable(_channelRegistry);

  // Grouped notifications bucket (NOTIF-001, NOTIF-019)
  final Map<String, NotificationGroupBucket> _groupBuckets = {};
  Map<String, NotificationGroupBucket> get groupBuckets =>
      Map.unmodifiable(_groupBuckets);

  // Scheduled reminders registry (NOTIF-002, NOTIF-010)
  final Map<String, ScheduledReminder> _scheduledReminders = {};
  final Map<String, String> _idempotencyKeys = {}; // key -> reminderId (NOTIF-012)
  Map<String, ScheduledReminder> get scheduledReminders =>
      Map.unmodifiable(_scheduledReminders);

  // Rate limiting / alert debouncing timestamps (NOTIF-006)
  final Map<String, DateTime> _lastAlertTimestamps = {};
  final List<DateTime> _deliveredTimestampsInCurrentHour = [];

  // Event to Notification Templates (NOTIF-017)
  final Map<AppNotificationEvent, NotificationTemplate> _templates = {};

  // Analytics history (NOTIF-018)
  final List<NotificationAnalyticsEvent> _analyticsEvents = [];
  List<NotificationAnalyticsEvent> get analyticsEvents =>
      List.unmodifiable(_analyticsEvents);

  // In-app notification stream controller for UI fallback (NOTIF-007, NOTIF-009)
  final StreamController<InAppNotification> _inAppNotificationStream =
      StreamController<InAppNotification>.broadcast();
  Stream<InAppNotification> get onInAppNotification =>
      _inAppNotificationStream.stream;

  /// Reset internal state for test isolation.
  void reset() {
    isForeground = false;
    permissionStatus = NotificationPermissionStatus.granted;
    _preferences = const NotificationUserPreferences();
    _groupBuckets.clear();
    _scheduledReminders.clear();
    _idempotencyKeys.clear();
    _lastAlertTimestamps.clear();
    _deliveredTimestampsInCurrentHour.clear();
    _analyticsEvents.clear();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-004: Standardized notification channel initialization across OS versions
  // ───────────────────────────────────────────────────────────────────────────
  void _initializeDefaultChannels() {
    _registerChannel(const NotificationChannelSpec(
      id: 'channel_alarms',
      name: 'Alarms & Wake Up',
      description: 'Critical wake-up alarms and urgent prompts',
      importance: 5, // High / Heads-up
      enableVibration: true,
      playSound: true,
    ));

    _registerChannel(const NotificationChannelSpec(
      id: 'channel_chat',
      name: 'Waifu Messages',
      description: 'Direct companion messages and chat updates',
      importance: 4,
      enableVibration: true,
      playSound: true,
    ));

    _registerChannel(const NotificationChannelSpec(
      id: 'channel_reminders',
      name: 'Reminders & Routine',
      description: 'Daily routine checks, streak alerts, and habits',
      importance: 3,
      enableVibration: true,
      playSound: true,
    ));

    _registerChannel(const NotificationChannelSpec(
      id: 'channel_system',
      name: 'System & Security',
      description: 'Account security and sync notifications',
      importance: 3,
      enableVibration: false,
      playSound: false,
    ));

    _registerChannel(const NotificationChannelSpec(
      id: 'channel_promos',
      name: 'Updates & Announcements',
      description: 'Feature announcements and rewards',
      importance: 2,
      enableVibration: false,
      playSound: false,
    ));
  }

  void _registerChannel(NotificationChannelSpec channel) {
    _channelRegistry[channel.id] = channel;
  }

  String resolveChannelForCategory(NotificationCategory category, NotificationPriority priority) {
    if (priority == NotificationPriority.urgent) {
      return 'channel_alarms';
    }
    return switch (category) {
      NotificationCategory.alarm => 'channel_alarms',
      NotificationCategory.chat => 'channel_chat',
      NotificationCategory.reminder => 'channel_reminders',
      NotificationCategory.system => 'channel_system',
      NotificationCategory.achievement => 'channel_reminders',
      NotificationCategory.promotional => 'channel_promos',
    };
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-014: Content sanitization and length formatting
  // ───────────────────────────────────────────────────────────────────────────
  ({String title, String body}) sanitizeContent({
    required String rawTitle,
    required String rawBody,
    int maxTitleLength = 80,
    int maxBodyLength = 250,
  }) {
    // Remove HTML tags, markdown links, control chars
    final stripRegex = RegExp(r'<[^>]*>|[\x00-\x1F\x7F]');
    var cleanTitle = rawTitle.replaceAll(stripRegex, '').trim();
    var cleanBody = rawBody.replaceAll(stripRegex, '').trim();

    if (cleanTitle.length > maxTitleLength) {
      cleanTitle = '${cleanTitle.substring(0, maxTitleLength - 3)}...';
    }
    if (cleanBody.length > maxBodyLength) {
      cleanBody = '${cleanBody.substring(0, maxBodyLength - 3)}...';
    }

    return (title: cleanTitle, body: cleanBody);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-011: Preview privacy style formatting
  // ───────────────────────────────────────────────────────────────────────────
  ({String title, String body}) formatPreviewContent({
    required String title,
    required String body,
    NotificationPreviewStyle? previewStyle,
  }) {
    final style = previewStyle ?? _preferences.previewStyle;
    return switch (style) {
      NotificationPreviewStyle.detailed => (title: title, body: body),
      NotificationPreviewStyle.titleOnly => (title: title, body: 'New notification available'),
      NotificationPreviewStyle.private => (title: 'Waifu Assistant', body: 'New message received'),
    };
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-003, NOTIF-005, NOTIF-016, NOTIF-020: Timing and quiet-hours evaluation
  // ───────────────────────────────────────────────────────────────────────────
  ({bool canDeliverNow, DateTime? deferredTime, bool deliverSilently, String reason})
      evaluateDeliveryTiming({
    required DateTime targetTime,
    NotificationPriority priority = NotificationPriority.normal,
    NotificationCategory category = NotificationCategory.reminder,
  }) {
    // Check if category is enabled in user settings (NOTIF-011)
    if (!_preferences.enabledCategories.contains(category)) {
      return (
        canDeliverNow: false,
        deferredTime: null,
        deliverSilently: false,
        reason: 'Category $category is disabled in user preferences',
      );
    }

    // Check delivery mode (NOTIF-003)
    if (_preferences.deliveryMode == NotificationDeliveryMode.none) {
      return (
        canDeliverNow: false,
        deferredTime: null,
        deliverSilently: false,
        reason: 'All notifications are disabled in user settings',
      );
    }

    if (_preferences.deliveryMode == NotificationDeliveryMode.urgentOnly &&
        priority != NotificationPriority.urgent) {
      return (
        canDeliverNow: false,
        deferredTime: null,
        deliverSilently: false,
        reason: 'Only urgent notifications are permitted by user',
      );
    }

    // Urgent notifications bypass quiet hours and frequency throttling (NOTIF-016)
    if (priority == NotificationPriority.urgent && _preferences.allowUrgentBypass) {
      return (
        canDeliverNow: true,
        deferredTime: null,
        deliverSilently: false,
        reason: 'Urgent priority bypasses quiet hours and throttling',
      );
    }

    // Quiet hours evaluation (NOTIF-003, NOTIF-020)
    if (_preferences.quietHours.isInQuietHours(targetTime)) {
      if (_preferences.quietHours.silentDeliveryOnly) {
        return (
          canDeliverNow: true,
          deferredTime: null,
          deliverSilently: true,
          reason: 'In quiet hours: delivered silently without sound or vibration',
        );
      } else {
        final deferUntil = _preferences.quietHours.calculateQuietHoursEnd(targetTime);
        return (
          canDeliverNow: false,
          deferredTime: deferUntil,
          deliverSilently: false,
          reason: 'Deferred until quiet hours conclude at $deferUntil',
        );
      }
    }

    return (
      canDeliverNow: true,
      deferredTime: null,
      deliverSilently: false,
      reason: 'Normal delivery allowed',
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-006: Spam and noisy alert debouncing / rate limiting
  // ───────────────────────────────────────────────────────────────────────────
  bool shouldThrottleAlert({
    required String alertKey,
    Duration cooldown = const Duration(seconds: 30),
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    // Check key cooldown
    final lastTime = _lastAlertTimestamps[alertKey];
    if (lastTime != null) {
      if (currentTime.difference(lastTime) < cooldown) {
        AppLogger.warn(_tag, 'Alert for $alertKey throttled: cooldown active');
        return true;
      }
    }

    // Check hourly frequency cap (NOTIF-003)
    _deliveredTimestampsInCurrentHour.removeWhere(
      (ts) => currentTime.difference(ts) > const Duration(hours: 1),
    );
    if (_deliveredTimestampsInCurrentHour.length >= _preferences.maxPerHour) {
      AppLogger.warn(_tag, 'Hourly notification frequency cap reached');
      return true;
    }

    _lastAlertTimestamps[alertKey] = currentTime;
    _deliveredTimestampsInCurrentHour.add(currentTime);
    return false;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-002, NOTIF-010, NOTIF-012: Scheduled Reminders with Idempotency
  // ───────────────────────────────────────────────────────────────────────────
  ScheduledReminder scheduleReminder({
    required String id,
    String? idempotencyKey,
    required String title,
    required String body,
    required DateTime scheduledTime,
    NotificationCategory category = NotificationCategory.reminder,
    NotificationPriority priority = NotificationPriority.normal,
    bool requiresExactAlarm = false,
    Map<String, dynamic>? payload,
  }) {
    // NOTIF-012: Check idempotency key to prevent duplicates on action retries
    if (idempotencyKey != null) {
      final existingId = _idempotencyKeys[idempotencyKey];
      if (existingId != null) {
        final existingReminder = _scheduledReminders[existingId];
        if (existingReminder != null) {
          AppLogger.info(_tag, 'Duplicate reminder suppressed via idempotency key: $idempotencyKey');
          return existingReminder;
        }
      }
    }

    final sanitized = sanitizeContent(rawTitle: title, rawBody: body);

    final timing = evaluateDeliveryTiming(
      targetTime: scheduledTime,
      priority: priority,
      category: category,
    );

    final reminder = ScheduledReminder(
      id: id,
      idempotencyKey: idempotencyKey,
      title: sanitized.title,
      body: sanitized.body,
      scheduledTime: scheduledTime,
      category: category,
      priority: priority,
      requiresExactAlarm: requiresExactAlarm,
      payload: payload,
      status: timing.canDeliverNow ? ReminderStatus.pending : ReminderStatus.deferred,
      deferredUntil: timing.deferredTime,
    );

    _scheduledReminders[id] = reminder;
    if (idempotencyKey != null) {
      _idempotencyKeys[idempotencyKey] = id;
    }

    _recordAnalytics(NotificationAnalyticsEvent(
      id: 'analytics_${reminder.id}',
      reminderId: reminder.id,
      eventType: 'scheduled',
      timestamp: DateTime.now(),
      metadata: {'requiresExactAlarm': requiresExactAlarm, 'timingReason': timing.reason},
    ));

    return reminder;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-002: Process missed or delayed notifications after app restart / wake
  // ───────────────────────────────────────────────────────────────────────────
  List<ScheduledReminder> processMissedReminders(DateTime currentTime) {
    final missed = <ScheduledReminder>[];

    for (final reminder in _scheduledReminders.values) {
      if (reminder.status == ReminderStatus.pending &&
          reminder.scheduledTime.isBefore(currentTime)) {
        reminder.status = ReminderStatus.missed;
        missed.add(reminder);

        _recordAnalytics(NotificationAnalyticsEvent(
          id: 'missed_${reminder.id}',
          reminderId: reminder.id,
          eventType: 'missed',
          timestamp: currentTime,
          metadata: {'scheduledTime': reminder.scheduledTime.toIso8601String()},
        ));
      }
    }

    return missed;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-001, NOTIF-007, NOTIF-009, NOTIF-019: Delivery & Group Stacking
  // ───────────────────────────────────────────────────────────────────────────
  InAppNotification deliverNotification({
    required String id,
    required String title,
    required String body,
    String groupId = 'default_group',
    NotificationCategory category = NotificationCategory.reminder,
    NotificationPriority priority = NotificationPriority.normal,
    Map<String, dynamic>? payload,
  }) {
    // Check permission status (NOTIF-007, NOTIF-013)
    final isPermissionDenied = permissionStatus == NotificationPermissionStatus.denied ||
        permissionStatus == NotificationPermissionStatus.permanentlyDenied;

    final sanitized = sanitizeContent(rawTitle: title, rawBody: body);
    final preview = formatPreviewContent(
      title: sanitized.title,
      body: sanitized.body,
    );

    final notification = InAppNotification(
      id: id,
      title: preview.title,
      body: preview.body,
      category: category,
      priority: priority,
      payload: payload,
      timestamp: DateTime.now(),
    );

    // Update group bucket (NOTIF-001, NOTIF-019)
    final bucket = _groupBuckets.putIfAbsent(
      groupId,
      () => NotificationGroupBucket(groupId: groupId),
    );
    bucket.add(notification);

    // Fallback: If permission is denied or app is in foreground, dispatch to in-app stream
    if (isPermissionDenied || isForeground) {
      _inAppNotificationStream.add(notification);
      AppLogger.info(_tag, 'Notification $id dispatched via in-app banner (denied or foreground)');
    }

    _recordAnalytics(NotificationAnalyticsEvent(
      id: 'delivered_${notification.id}',
      reminderId: notification.id,
      eventType: 'delivered',
      timestamp: DateTime.now(),
      metadata: {
        'isForeground': isForeground,
        'permissionDenied': isPermissionDenied,
        'groupId': groupId,
      },
    ));

    return notification;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-015: Payload validation and expiration check
  // ───────────────────────────────────────────────────────────────────────────
  bool validateNotificationPayload(
    NotificationPayload payload, {
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    if (payload.isExpired(currentTime)) {
      AppLogger.warn(_tag, 'Stale notification payload rejected: expired at ${payload.expiresAt}');
      return false;
    }
    if (payload.route.isEmpty) {
      AppLogger.warn(_tag, 'Invalid notification payload: empty target route');
      return false;
    }
    return true;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-017: Strongly-typed event-to-notification mapping registry
  // ───────────────────────────────────────────────────────────────────────────
  void _initializeDefaultTemplates() {
    _templates[AppNotificationEvent.waifuMessageReceived] = const NotificationTemplate(
      event: AppNotificationEvent.waifuMessageReceived,
      defaultTitle: 'Waifu is thinking of you',
      bodyTemplate: '{name} sent you a message: {message}',
      category: NotificationCategory.chat,
      priority: NotificationPriority.high,
      channelId: 'channel_chat',
    );

    _templates[AppNotificationEvent.morningWakeUpAlarm] = const NotificationTemplate(
      event: AppNotificationEvent.morningWakeUpAlarm,
      defaultTitle: 'Good morning!',
      bodyTemplate: 'Time to rise and shine! Today has great things in store.',
      category: NotificationCategory.alarm,
      priority: NotificationPriority.urgent,
      channelId: 'channel_alarms',
    );

    _templates[AppNotificationEvent.streakExpiringWarning] = const NotificationTemplate(
      event: AppNotificationEvent.streakExpiringWarning,
      defaultTitle: 'Streak in Danger!',
      bodyTemplate: 'Your streak will reset in 2 hours. Tap to complete today\'s routine.',
      category: NotificationCategory.reminder,
      priority: NotificationPriority.high,
      channelId: 'channel_reminders',
    );
  }

  ({String title, String body, NotificationCategory category, NotificationPriority priority})
      buildFromTemplate(
    AppNotificationEvent event, {
    Map<String, String> variables = const {},
    DateTime? now,
  }) {
    final template = _templates[event];
    if (template == null) {
      return (
        title: 'New Update',
        body: 'You have a new alert',
        category: NotificationCategory.system,
        priority: NotificationPriority.normal,
      );
    }

    var renderedBody = template.bodyTemplate;
    for (final entry in variables.entries) {
      renderedBody = renderedBody.replaceAll('{${entry.key}}', entry.value);
    }

    final hour = (now ?? DateTime.now()).hour;
    final isMorning = hour >= 5 && hour <= 11;
    return (
      title: event == AppNotificationEvent.morningWakeUpAlarm && !isMorning
          ? 'Wake-up reminder'
          : template.defaultTitle,
      body: renderedBody,
      category: template.category,
      priority: template.priority,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // NOTIF-018: Analytics recordkeeping
  // ───────────────────────────────────────────────────────────────────────────
  void recordAnalytics(NotificationAnalyticsEvent event) {
    _recordAnalytics(event);
  }

  void _recordAnalytics(NotificationAnalyticsEvent event) {
    if (_analyticsEvents.length >= 200) {
      _analyticsEvents.removeAt(0);
    }
    _analyticsEvents.add(event);
  }

  void dispose() {
    _inAppNotificationStream.close();
  }
}

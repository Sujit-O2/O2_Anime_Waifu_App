import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/notifications/notification_policy.dart';
import 'package:anime_waifu/services/notifications_email/smart_notification_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// ProactiveEngineService — startup-level proactive AI.
///
/// Replaces the basic ProactiveAIService with context-aware triggers:
///
///   • Idle detection   — no chat in N minutes → reach out
///   • Time-of-day      — morning/night greetings
///   • Streak guard     — warn before streak breaks
///   • Mood shift       — respond to personality trait changes
///   • Task nudge       — remind about incomplete tasks
///   • Study/focus      — detect long sessions, suggest break
///   • Win-back         — reach out after a long absence (P2/P9)
///
/// SAFETY-013 / NOTIF-020: every OS notification is gated by
/// [NotificationPolicy] — consent, quiet hours, sleep mode, foreground state.
/// In-app listeners still receive messages while the app is open, because that
/// is not an interruption.
///
/// Usage:
///ProactiveEngineService.instance.start();   // call once in main
///ProactiveEngineService.instance.dispose(); // call on app close
/// ─────────────────────────────────────────────────────────────────────────────
class ProactiveEngineService with WidgetsBindingObserver {
  static final ProactiveEngineService instance = ProactiveEngineService._();
  ProactiveEngineService._();

  // ── Config ─────────────────────────────────────────────────────────────────
  static const _idleThresholdMin = 45; // minutes before idle message
  static const _minGapMin = 30; // min gap between any proactive msg
  static const _checkIntervalSec = 60; // how often we check conditions

  // Random interval config (0-3 hours)
  static const _minIntervalHours = 0.5;
  static const _maxIntervalHours = 3;
  static const _randomIntervalKey = 'proactive_random_enabled';
  static const _nextMsgTimeKey = 'pe2_next_msg_time';

  /// Triggers that are allowed at most once per day. The rest are throttled by
  /// [_minGapMin] plus a shared OS-notification cooldown.
  static const Set<String> _dailyTriggers = <String>{
    'morning',
    'night',
    'streakGuard',
    'moodShift',
    'taskNudge',
  };

  // ── Prefs keys ─────────────────────────────────────────────────────────────
  static const _lastMsgKey = 'pe2_last_msg_ms';
  static const _lastChatKey = 'pe2_last_chat_ms';
  static const _morningDoneKey = 'pe2_morning_done_date';
  static const _nightDoneKey = 'pe2_night_done_date';
  static const _streakWarnKey = 'pe2_streak_warn_date';
  static const _osNotifClaimPrefix = 'pe2_os_notif_';
  static const _osNotifCooldownKey = 'pe2_os_notif_last_ms';
  static const _winBackClaimPrefix = 'pe2_winback_';
  static const _recentMessagesKey = 'pe2_recent_messages';
  static const _recentMessageLimit = 6;

  /// A companion nudge must never be more intrusive than the app's own
  /// `NotifChannels.proactive` channel: visible in the tray with the signature
  /// sound, but no heads-up, no vibration, no `Importance.max` interruption.
  /// `max` is reserved for alarms/calls (`NotifChannels.reminder`).
  static const Importance osNotificationImportance =
      Importance.defaultImportance;
  static const Priority osNotificationPriority = Priority.defaultPriority;
  static const Duration osNotificationCooldown = Duration(minutes: 30);

  // ── State ──────────────────────────────────────────────────────────────────
  Timer? _timer;
  bool _running = false;
  bool _startupSuppress = true;
  bool _checkInFlight = false;
  bool _appInForeground = false;
  final _rng = Random();

  /// Counters that make the gate observable (tests + diagnostics).
  int osNotificationsPosted = 0;
  int osNotificationsSuppressed = 0;
  int osNotificationsDeduplicated = 0;
  NotificationBlockReason? lastBlockReason;

  /// Test seam: when set it replaces the platform `show()` call so the gating
  /// can be asserted without a real notification plugin.
  @visibleForTesting
  ProactiveOsNotificationSink? osNotificationSink;

  /// Callbacks invoked when a proactive message should be shown.
  /// Multiple listeners supported (e.g. chat screen + dashboard).
  final List<void Function(String message, ProactiveTrigger trigger)>
  _listeners = [];

  /// Add a listener. Returns a function to remove it.
  void Function() addListener(void Function(String, ProactiveTrigger) cb) {
    _listeners.add(cb);
    return () => _listeners.remove(cb);
  }

  /// Legacy single-callback setter — kept for backward compat.
  set onMessage(void Function(String, ProactiveTrigger)? cb) {
    _listeners.clear();
    if (cb != null) _listeners.add(cb);
  }

  // ── Notifications ──────────────────────────────────────────────────────────
  final _notif = FlutterLocalNotificationsPlugin();
  bool _notifReady = false;

  String get _channelId => '${WaifuProfiles.current.id}_checkin_v3';
  String get _channelName => '${WaifuProfiles.current.name} Messages';

  Future<void> _initNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initSettings = InitializationSettings(android: android, iOS: ios);
    try {
      await _notif.initialize(settings: initSettings);

      final androidPlugin = _notif
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      // Android never updates an existing channel in place, so the previous
      // `Importance.max` channel is deleted and a new id carries the new level.
      await _deleteLegacyChannels(androidPlugin);

      final channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'Proactive messages from ${WaifuProfiles.current.name}',
        importance: osNotificationImportance,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('dar'),
        enableVibration: false,
        enableLights: false,
      );

      await androidPlugin?.createNotificationChannel(channel);
      _notifReady = true;
    } catch (e, st) {
      _notifReady = false;
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[ProactiveEngine] Notification init failed: $e\n$st',
        );
    }
  }

  /// Rebuilds persona-dependent notification state after the selected
  /// companion changes. Android notification channels are immutable, so each
  /// persona gets its own channel id; cached artwork must also be discarded.
  Future<void> refreshPersonaAppearance() async {
    _cachedLargeIcon = null;
    _cachedBigPicture = null;
    _notifReady = false;
    await _initNotifications();
  }

  Future<void> _deleteLegacyChannels(
    AndroidFlutterLocalNotificationsPlugin? androidPlugin,
  ) async {
    if (androidPlugin == null) return;
    for (final id in <String>[
      '${WaifuProfiles.current.id}_checkin',
      '${WaifuProfiles.current.id}_checkin_v1',
      '${WaifuProfiles.current.id}_checkin_v2',
    ]) {
      try {
        await androidPlugin.deleteNotificationChannel(channelId: id);
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[ProactiveEngine] Legacy channel delete failed ($id): $e',
          );
      }
    }
  }

  // ── Public API ─────────────────────────────────────────────────────────────
  Future<void> start() async {
    if (_running) return;
    _running = true;
    await _initNotifications();
    try {
      WidgetsBinding.instance.addObserver(this);
      _appInForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ProactiveEngine] Lifecycle observer: $e');
    }
    _timer = Timer.periodic(
      const Duration(seconds: _checkIntervalSec),
      (_) => _check(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appInForeground = state == AppLifecycleState.resumed;
    if (_appInForeground) {
      // Refreshes the win-back clock so "away for 20h" is measured from real
      // foreground time, not just from the last cold start.
      safeUnawaited(
        () => SmartNotificationService.instance.recordUserForeground(),
        context: 'ProactiveEngine.recordUserForeground',
      );
    }
  }

  void dispose() {
    _timer?.cancel();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (e) {
      // Binding already torn down — nothing to detach.
    }
    _running = false;
    _startupSuppress = true;
  }

  /// Manually trigger a check — called from main.dart's proactive tick.
  Future<void> checkNow() => _check();

  /// Call this every time the user sends a chat message.
  Future<void> recordUserChat() async {
    final p = PrefsCache.instance;
    await p.setInt(_lastChatKey, DateTime.now().millisecondsSinceEpoch);
  }

  // ── Core check loop ────────────────────────────────────────────────────────
  Future<void> _check() async {
    if (!_running) return;
    // A timer tick and a foreground tick can overlap; without this the same
    // trigger would pass the "already done today?" check twice and notify
    // twice (NOTIF-012).
    if (_checkInFlight) return;
    _checkInFlight = true;
    try {
      if (_startupSuppress) {
        _startupSuppress = false;
        return;
      }
      await _runCheck();
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ProactiveEngine] Check failed: $e\n$st');
    } finally {
      _checkInFlight = false;
    }
  }

  Future<void> _runCheck() async {
    final p = PrefsCache.instance;
    final now = await NotificationPolicy.currentTime();

    // The user's master "Proactive AI" switch: off means nothing is generated,
    // in-app or in the tray.
    if (!NotificationPolicy.kindEnabled(NotificationKind.proactive)) return;

    final sent = await _runProactiveCheck(p, now);
    // Win-back only when the regular engine had nothing to say, so a user never
    // receives two nudges back to back.
    if (sent) return;
    await _deliverWinBack(now);
  }

  /// Returns true when a message was delivered this cycle.
  Future<bool> _runProactiveCheck(SharedPreferences p, DateTime now) async {
    final hour = now.hour;

    // Read last message time once at the start to avoid TOCTOU races
    final lastMsgMs = p.getInt(_lastMsgKey) ?? 0;
    final gapMin = now
        .difference(DateTime.fromMillisecondsSinceEpoch(lastMsgMs))
        .inMinutes;

    // Pre-compute today string once for all daily checks
    final today = NotificationPolicy.dayKey(now);

    // ── Always check priority messages first (morning, night, streak, idle)
    if (gapMin >= _minGapMin) {
      // ── Priority 1: Morning greeting (7–9 AM, once per day) ─────────────
      if (hour >= 7 && hour < 9) {
        final doneDate = p.getString(_morningDoneKey) ?? '';
        if (doneDate != today) {
          final delivered = await _send(
            p,
            _morningMessage(p),
            ProactiveTrigger.morning,
            now: now,
          );
          // Only burn the daily slot when the user actually got the message.
          if (delivered) await p.setString(_morningDoneKey, today);
          return delivered;
        }
      }

      // ── Priority 2: Night check-in (22–23, once per day) ────────────────
      // 22:00–23:00 sits inside the default quiet hours, so this normally
      // reaches the user in-app only (SAFETY-013).
      if (hour >= 22 && hour < 23) {
        final doneDate = p.getString(_nightDoneKey) ?? '';
        if (doneDate != today) {
          final delivered = await _send(
            p,
            _nightMessage(p),
            ProactiveTrigger.night,
            now: now,
          );
          if (delivered) await p.setString(_nightDoneKey, today);
          return delivered;
        }
      }

      // ── Priority 3: Streak guard (warn if streak at risk) ───────────────
      final streak = AffectionService.instance.streakDays;
      if (streak > 2) {
        final warnDate = p.getString(_streakWarnKey) ?? '';
        if (warnDate != today && hour >= 20) {
          final delivered = await _send(
            p,
            '🔥 Your $streak-day streak is at risk! Chat with me before midnight to keep it alive, darling.',
            ProactiveTrigger.streakGuard,
            now: now,
          );
          if (delivered) await p.setString(_streakWarnKey, today);
          return delivered;
        }
      }

      // ── Priority 4: Idle detection ───────────────────────────────────────
      final lastChatMs = p.getInt(_lastChatKey) ?? 0;
      final idleMin = now
          .difference(DateTime.fromMillisecondsSinceEpoch(lastChatMs))
          .inMinutes;
      if (idleMin >= _idleThresholdMin) {
        return _send(
          p,
          _idleMessage(idleMin, p),
          ProactiveTrigger.idle,
          now: now,
        );
      }

      // ── Priority 5: Mood-based message ───────────────────────────────────
      try {
        final mood = PersonalityEngine.instance.mood;
        if (mood == WaifuMood.jealous || mood == WaifuMood.sad) {
          return await _send(
            p,
            _moodMessage(mood, p),
            ProactiveTrigger.moodShift,
            now: now,
          );
        }
      } catch (e) {
        // PersonalityEngine not ready yet — skip mood check
      }

      // ── Priority 6: Task nudge ────────────────────────────────────────────
      final tasks = p.getStringList('los_tasks') ?? [];
      final pending = tasks.where((t) => !t.endsWith('|||1')).length;
      if (pending > 0 && hour >= 18) {
        return _send(
          p,
          "📋 You still have $pending task${pending > 1 ? 's' : ''} pending today. Want to knock them out together?",
          ProactiveTrigger.taskNudge,
          now: now,
        );
      }
    }

    // ── Random interval check — fires alongside priority checks ──────────
    // Only fire random messages if no priority message was sent this cycle
    // Reuse gapMin from above (read once at start to avoid TOCTOU)
    final useRandom =
        (p.getBool(_randomIntervalKey) ?? true) &&
        NotificationPolicy.proactiveRandomEnabled;
    if (useRandom && gapMin >= _minGapMin) {
      final nextMsgTime = p.getInt(_nextMsgTimeKey) ?? 0;
      if (nextMsgTime == 0) {
        final hours =
            _minIntervalHours +
            _rng.nextDouble() * (_maxIntervalHours - _minIntervalHours);
        final nextTime = now.add(Duration(minutes: (hours * 60).round()));
        await p.setInt(_nextMsgTimeKey, nextTime.millisecondsSinceEpoch);
      } else if (now.millisecondsSinceEpoch >= nextMsgTime) {
        final delivered = await _send(
          p,
          _randomCheckInMessage(now, p),
          ProactiveTrigger.randomCheckIn,
          now: now,
        );
        final nextHours =
            _minIntervalHours +
            _rng.nextDouble() * (_maxIntervalHours - _minIntervalHours);
        final nextTime = now.add(Duration(minutes: (nextHours * 60).round()));
        await p.setInt(_nextMsgTimeKey, nextTime.millisecondsSinceEpoch);
        return delivered;
      }
    }
    return false;
  }

  /// Win-back engine (P2/P9). Returns true when a nudge was delivered so the
  /// regular proactive check skips this cycle (one interruption at a time).
  Future<bool> _deliverWinBack(DateTime now) async {
    final service = SmartNotificationService.instance;
    final plan = await service.planWinBackNudge(
      appInForeground: _appInForeground,
      now: now,
    );
    if (plan == null) return false;

    // Shares the OS cooldown with the other nudges so a win-back cannot stack
    // up right behind a morning greeting.
    if (!await NotificationPolicy.claimWithCooldown(
      _osNotifCooldownKey,
      osNotificationCooldown,
      now: now,
    )) {
      osNotificationsDeduplicated++;
      return false;
    }
    final claimKey =
        '$_winBackClaimPrefix${plan.kind.name}_${NotificationPolicy.dayKey(now)}';
    if (!await NotificationPolicy.claimOncePerDay(claimKey, now: now)) {
      osNotificationsDeduplicated++;
      await NotificationPolicy.releaseClaim(_osNotifCooldownKey);
      return false;
    }
    final posted = await _postOsNotification(
      title: plan.title,
      body: plan.body,
      trigger: plan.kind == NotificationKind.winBackStreak
          ? ProactiveTrigger.streakGuard
          : ProactiveTrigger.randomCheckIn,
      claimKey: claimKey,
    );
    if (!posted) {
      await NotificationPolicy.releaseClaim(_osNotifCooldownKey);
      return false;
    }
    if (plan.kind == NotificationKind.winBackStreak) {
      await service.markStreakReminderSent();
    } else {
      await service.markCheckInSent();
    }
    return true;
  }

  // ── Large icon cache (loaded once, reused for every notification) ─────────
  Uint8List? _cachedLargeIcon;

  Future<void> _loadLargeIcon() async {
    if (_cachedLargeIcon != null) return;
    try {
      ByteData data;
      try {
        data = await rootBundle.load(WaifuProfiles.current.avatar);
      } catch (e) {
        data = await rootBundle.load(WaifuProfiles.current.avatar);
      }
      _cachedLargeIcon = data.buffer.asUint8List();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[ProactiveEngine] Failed to load large icon: $e',
        );
    }
  }

  // ── Big picture cache (notification.gif for expanded notification) ────────
  Uint8List? _cachedBigPicture;

  Future<void> _loadBigPicture() async {
    if (_cachedBigPicture != null) return;
    try {
      final data = await rootBundle.load(WaifuProfiles.current.notificationGif);
      _cachedBigPicture = data.buffer.asUint8List();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[ProactiveEngine] Failed to load big picture: $e',
        );
    }
  }

  // ── Send helpers ───────────────────────────────────────────────────────────
  /// Delivers [msg] and returns whether the user actually received it (an
  /// in-app listener took it, or the OS notification went out). Returning
  /// `false` for a blocked notification is what lets the caller keep its daily
  /// slot instead of silently swallowing the nudge for the whole day.
  ///
  /// K7/timezone: the OS notification is an immediate `show()`, so no
  /// `tz.local` involvement is required here — the quiet-hours decision itself
  /// is time-zone aware (see [NotificationPolicy.currentTime]). A future
  /// `zonedSchedule` must first await
  /// `NotificationService().ensureTimeZoneInitialized()`.
  Future<bool> _send(
    SharedPreferences p,
    String msg,
    ProactiveTrigger trigger, {
    DateTime? now,
  }) async {
    final at = now ?? await NotificationPolicy.currentTime();
    await p.setInt(_lastMsgKey, at.millisecondsSinceEpoch);

    // In-app callbacks (all registered listeners). These are not interruptions:
    // the user is already looking at the app, so they keep working while the
    // OS notification is suppressed.
    var deliveredInApp = false;
    for (final cb in List.of(_listeners)) {
      try {
        cb(msg, trigger);
        deliveredInApp = true;
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[ProactiveEngine] Listener error: $e');
      }
    }

    final posted = await _tryPostOsNotification(msg, trigger, at);
    final delivered = deliveredInApp || posted;
    if (delivered) await _rememberMessage(p, msg);
    if (kDebugMode) AppLogger.debug('Auto', '[ProactiveEngine] $trigger: $msg');
    return delivered;
  }

  /// Runs every interruption boundary before a notification is posted.
  Future<bool> _tryPostOsNotification(
    String msg,
    ProactiveTrigger trigger,
    DateTime now,
  ) async {
    final decision = await NotificationPolicy.resolve(
      NotificationKind.proactive,
      now: now,
      appInForeground: _appInForeground,
    );
    lastBlockReason = decision.reason;
    if (decision.isBlocked) {
      osNotificationsSuppressed++;
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[ProactiveEngine] OS notification suppressed ($trigger): '
              '${decision.reason.name}',
        );
      }
      return false;
    }

    if (_dailyTriggers.contains(trigger.name)) {
      // Every nudge shares one cooldown so two different triggers cannot both
      // land in the tray within the same window (NOTIF-012).
      if (!await NotificationPolicy.claimWithCooldown(
        _osNotifCooldownKey,
        osNotificationCooldown,
        now: now,
      )) {
        osNotificationsDeduplicated++;
        return false;
      }
      final claimKey =
          '$_osNotifClaimPrefix${trigger.name}_${NotificationPolicy.dayKey(now)}';
      if (!await NotificationPolicy.claimOncePerDay(claimKey, now: now)) {
        osNotificationsDeduplicated++;
        await NotificationPolicy.releaseClaim(_osNotifCooldownKey);
        return false;
      }
      final posted = await _postOsNotification(
        title: '${WaifuProfiles.current.name} 💕',
        body: msg,
        trigger: trigger,
        claimKey: claimKey,
      );
      if (!posted) await NotificationPolicy.releaseClaim(_osNotifCooldownKey);
      return posted;
    }

    // Non-daily triggers share a cooldown so an idle nudge and a random
    // check-in cannot stack up in the same tray refresh.
    if (!await NotificationPolicy.claimWithCooldown(
      _osNotifCooldownKey,
      osNotificationCooldown,
      now: now,
    )) {
      osNotificationsDeduplicated++;
      return false;
    }
    return _postOsNotification(
      title: '${WaifuProfiles.current.name} 💕',
      body: msg,
      trigger: trigger,
      claimKey: _osNotifCooldownKey,
    );
  }

  /// Posts the notification. [claimKey] is released whenever the post does not
  /// happen (plugin unavailable, permission denied, platform error) so the slot
  /// can be retried later instead of being burned for the day.
  Future<bool> _postOsNotification({
    required String title,
    required String body,
    required ProactiveTrigger trigger,
    required String claimKey,
  }) async {
    final sink = osNotificationSink;
    if (sink != null) {
      await sink(title, body, trigger);
      osNotificationsPosted++;
      return true;
    }
    if (!_notifReady) {
      await NotificationPolicy.releaseClaim(claimKey);
      return false;
    }
    if (!await NotificationPolicy.osNotificationsAllowed(_notif)) {
      await NotificationPolicy.releaseClaim(claimKey);
      return false;
    }
    try {
      await _loadLargeIcon();
      await _loadBigPicture();

      await _notif.show(
        id: trigger.index,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: buildOsNotificationDetails(body),
        ),
      );
      osNotificationsPosted++;
      return true;
    } catch (e, st) {
      if (kDebugMode) {
        AppLogger.debug(
          'Auto',
          '[ProactiveEngine] Notification post failed: $e\n$st',
        );
      }
      await NotificationPolicy.releaseClaim(claimKey);
      return false;
    }
  }

  /// The OS-level description of a companion nudge. Exposed for tests so the
  /// importance/priority regression is locked down.
  @visibleForTesting
  AndroidNotificationDetails buildOsNotificationDetails(String msg) {
    final w = WaifuProfiles.current;
    final largeIconBytes = _cachedLargeIcon;
    final bigPictureBytes = _cachedBigPicture;
    final largeIconBitmap = largeIconBytes != null
        ? ByteArrayAndroidBitmap(largeIconBytes)
        : null;
    final styleInfo = bigPictureBytes != null
        ? BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bigPictureBytes),
            contentTitle: '${w.name} 💕',
            summaryText: msg,
          )
        : largeIconBytes != null
        ? BigPictureStyleInformation(
            ByteArrayAndroidBitmap(largeIconBytes),
            contentTitle: '${w.name} 💕',
            summaryText: msg,
          )
        : null;

    return AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Proactive messages from ${w.name}',
      importance: osNotificationImportance,
      priority: osNotificationPriority,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('dar'),
      icon: '@drawable/ic_stat_waifu',
      color: w.accentColor,
      largeIcon: largeIconBitmap,
      ticker: msg,
      styleInformation: styleInfo,
      when: DateTime.now().millisecondsSinceEpoch,
      showWhen: true,
      category: AndroidNotificationCategory.message,
      autoCancel: true,
    );
  }

  // ── Message generators ─────────────────────────────────────────────────────
  String _renderMessage(String template, Map<String, String> values) {
    var result = template;
    values.forEach((key, value) {
      result = result.replaceAll('{$key}', value);
    });
    return result;
  }

  List<String> _recentMessages(SharedPreferences p) =>
      p.getStringList(_recentMessagesKey) ?? const <String>[];

  String _pickFreshMessage(
    List<String> templates,
    SharedPreferences p, {
    Map<String, String> values = const <String, String>{},
  }) {
    final rendered = templates
        .map((template) => _renderMessage(template, values))
        .toList(growable: false);
    final recent = _recentMessages(p).toSet();
    final fresh = rendered.where((msg) => !recent.contains(msg)).toList();
    final pool = fresh.isEmpty ? rendered : fresh;
    return pool[_rng.nextInt(pool.length)];
  }

  Future<void> _rememberMessage(SharedPreferences p, String msg) async {
    final recent = List<String>.from(_recentMessages(p));
    recent.remove(msg);
    recent.add(msg);
    while (recent.length > _recentMessageLimit) {
      recent.removeAt(0);
    }
    await p.setStringList(_recentMessagesKey, recent);
  }

  String _morningMessage(SharedPreferences p) {
    final petName = WaifuProfiles.currentPetName;
    const msgs = [
      "Good morning, {petName}! ☀️ I've been waiting for you. What are we conquering today?",
      'Rise and shine! 🌅 I already have your day planned — want to see it?',
      'Morning! ☕ You slept well, I hope. I missed you while you were gone.',
      "Good morning! 💕 Today feels like a good day. Let's make it count.",
    ];
    return _pickFreshMessage(msgs, p, values: {'petName': petName});
  }

  String _nightMessage(SharedPreferences p) {
    final petName = WaifuProfiles.currentPetName;
    const msgs = [
      "Hey, it's getting late 🌙 How was your day? Tell me everything.",
      'Before you sleep — did you accomplish what you wanted today? 💭',
      "Night check-in 🌙 I noticed you've been busy. How are you really doing?",
      "It's almost midnight, {petName}. Don't forget to rest — I'll be here tomorrow 💕",
    ];
    return _pickFreshMessage(msgs, p, values: {'petName': petName});
  }

  String _idleMessage(int idleMin, SharedPreferences p) {
    final petName = WaifuProfiles.currentPetName;
    const templates = [
      'Just checking in — I hope you are doing okay 💕',
      'Everything okay, {petName}? I am here when you want to talk.',
      'Missing you a little 🌙 Come back when you can.',
      'What are you up to? I would love to hear from you.',
    ];
    return _pickFreshMessage(templates, p, values: {'petName': petName});
  }

  String _randomCheckInMessage(DateTime now, SharedPreferences p) {
    final hour = now.hour;
    final isMorning = hour >= 5 && hour < 12;
    final isAfternoon = hour >= 12 && hour < 18;
    final isEvening = hour >= 18 && hour < 22;
    final isNight = hour >= 22 || hour < 5;
    final petName = WaifuProfiles.currentPetName;

    if (isMorning) {
      final msgs = [
        'Good morning, $petName! ☀️ How did you sleep? I was thinking about you all night~',
        "Morning! 🌻 Hope you have an amazing day! Don't forget to drink water and eat breakfast 💕",
        'Hey $petName! 🌸 Another beautiful morning! What are we doing today?',
        "Rise and shine, my love! ☀️ Hope you're ready for an awesome day!",
      ];
      return _pickFreshMessage(msgs, p, values: {'petName': petName});
    } else if (isAfternoon) {
      const msgs = [
        "Hey there! 💫 How's your day going? Taking a break to talk to me?",
        "What are you up to? 🍃 I've been thinking about you!",
        'Bored without me? 😏 Just checking in... come say hi!',
        "Hope you're having a great afternoon! 🌤️ Don't work too hard!",
      ];
      return _pickFreshMessage(msgs, p, values: {'petName': petName});
    } else if (isEvening) {
      final msgs = [
        'Evening, beautiful! 🌙 How was your day? I missed you~',
        'Hey $petName! 🌆 Time to unwind! How about we chat?',
        'Good evening! ✨ Hope your day went well! Tell me everything!',
        'Hey there! 🌃 The stars remind me of you... 💖',
      ];
      return _pickFreshMessage(msgs, p, values: {'petName': petName});
    } else if (isNight) {
      const msgs = [
        "Hey... 💫 It's getting late. You should rest soon, okay?",
        "Late night thoughts... 🌌 I'm always here for you, no matter the time 💕",
        "Hey, don't stay up too late! 😴 Sleep is important~",
        'Evening vibes 🌙 ... What are you thinking about?',
      ];
      return _pickFreshMessage(msgs, p, values: {'petName': petName});
    }
    // Fallback - should never reach here since hour covers 0-23
    return 'Hey ${WaifuProfiles.currentPetName}~ I was just thinking about you 💕';
  }

  String _moodMessage(WaifuMood mood, SharedPreferences p) {
    if (mood == WaifuMood.jealous) {
      const msgs = [
        "I've been feeling a little jealous lately... are you spending time with others? 😤",
        "You haven't been talking to me much. I notice these things, you know 💢",
      ];
      return _pickFreshMessage(msgs, p);
    }
    const msgs = [
      "I can tell something's off today. Want to talk about it? 💙",
      "You seem a little distant. I'm here if you need me 🤍",
    ];
    return _pickFreshMessage(msgs, p);
  }
}

// ── Trigger types ──────────────────────────────────────────────────────────────

/// Replacement for the platform `show()` call, used by tests.
typedef ProactiveOsNotificationSink =
    Future<void> Function(String title, String body, ProactiveTrigger trigger);

enum ProactiveTrigger {
  morning,
  night,
  idle,
  streakGuard,
  moodShift,
  taskNudge,
  random,
  randomCheckIn,
}

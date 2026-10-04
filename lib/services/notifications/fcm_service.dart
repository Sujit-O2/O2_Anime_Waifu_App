import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Background handler — must be a top-level function (FCM requirement).
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Note: Firebase is already initialised by the time this runs (FlutterFire
  // guarantees it for background isolates).
  AppLogger.info('FCM', 'Background message: ${message.notification?.title}');
}

// ─────────────────────────────────────────────────────────────────────────────
// Notification channel definitions
// ─────────────────────────────────────────────────────────────────────────────
class NotifChannelConfig {
  final String id;
  final String name;
  final Importance importance;
  final Priority priority;
  final String? sound;

  const NotifChannelConfig({
    required this.id,
    required this.name,
    required this.importance,
    required this.priority,
    this.sound,
  });
}

/// All notification channels used by the app.
class NotifChannels {
  const NotifChannels._();

  static const NotifChannelConfig chat = NotifChannelConfig(
    id: 'chat_channel_v2',
    name: 'Chat Messages',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const NotifChannelConfig proactive = NotifChannelConfig(
    id: 'proactive_channel_v1',
    name: 'Companion Messages',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  static const NotifChannelConfig reminder = NotifChannelConfig(
    id: 'reminder_channel_v1',
    name: 'Reminders & Alarms',
    importance: Importance.max,
    priority: Priority.max,
    sound: 'notification',
  );

  static const NotifChannelConfig system = NotifChannelConfig(
    id: 'system_channel_v1',
    name: 'System Notifications',
    importance: Importance.low,
    priority: Priority.low,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// NotificationService
// ─────────────────────────────────────────────────────────────────────────────

/// Callback type for when the user taps a notification (foreground or cold-start).
typedef NotificationTapCallback = void Function(RemoteMessage message);

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  NotificationTapCallback? _onNotificationTap;
  RemoteMessage? _pendingInitialMessage;

  /// Called when the user taps a notification while the app is open or resumed.
  NotificationTapCallback? get onNotificationTap => _onNotificationTap;
  set onNotificationTap(NotificationTapCallback? callback) {
    _onNotificationTap = callback;
    if (callback != null && _pendingInitialMessage != null) {
      final msg = _pendingInitialMessage!;
      _pendingInitialMessage = null;
      Future.microtask(() => callback(msg));
    }
  }

  // Token refresh stream subscription — kept so we can cancel on dispose.
  StreamSubscription<String>? _tokenRefreshSub;

  bool _initialised = false;

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialised) return;
    _initialised = true;

    await _setupLocalNotifications();
    await _requestPermission();
    _setupMessageHandlers();
    _setupTokenRefresh();
    await _drainPendingNotifications();

    final token = await getToken();
    AppLogger.info('FCM', 'Device token: $token');
    if (token != null) unawaited(_uploadToken(token));
  }

  Future<String?> getToken() => FirebaseMessaging.instance.getToken();

  Future<void> _uploadToken(String token) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'fcmToken': token, 'fcmTokenUpdatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    } catch (e) {
      AppLogger.warn('FCM', 'Failed to upload token: $e');
    }
  }

  Future<void> subscribeToTopic(String topic) =>
      FirebaseMessaging.instance.subscribeToTopic(topic);

  Future<void> unsubscribeFromTopic(String topic) =>
      FirebaseMessaging.instance.unsubscribeFromTopic(topic);

  /// Show a local notification immediately (useful for proactive AI messages).
  Future<void> showLocal({
    required String title,
    required String body,
    NotifChannelConfig channel = NotifChannels.proactive,
    String? payload,
  }) async {
    final details = _buildDetails(channel);
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  Future<void> _setupLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _local.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        AppLogger.info('FCM', 'Notification tapped (local): ${response.payload}');
        // Payload is the FCM message ID — surface it so the UI can navigate.
        if (response.payload != null && _onNotificationTap != null) {
          // Reconstruct a minimal RemoteMessage from the payload so callers
          // get a uniform type regardless of notification origin.
          _onNotificationTap!(
            RemoteMessage(messageId: response.payload),
          );
        }
      },
    );

    // Create all channels up-front so Android shows correct categories in
    // system settings even before the first notification arrives.
    await _createChannel(NotifChannels.chat);
    await _createChannel(NotifChannels.proactive);
    await _createChannel(NotifChannels.reminder);
    await _createChannel(NotifChannels.system);
  }

  Future<void> _createChannel(NotifChannelConfig ch) async {
    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    final sound = ch.sound != null
        ? RawResourceAndroidNotificationSound(ch.sound!)
        : null;

    await androidPlugin.createNotificationChannel(
      AndroidNotificationChannel(
        ch.id,
        ch.name,
        importance: ch.importance,
        playSound: true,
        sound: sound,
      ),
    );
  }

  Future<void> _requestPermission() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    AppLogger.info('FCM',
        'Permission: ${settings.authorizationStatus.name}');
  }

  void _setupMessageHandlers() {
    // 1. Foreground messages — show a local notification (FCM suppresses the
    //    system tray while the app is in the foreground).
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 2. App opened FROM a notification (background → foreground tap).
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      AppLogger.info('FCM',
          'onMessageOpenedApp: ${message.notification?.title}');
      _onNotificationTap?.call(message);
    });

    // 3. Register the top-level background handler.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  /// Listen for FCM token refreshes and log/upload the new token.
  void _setupTokenRefresh() {
    _tokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      AppLogger.info('FCM', 'Token refreshed: $newToken');
      unawaited(_uploadToken(newToken));
    });
  }

  /// If the app was launched by tapping a terminated-state notification,
  /// FCM stores it as the "initial message". Drain it so we don't miss taps.
  Future<void> _drainPendingNotifications() async {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      AppLogger.info('FCM',
          'App launched via notification: ${initial.notification?.title}');
      if (_onNotificationTap != null) {
        await Future.delayed(const Duration(milliseconds: 500));
        _onNotificationTap?.call(initial);
      } else {
        _pendingInitialMessage = initial;
      }
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    AppLogger.info('FCM',
        'Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    // Pick the right channel based on the FCM data payload `type` field.
    final type = message.data['type'] as String? ?? 'chat';
    final channel = _channelForType(type);

    _local.show(
      id: message.hashCode,
      title: notification.title ?? '',
      body: notification.body ?? '',
      notificationDetails: _buildDetails(channel),
      payload: message.messageId,
    );
  }

  /// Map the FCM `data.type` field to a local notification channel.
  NotifChannelConfig _channelForType(String type) {
    switch (type) {
      case 'reminder':
        return NotifChannels.reminder;
      case 'proactive':
      case 'companion':
        return NotifChannels.proactive;
      case 'system':
        return NotifChannels.system;
      case 'chat':
      default:
        return NotifChannels.chat;
    }
  }

  NotificationDetails _buildDetails(NotifChannelConfig ch) {
    final sound = ch.sound != null
        ? RawResourceAndroidNotificationSound(ch.sound!)
        : null;

    return NotificationDetails(
      android: AndroidNotificationDetails(
        ch.id,
        ch.name,
        importance: ch.importance,
        priority: ch.priority,
        playSound: true,
        sound: sound,
      ),
    );
  }
}

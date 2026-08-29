import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:anime_waifu/utils/app_logger.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    await _setupLocalNotifications();
    await _requestPermission();
    _setupMessageHandlers();
  }

  Future<void> _setupLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
    );
  }

  Future<void> _requestPermission() async {
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    AppLogger.info('FCM', 'Permission status: ${settings.authorizationStatus}');
  }

  void _setupMessageHandlers() {
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onBackgroundMessage(_backgroundHandler);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    AppLogger.info('FCM', 'Foreground message: ${message.notification?.title}');
    
    final notification = message.notification;
    if (notification != null) {
      _flutterLocalNotificationsPlugin.show(
        id: message.hashCode,
        title: notification.title ?? '',
        body: notification.body ?? '',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'chat_channel_v2',
            'Chat Messages',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            sound: RawResourceAndroidNotificationSound('dar'),
          ),
        ),
      );
    }
  }

  static Future<void> _backgroundHandler(RemoteMessage message) async {
    AppLogger.info('FCM', 'Background message: ${message.notification?.title}');
  }

  Future<String?> getToken() => FirebaseMessaging.instance.getToken();

  Future<void> subscribeToTopic(String topic) => FirebaseMessaging.instance.subscribeToTopic(topic);

  Future<void> unsubscribeFromTopic(String topic) => FirebaseMessaging.instance.unsubscribeFromTopic(topic);
}

Future<void> backgroundHandler(RemoteMessage message) async {
  AppLogger.info('FCM', 'Background handler: ${message.notification?.title}');
}
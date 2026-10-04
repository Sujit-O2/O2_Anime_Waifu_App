import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';

import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// ─────────────────────────────────────────────────────────────────────────────
// Background handler — must be a top-level function (FCM requirement).
//
// Constraint: this runs in a *headless background isolate*, not in the app's
// UI isolate. There is no `MaterialApp`, no `NavigatorState` and no widget
// tree here, so it must never build UI, never navigate and never throw (a
// throw would be swallowed by the platform and the message silently dropped).
// Plugins used from this isolate (shared_preferences via [PrefsCache]) are
// registered by the background FlutterEngine, but initialisation is still done
// defensively inside try/catch — a failed prefs load only costs us the log
// enrichment below, never the message itself.
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await PrefsCache.ensureInitialized();
  } catch (e, st) {
    AppLogger.warn('FCM', 'Background init failed: $e', e, st);
  }

  try {
    final data = message.data;
    final keys = data.keys.isEmpty ? '(none)' : data.keys.join(', ');
    AppLogger.info(
      'FCM',
      'Background message id=${message.messageId} '
      'title=${message.notification?.title} dataKeys=[$keys]',
    );
  } catch (e, st) {
    AppLogger.warn('FCM', 'Background message logging failed: $e', e, st);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notification payload codec (K5)
// ─────────────────────────────────────────────────────────────────────────────

/// Reads a value out of an FCM `data` map (or any loosely-typed map) as a
/// trimmed, non-empty string — `null` for anything unusable.
String? notifPayloadString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Canonical JSON payload stored on every local notification this service
/// shows. Encoding/decoding is pure Dart so it can be unit-tested without any
/// plugin: [encode] is what we hand to `flutter_local_notifications`,
/// [decode] is what the tap handler reads back.
class NotifPayload {
  const NotifPayload({this.messageId, this.type, this.route});

  /// Builds the payload for an inbound FCM message. `title`/`body` are
  /// deliberately *not* copied — the system notification already renders them.
  factory NotifPayload.fromRemoteMessage(RemoteMessage message) =>
      NotifPayload(
        messageId: notifPayloadString(message.messageId),
        type: notifPayloadString(message.data['type']),
        route: notifPayloadString(message.data['route']),
      );

  final String? messageId;
  final String? type;

  /// Deep link (an [AppRouter] route name) to open when the notification is
  /// tapped. `null` when the sender did not specify one.
  final String? route;

  /// Wire format: `{"messageId":…,"type":…,"route":…}` (nulls included so the
  /// shape is stable and trivially parseable on the native side).
  String encode() => jsonEncode(<String, dynamic>{
        'messageId': messageId,
        'type': type,
        'route': route,
      });

  /// Parses [raw]. Tolerant by design and never throws:
  /// * `null`/empty → empty payload.
  /// * canonical JSON → the fields above.
  /// * legacy bare FCM message id (pre-K5 notifications, stored by older
  ///   builds) → payload whose [messageId] is that id.
  /// * anything else → empty payload.
  static NotifPayload decode(String? raw) {
    final text = notifPayloadString(raw);
    if (text == null) return const NotifPayload();

    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_, st) {
      // Legacy: the payload *is* the message id.
      return NotifPayload(messageId: text);
    }

    if (decoded is! Map) return NotifPayload(messageId: text);
    final map = <String, dynamic>{
      for (final entry in decoded.entries) entry.key.toString(): entry.value,
    };
    return NotifPayload(
      messageId: notifPayloadString(map['messageId']),
      type: notifPayloadString(map['type']),
      route: notifPayloadString(map['route']),
    );
  }

  /// Rehydrates a [RemoteMessage] so the [NotificationTapCallback] contract
  /// keeps working for taps that arrive as a local-notification payload.
  RemoteMessage toRemoteMessage() => RemoteMessage(
        messageId: messageId,
        data: <String, dynamic>{
          'type': ?type,
          'route': ?route,
        },
      );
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

  // K1: App Router readiness signal — replaces the old Future.delayed(500ms).
  // The bootstrap calls [signalRouterReady] once the root widget (and therefore
  // the Navigator) is mounted, guaranteeing the drained initial message is
  // delivered safely instead of racing the first frame.
  final Completer<void> _routerReady = Completer<void>();

  /// Idempotent — safe to call from every warm/cold start path.
  void signalRouterReady() {
    if (!_routerReady.isCompleted) _routerReady.complete();
  }

  /// True once [signalRouterReady] has been called (used by tests/logging).
  bool get isRouterReady => _routerReady.isCompleted;

  // K5: optional BuildContext used to push the deep link carried by a tapped
  // notification. The app does not expose a global navigatorKey, so the owner
  // of a mounted Navigator hands its context over via
  // [attachNavigationContext]; until then taps fall back to [onNotificationTap].
  BuildContext? _navigationContext;

  /// Registers the context used for notification deep links. The reference is
  /// validated (`.mounted`) before every use, so a torn-down subtree can never
  /// throw here. Pass `null` to detach.
  void attachNavigationContext(BuildContext? context) {
    _navigationContext = context;
  }

  // K7: single-flight time-zone initialisation, shared by every scheduler.
  Future<bool>? _timeZoneInit;

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialised) return;
    _initialised = true;

    // Time zone first: nothing may be scheduled while `tz.local` is still the
    // UTC placeholder loaded by `initializeTimeZones()`.
    await ensureTimeZoneInitialized();

    await _setupLocalNotifications();
    await _requestPermission();
    _setupMessageHandlers();
    _setupTokenRefresh();

    await _drainPendingNotifications();

    final token = await getToken();
    AppLogger.info('FCM', 'Device token: $token');
    if (token != null) {
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString('fcm_token_current', token);
      unawaited(_uploadToken(token));
    }

    // K2: retry any previously failed upload (persisted across restarts).
    final pending = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString('fcm_token_pending');
    if (pending != null && pending.isNotEmpty && pending != token) {
      unawaited(_uploadToken(pending));
    }
  }

  /// K7: loads the IANA time-zone database and points `tz.local` at the device
  /// zone. Without this `tz.local` stays UTC and every `zonedSchedule` fires at
  /// the wrong wall-clock time.
  ///
  /// Resolution order: `flutter_timezone` IANA id → fixed UTC offset derived
  /// from `DateTime.now().timeZoneOffset` → UTC (last resort, still valid for
  /// immediate `show()` calls). Idempotent and safe to call concurrently — the
  /// first caller runs the work, everyone else awaits the same future.
  ///
  /// Returns `true` when `tz.local` is the real device zone (IANA or fixed
  /// offset), `false` when it fell back to UTC.
  Future<bool> ensureTimeZoneInitialized() =>
      _timeZoneInit ??= _initTimeZone();

  Future<bool> _initTimeZone() async {
    // Must happen *before* `setLocalLocation` — re-initialising the database
    // resets `tz.local` back to UTC.
    try {
      tzdata.initializeTimeZones();
    } catch (e, st) {
      AppLogger.warn('FCM', 'tz database init failed: $e', e, st);
      return false;
    }

    var resolved = false;
    try {
      final deviceZone = await FlutterTimezone.getLocalTimezone();
      final identifier = notifPayloadString(deviceZone.identifier);
      if (identifier == null) {
        AppLogger.warn('FCM', 'Device time-zone id unavailable, using offset');
      } else {
        tz.setLocalLocation(tz.getLocation(identifier));
        resolved = true;
      }
    } catch (e, st) {
      AppLogger.warn('FCM', 'flutter_timezone lookup failed: $e', e, st);
    }

    if (!resolved) resolved = _applyOffsetFallback();

    AppLogger.info('FCM', 'Notification time zone: ${tz.local.name}');
    return resolved;
  }

  /// Last-resort zone: a fixed offset taken from the device clock. No DST
  /// awareness, but far better than scheduling everything in UTC.
  bool _applyOffsetFallback() {
    final now = DateTime.now();
    final offset = now.timeZoneOffset;
    if (offset == Duration.zero) return false; // Already UTC — nothing to gain.
    try {
      final abbreviation = notifPayloadString(now.timeZoneName) ?? 'LOCAL';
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
      AppLogger.warn('FCM', 'Fixed-offset zone rejected: $e', e, st);
      return false;
    }
  }

  Future<String?> getToken() => // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.getToken();

  Future<void> _uploadToken(String token) async {
    try {
      final uid = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final uploadedToken = // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString('fcm_token_uploaded');
      if (uploadedToken == token) return; // Already uploaded successfully

      await // TODO(Architecture): Migrate FirebaseFirestore.instance to DI
FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'fcmToken': token, 'fcmTokenUpdatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );

      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString('fcm_token_uploaded', token);
      await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.remove('fcm_token_pending');
      AppLogger.info('FCM', 'Successfully uploaded and cached token');
    } catch (e, st) {
      // K2: persist the pending token so the next launch retries the upload.
      AppLogger.warn('FCM', 'Failed to upload token: $e (queued for retry)');
      try {
        await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString('fcm_token_pending', token);
      } catch (e, st) { AppLogger.error("Error", error: e, stackTrace: st); }
    }
  }

  Future<void> subscribeToTopic(String topic) =>
      // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.subscribeToTopic(topic);

  Future<void> unsubscribeFromTopic(String topic) =>
      // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.unsubscribeFromTopic(topic);

  /// Show a local notification immediately (useful for proactive AI messages).
  ///
  /// [route] is an optional [AppRouter] deep link: it is stored in the
  /// canonical payload so a tap can navigate. Pass [payload] only to override
  /// the payload entirely (legacy callers); [route] is ignored in that case.
  /// [imageUrl] (K6) turns the notification into a BigPicture style one; a URL
  /// that cannot be downloaded simply falls back to BigText.
  Future<void> showLocal({
    required String title,
    required String body,
    NotifChannelConfig channel = NotifChannels.proactive,
    String? payload,
    String? route,
    String? imageUrl,
  }) async {
    final details = _buildDetails(
      channel,
      title: title,
      body: body,
      imagePath: await _resolveImagePath(imageUrl),
    );
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload ??
          NotifPayload(route: notifPayloadString(route)).encode(),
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
        _handleLocalNotificationResponse(response);
      },
    );

    // K3: remove legacy channel versions so Android settings stay clean.
    await _deleteLegacyChannels();

    // Create all channels up-front so Android shows correct categories in
    // system settings even before the first notification arrives.
    await _createChannel(NotifChannels.chat);
    await _createChannel(NotifChannels.proactive);
    await _createChannel(NotifChannels.reminder);
    await _createChannel(NotifChannels.system);
  }

  /// K5: a local notification tap only carries the payload string, so the
  /// deep link is decoded from it and pushed on the root Navigator when one is
  /// available. Without a Navigator (background isolate, widget tree gone) we
  /// log and fall back to [onNotificationTap] so listeners keep their contract.
  void _handleLocalNotificationResponse(NotificationResponse response) {
    final raw = notifPayloadString(response.payload);
    if (raw == null) {
      AppLogger.info('FCM', 'Tapped notification has no payload — ignoring');
      return;
    }

    final payload = NotifPayload.decode(raw);
    final route = payload.route;

    if (route != null && _pushRoute(route)) return; // Navigated — nothing else.
    if (route != null) {
      AppLogger.warn('FCM', 'No Navigator available — route "$route" not opened');
    }

    _onNotificationTap?.call(payload.toRemoteMessage());
  }

  /// Pushes [route] on the root Navigator. Returns false (and never throws)
  /// when no mounted Navigator could be resolved.
  bool _pushRoute(String route) {
    final context = _navigationContext;
    if (context == null || !context.mounted) return false;
    try {
      final navigator = Navigator.of(context, rootNavigator: true);
      if (!navigator.mounted) return false;
      final page = AppRouter.onGenerateRoute(RouteSettings(name: route));
      if (page == null) {
        AppLogger.warn('FCM', 'No route generated for "$route"');
        return false;
      }
      navigator.push(page);
      return true;
    } catch (e, st) {
      AppLogger.warn('FCM', 'Deep-link push failed for "$route": $e', e, st);
      return false;
    }
  }

  /// Legacy channel ids from earlier versions of the app. Android never
  /// updates existing channels in place, so stale ids linger in settings
  /// unless explicitly deleted (K3).
  static const List<String> _legacyChannelIds = <String>[
    'chat_channel',
    'proactive_channel',
    'reminder_channel',
    'system_channel',
    'chat_channel_v1',
    'proactive_channel_v0',
    'default_channel',
    'general',
  ];

  Future<void> _deleteLegacyChannels() async {
    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;
    for (final id in _legacyChannelIds) {
      try {
        await androidPlugin.deleteNotificationChannel(channelId: id);
      } catch (e, st) {
        AppLogger.warn('FCM', 'Legacy channel delete failed ($id): $e');
      }
    }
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
    final settings = await // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.requestPermission(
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
      // K5: same deep-link contract as a local-notification tap — navigate when
      // a route is present and a Navigator is available, otherwise hand the
      // message to the listener untouched.
      final route = notifPayloadString(message.data['route']);
      if (route == null || !_pushRoute(route)) {
        _onNotificationTap?.call(message);
      }
    });

    // 3. Register the top-level background handler.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  /// Listen for FCM token refreshes and log/upload the new token.
  void _setupTokenRefresh() {
    _tokenRefreshSub =
        // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      AppLogger.info('FCM', 'Token refreshed: $newToken');
      unawaited(_uploadToken(newToken));
    });
  }

  /// If the app was launched by tapping a terminated-state notification,
  /// FCM stores it as the "initial message". Drain it so we don't miss taps.
  Future<void> _drainPendingNotifications() async {
    final initial = await // TODO(Architecture): Migrate FirebaseMessaging.instance to DI
FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      AppLogger.info('FCM',
          'App launched via notification: ${initial.notification?.title}');
      if (_onNotificationTap != null) {
        // K1: wait for the App Router to be ready instead of a blind 500ms.
        // Fail-safe timeout keeps delivery working even if the router never
        // calls signalRouterReady().
        await _routerReady.future.timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        );
        _onNotificationTap?.call(initial);
      } else {
        _pendingInitialMessage = initial;
      }
    }
  }

  // AF4: simple per-type rate limiter so a chatty server cannot spam the tray.
  final Map<String, List<DateTime>> _notifWindow = <String, List<DateTime>>{};
  static const int _maxPerMinute = 5;

  bool _isRateLimited(String type) {
    final now = DateTime.now();
    final window =
        _notifWindow.putIfAbsent(type, () => <DateTime>[])
          ..removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (window.length >= _maxPerMinute) return true;
    window.add(now);
    return false;
  }

  void _handleForegroundMessage(RemoteMessage message) {
    AppLogger.info('FCM',
        'Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    final type = notifPayloadString(message.data['type']) ?? 'chat';

    // AF4: suppress bursts of the same type.
    if (_isRateLimited(type)) {
      AppLogger.warn('FCM', 'Rate-limited notification of type "$type"');
      return;
    }

    unawaited(
      _showForegroundNotification(message, notification, type),
    );
  }

  Future<void> _showForegroundNotification(
    RemoteMessage message,
    RemoteNotification notification,
    String type,
  ) async {
    try {
      final channel = _channelForType(type);
      // K6: AI image-generation pushes carry the rendered image; resolve it to
      // a local file first (BigPictureStyleInformation needs an AndroidBitmap).
      final imagePath = await _resolveImagePath(
        _imageUrlFromData(message.data, type),
      );

      await _local.show(
        id: message.hashCode,
        title: notification.title ?? '',
        body: notification.body ?? '',
        notificationDetails: _buildDetails(
          channel,
          title: notification.title,
          body: notification.body,
          imagePath: imagePath,
        ),
        // K5: canonical JSON payload so a tap recovers both the deep link and
        // the message id (a bare message id would lose the route entirely).
        payload: NotifPayload.fromRemoteMessage(message).encode(),
      );
    } catch (e, st) {
      AppLogger.warn('FCM', 'Foreground notification failed: $e', e, st);
    }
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

  // ── K6: BigPicture (AI image-generation) notifications ─────────────────────

  /// FCM `data` keys that may carry the generated image URL.
  static const List<String> _imageDataKeys = <String>[
    'imageUrl',
    'image',
    'img',
  ];

  /// Image-generation message types — for these an image URL is expected even
  /// when it arrives under a less common key.
  static const Set<String> _imageTypes = <String>{
    'image',
    'image_generation',
    'ai_image',
  };

  /// Extracts a usable http(s) image URL from an FCM `data` map, or null when
  /// the message carries none.
  static String? _imageUrlFromData(Map<String, dynamic> data, String? type) {
    final keys = <String>[
      ..._imageDataKeys,
      if (type != null && _imageTypes.contains(type)) ...<String>[
        'image_url',
        'bigPicture',
        'big_picture',
      ],
    ];
    for (final key in keys) {
      final value = notifPayloadString(data[key]);
      if (value != null && _isHttpUrl(value)) return value;
    }
    return null;
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// Downloaded image files, keyed by source URL. Android only accepts local
  /// files in `FilePathAndroidBitmap`, so the URL has to be materialised first.
  final Map<String, String> _imagePaths = <String, String>{};
  static const int _maxCachedImages = 12;

  /// Resolves [imageUrl] to a local file path via the shared disk cache.
  /// Returns null (never throws) when there is no URL, the URL is not http(s)
  /// or the download fails — callers degrade to BigText in that case.
  Future<String?> _resolveImagePath(String? imageUrl) async {
    if (imageUrl == null) return null;
    final cached = _imagePaths[imageUrl];
    if (cached != null) return cached;

    try {
      final file = await DefaultCacheManager()
          .getSingleFile(imageUrl)
          .timeout(const Duration(seconds: 15));
      if (!await file.exists()) {
        AppLogger.warn('FCM', 'Big-picture image missing on disk: $imageUrl');
        return null;
      }
      if (_imagePaths.length >= _maxCachedImages) _imagePaths.clear();
      _imagePaths[imageUrl] = file.path;
      return file.path;
    } catch (e, st) {
      AppLogger.warn(
        'FCM',
        'Big-picture image fetch failed ($imageUrl): $e',
        e,
        st,
      );
      return null;
    }
  }

  NotificationDetails _buildDetails(NotifChannelConfig ch,
      {String? title, String? body, String? imagePath}) {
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
        // AF2/AF3: group notifications (inbox-style) and make each expandable
        // with BigText so the system tray is not flooded by long entries.
        groupKey: 'o2_waifu_notifications',
        styleInformation: _styleInformation(
          title: title,
          body: body,
          imagePath: imagePath,
        ),
      ),
    );
  }

  /// K6: BigPicture when a local image file is available (AI art generation),
  /// BigText otherwise. `showBigPictureWhenCollapsed` keeps the artwork visible
  /// in the tray without needing a separate large icon.
  StyleInformation? _styleInformation({
    String? title,
    String? body,
    String? imagePath,
  }) {
    if (imagePath != null && imagePath.isNotEmpty) {
      return BigPictureStyleInformation(
        FilePathAndroidBitmap(imagePath),
        contentTitle: notifPayloadString(title),
        summaryText: notifPayloadString(body),
        showBigPictureWhenCollapsed: true,
      );
    }
    final text = notifPayloadString(body);
    return text != null ? BigTextStyleInformation(text) : null;
  }
}

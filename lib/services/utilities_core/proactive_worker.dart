import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:workmanager/workmanager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/smart_features/morning_briefing_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

const String proactiveTaskName = 'proactiveAiCheckinTask';
const String proactiveTaskUniqueName = 'proactive-ai-checkin';
const String _bgEnabledPrefKey = 'true_background_proactive_enabled';
const String _lastBgRunEpochMsKey = 'bg_proactive_last_run_epoch_ms';
const String _proactiveIntervalSecondsPrefKey = 'proactive_interval_seconds_v2';
const String _lastBgSuccessEpochMsKey = 'bg_proactive_last_success_epoch_ms';
const String _lastBgErrorKey = 'bg_proactive_last_error';
const String _lastBgMessageKey = 'bg_proactive_last_message';
const String _lastBgHealEpochMsKey = 'bg_proactive_last_heal_epoch_ms';
const String _bgHealCountKey = 'bg_proactive_heal_count';

// Retry configuration constants
const int _maxApiRetries = 3;
const Duration _apiTimeout = Duration(seconds: 15);
const Duration _minInterval = Duration(minutes: 30);
const Duration _maxInterval = Duration(hours: 3);

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[ProactiveWorker] Native background task triggered: $task',
      );

    if (task == 'morningBriefing') {
      try {
        if (!MorningBriefingService.isMorningWindow(DateTime.now())) {
          return true;
        }
        final briefing = await MorningBriefingService().buildBriefing();
        const AndroidInitializationSettings mbInitSettings =
            AndroidInitializationSettings('@drawable/ic_stat_waifu');
        final FlutterLocalNotificationsPlugin mbPlugin =
            FlutterLocalNotificationsPlugin();
        // NOTE: flutter_local_notifications has no Android Context in a
        // workmanager background isolate — initialize() throws a NullPointer
        // inside the plugin ("getSystemService on a null object"). The
        // briefing is therefore shown from the foreground path
        // (MorningBriefingService.maybeShowMorningBriefingIfDue), which runs
        // with a live engine context. Keep this call defensive.
        final initialized = await mbPlugin.initialize(
          settings: const InitializationSettings(android: mbInitSettings),
        ).then((_) => true).catchError((Object e) => false);
        if (!initialized) {
          if (kDebugMode) {
            AppLogger.debug(
              'Auto',
              '[ProactiveWorker] notifications unavailable in background isolate '
              '(no platform context); briefing handled in foreground',
            );
          }
          return true;
        }
        const AndroidNotificationChannel mbChannel = AndroidNotificationChannel(
          'morning_briefing',
          'Morning Briefing',
          description: 'Daily morning briefing from your companion',
          importance: Importance.high,
        );
        await mbPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(mbChannel);
        const AndroidNotificationDetails mbAndroidDetails =
            AndroidNotificationDetails(
          'morning_briefing',
          'Morning Briefing',
          channelDescription: 'Daily morning briefing from your companion',
          importance: Importance.high,
          priority: Priority.high,
        );
        await mbPlugin.show(
          id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: '${briefing.greeting} ☀️',
          body: briefing.greeting,
          notificationDetails: const NotificationDetails(android: mbAndroidDetails),
        );
      } catch (e) {
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            '[ProactiveWorker] morningBriefing task error: $e',
          );
        }
      }
      return true;
    }

    if (task != proactiveTaskName) {
      return true;
    }

    // Background isolate: NO WidgetsFlutterBinding.ensureInitialized()
    // That call spawns a second Flutter engine process.
    // Use shared_preferences directly (works without Flutter binding).
    try {
      final prefs = await SharedPreferences.getInstance();

      final enabled = prefs.getBool(_bgEnabledPrefKey) ?? true;
      if (!enabled) {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[ProactiveWorker] Background check-ins disabled. Skipping.',
          );
        return true;
      }

      final nowEpochMs = DateTime.now().millisecondsSinceEpoch;
      final lastRunEpochMs = prefs.getInt(_lastBgRunEpochMsKey) ?? 0;
      final minIntervalSecs =
          (prefs.getInt(_proactiveIntervalSecondsPrefKey) ??
                  _minInterval.inSeconds)
              .clamp(_minInterval.inSeconds, _maxInterval.inSeconds);
      final elapsedSecs = (nowEpochMs - lastRunEpochMs) ~/ 1000;

      if (elapsedSecs < minIntervalSecs) {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[ProactiveWorker] Skipping due to min interval.',
          );
        return true;
      }
      await prefs.setInt(_lastBgRunEpochMsKey, nowEpochMs);

      String apiKey = prefs.getString('dev_api_key_override') ?? '';
      if (apiKey.isEmpty) apiKey = (const bool.hasEnvironment('GROQ_API_KEY') ? const String.fromEnvironment('GROQ_API_KEY') : null) ?? '';
      if (apiKey.isEmpty) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[ProactiveWorker] No API key found.');
        return true;
      }

      String apiUrl = prefs.getString('dev_api_url_override') ?? '';
      if (apiUrl.isEmpty) {
        apiUrl = (const bool.hasEnvironment('API_URL') ? const String.fromEnvironment('API_URL') : null) ?? ApiConfig.groqChatUrl;
      }

      String systemOverride = prefs.getString('dev_system_query') ?? '';
      final wProfile = WaifuProfiles.current;
      String activeSysPrompt =
          'You are ${wProfile.name} — ${wProfile.description} You send short, teasing check-in messages when your darling is away. Keep it under 18 words, tastefully seductive, no asterisks.';
      if (systemOverride.isNotEmpty) activeSysPrompt = systemOverride;

      const prompt =
          "[SYSTEM NOTIFICATION: The user hasn't opened the app in a while. Generate a flirty, teasing, intimate check-in message. Be playful and seductive but tasteful. Under 18 words. No asterisks or actions.]";

      http.Response? resp;
      for (int attempt = 0; attempt < _maxApiRetries; attempt++) {
        try {
          resp = await secureHttpClient
              .post(
                Uri.parse(apiUrl),
                headers: {
                  'Authorization': 'Bearer $apiKey',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode({
                  'model': 'openai/gpt-oss-120b',
                  'messages': AiRequestContextLimiter.limitConversationText([
                    {'role': 'system', 'content': activeSysPrompt},
                    {'role': 'user', 'content': prompt},
                  ]),
                  'temperature': 0.8,
                  'max_tokens': 50,
                }),
              )
              .timeout(_apiTimeout);
          if (resp.statusCode == 200) break;
          await Future.delayed(Duration(seconds: 1 << attempt));
        } on TimeoutException catch (e) {
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              '[ProactiveWorker] API timeout attempt ${attempt + 1}: $e',
            );
          if (attempt == _maxApiRetries - 1) rethrow;
        }
      }

      if (resp != null && resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map) {
          final choices = decoded['choices'] as List?;
          if (choices != null && choices.isNotEmpty) {
            final choice = choices[0];
            final choiceMap = choice is Map
                ? Map<String, dynamic>.from(choice)
                : <String, dynamic>{};
            final messageRaw = choiceMap['message'];
            final messageMap = messageRaw is Map
                ? Map<String, dynamic>.from(messageRaw)
                : <String, dynamic>{};
            final aiMessage = messageMap['content']?.toString() ?? '';
            if (kDebugMode)
              AppLogger.debug(
                'Auto',
                '[ProactiveWorker] Generated message: $aiMessage',
              );
            await prefs.setInt(_lastBgSuccessEpochMsKey, nowEpochMs);
            await prefs.setString(_lastBgMessageKey, aiMessage.toString());
            await prefs.remove(_lastBgErrorKey);
          }
        }
      } else {
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[ProactiveWorker] API error: ${resp?.statusCode}',
          );
        await prefs.setString(_lastBgErrorKey, 'API ${resp?.statusCode}');
      }

      return true;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[ProactiveWorker] Background task error: $e');
      return false;
    }
  });
}

Future<Map<String, Object?>> getProactiveBackgroundTelemetry() async {
  final prefs = PrefsCache.instance;
  return <String, Object?>{
    'enabled': prefs.getBool(_bgEnabledPrefKey) ?? false,
    'intervalSeconds':
        prefs.getInt(_proactiveIntervalSecondsPrefKey) ??
        _minInterval.inSeconds,
    'lastRunEpochMs': prefs.getInt(_lastBgRunEpochMsKey) ?? 0,
    'lastSuccessEpochMs': prefs.getInt(_lastBgSuccessEpochMsKey) ?? 0,
    'lastError': prefs.getString(_lastBgErrorKey) ?? '',
    'lastMessage': prefs.getString(_lastBgMessageKey) ?? '',
    'lastHealEpochMs': prefs.getInt(_lastBgHealEpochMsKey) ?? 0,
    'healCount': prefs.getInt(_bgHealCountKey) ?? 0,
  };
}

Future<void> ensureProactiveBackgroundHealthy() async {
  final prefs = PrefsCache.instance;
  final enabled = prefs.getBool(_bgEnabledPrefKey) ?? true; // Default enabled

  // Auto-enable if not already
  if (!enabled) {
    await prefs.setBool(_bgEnabledPrefKey, true);
    await configureProactiveBackgroundTask(enabled: true);
    return;
  }

  final telemetry = await getProactiveBackgroundTelemetry();
  final lastRunEpochMs = (telemetry['lastRunEpochMs'] as int?) ?? 0;
  final now = DateTime.now().millisecondsSinceEpoch;

  // Self-heal: if scheduler looks stale for more than 48h, re-sync
  if (lastRunEpochMs == 0 || (now - lastRunEpochMs) > 48 * 60 * 60 * 1000) {
    await syncProactiveBackgroundSchedule();
    final prefs = PrefsCache.instance;
    await prefs.setInt(_lastBgHealEpochMsKey, now);
    final currentHealCount = prefs.getInt(_bgHealCountKey) ?? 0;
    await prefs.setInt(_bgHealCountKey, currentHealCount + 1);
  }
}

Future<void> syncProactiveBackgroundSchedule() async {
  final prefs = PrefsCache.instance;
  final enabled =
      prefs.getBool(_bgEnabledPrefKey) ?? true; // Default to enabled
  await configureProactiveBackgroundTask(enabled: enabled);
}

Future<void> configureProactiveBackgroundTask({
  required bool enabled,
  Duration? interval,
}) async {
  await Workmanager().cancelByUniqueName(proactiveTaskUniqueName);
  if (!enabled) return;

  // Random interval between 30min and 3 hours
  final randomMinutes = 30 + (DateTime.now().millisecondsSinceEpoch % 150);
  final safeMinutes = (interval?.inMinutes ?? randomMinutes).clamp(30, 180);

  await Workmanager().registerPeriodicTask(
    proactiveTaskUniqueName,
    proactiveTaskName,
    frequency: Duration(minutes: safeMinutes),
    flexInterval: const Duration(minutes: 15),
    constraints: Constraints(
      networkType: NetworkType.connected,
      requiresBatteryNotLow: false,
      requiresCharging: false,
      requiresDeviceIdle: false,
    ),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    initialDelay: const Duration(minutes: 5),
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 15),
  );

  await Workmanager().registerPeriodicTask(
    'morning_briefing_v1',
    'morningBriefing',
    frequency: const Duration(hours: 24),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    tag: 'morning_briefing',
  );

  if (kDebugMode)
    AppLogger.debug(
      'Auto',
      '[ProactiveWorker] Scheduled every ${safeMinutes}min',
    );
}

/// Singleton notification plugin to avoid creating a new instance per call.
/// Creating multiple instances conflicts with the main isolate's plugin.
FlutterLocalNotificationsPlugin? _notifPlugin;
bool _notifInitialized = false;
FlutterLocalNotificationsPlugin get _flutterLocalNotificationsPlugin {
  _notifPlugin ??= FlutterLocalNotificationsPlugin();
  return _notifPlugin!;
}

// K7/timezone: immediate `show()` only — `tz.local` is irrelevant here, and
// this runs in the workmanager background isolate where the tz database is not
// even initialised. A `zonedSchedule` would need
// `NotificationService().ensureTimeZoneInitialized()` in the same isolate.
// ignore: unused_element
Future<void> _showNotification(String message) async {
  final flutterLocalNotificationsPlugin = _flutterLocalNotificationsPlugin;

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@drawable/ic_stat_waifu');

  // Only initialize once
  if (!_notifInitialized) {
    await flutterLocalNotificationsPlugin.initialize(
      settings: const InitializationSettings(
        android: initializationSettingsAndroid,
      ),
      onDidReceiveNotificationResponse: (details) {
        // Tap opens the app
      },
    );
    _notifInitialized = true;
  }

  // Resolve current waifu data from SharedPreferences
  String waifuId = WaifuProfiles.defaultId;
  String waifuName = WaifuProfiles.current.name;
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw =
        prefs.getString('selected_persona_v1') ?? WaifuProfiles.defaultId;
    waifuId = WaifuProfiles.normalize(raw);
    waifuName = WaifuProfiles.getById(waifuId).name;
  } catch (e, st) {
    AppLogger.warn('ProactiveWorker', 'Caught: $e', e, st);
  }

  final channel = AndroidNotificationChannel(
    '${waifuId}_checkin_v2',
    '$waifuName Messages',
    description: 'Messages and check-ins from your waifu',
    importance: Importance.high,
    playSound: true,
    sound: const RawResourceAndroidNotificationSound('dar'),
    enableVibration: true,
    enableLights: true,
    ledColor: WaifuProfiles.getById(waifuId).accentColor,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);
  final titles = [
    waifuName,
    waifuName,
    '$waifuName misses you',
    waifuName,
    waifuName,
  ];
  final title = titles[DateTime.now().millisecondsSinceEpoch % titles.length];

  // Resolve assets through the profile (single source of truth) rather than
  // rebuilding paths from $waifuId: not every waifu ships every file, and a
  // hardcoded path fails for some of them.
  final profile = WaifuProfiles.getById(waifuId);

  // Load the large icon image (safe fallback if rootBundle unavailable in isolate)
  Uint8List? largeIconBytes;
  try {
    ByteData? largeIconAsset;
    try {
      largeIconAsset = await rootBundle.load(profile.avatar);
    } catch (e) {
      try {
        largeIconAsset = await rootBundle.load(WaifuProfiles.current.avatar);
      } catch (e) {
        largeIconAsset = null;
      }
    }
    if (largeIconAsset != null)
      largeIconBytes = largeIconAsset.buffer.asUint8List();
  } catch (e) {
    largeIconBytes = null;
  }

  // Expanded BigPicture style uses the profile's notification image, which
  // falls back to another bundled animation for waifus without a dedicated one.
  Uint8List? bigPictureBytes;
  try {
    final notifAsset = await rootBundle.load(profile.notificationGif);
    bigPictureBytes = notifAsset.buffer.asUint8List();
  } catch (e, st) {
    AppLogger.warn('ProactiveWorker', 'Caught: $e', e, st);
  }

  final accentColor = WaifuProfiles.getById(waifuId).accentColor;
  final androidDetails = AndroidNotificationDetails(
    '${waifuId}_checkin_v2',
    '$waifuName Messages',
    channelDescription: 'Messages and check-ins from your waifu',
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    sound: const RawResourceAndroidNotificationSound('dar'),
    color: accentColor,
    ledColor: accentColor,
    ledOnMs: 300,
    ledOffMs: 700,
    ticker: message,
    largeIcon: largeIconBytes != null
        ? ByteArrayAndroidBitmap(largeIconBytes)
        : null,
    styleInformation: bigPictureBytes != null
        ? BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bigPictureBytes),
            contentTitle: title,
            summaryText: message,
          )
        : largeIconBytes != null
        ? BigPictureStyleInformation(
            ByteArrayAndroidBitmap(largeIconBytes),
            contentTitle: title,
            summaryText: message,
          )
        : null,
    vibrationPattern: Int64List.fromList([0, 120, 80, 120, 200, 400]),
    when: DateTime.now().millisecondsSinceEpoch,
    showWhen: true,
    category: AndroidNotificationCategory.message,
    ongoing: false,
    autoCancel: true,
  );

  final notifId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
  await flutterLocalNotificationsPlugin.show(
    id: notifId,
    title: title,
    body: message,
    notificationDetails: NotificationDetails(android: androidDetails),
  );

  // Store to notification history
  await _saveToNotifHistory(title, message);
}

Future<void> _saveToNotifHistory(String title, String message) async {
  try {
    final prefs = PrefsCache.instance;
    final entry = {
      'msg': message,
      'title': title,
      'ts': DateTime.now().toIso8601String(),
      'source': 'background',
    };
    final raw = prefs.getStringList('notif_history') ?? [];
    raw.insert(0, jsonEncode(entry));
    if (raw.length > 100) raw.removeLast();
    await prefs.setStringList('notif_history', raw);

    // Also save to pending queue for in-app display
    final pendingRaw = prefs.getString('pending_proactive_messages') ?? '[]';
    final List<dynamic> pendingList = [];
    try {
      final decoded = jsonDecode(pendingRaw);
      if (decoded is List) pendingList.addAll(decoded);
    } catch (_) { /* skip corrupt stored entry; keep defaults */ }
    pendingList.add({
      'role': 'assistant',
      'content': message,
      'ts': DateTime.now().toIso8601String(),
    });
    if (pendingList.length > 50)
      pendingList.removeRange(0, pendingList.length - 50);
    await prefs.setString(
      'pending_proactive_messages',
      jsonEncode(pendingList),
    );
  } catch (e) {
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[ProactiveWorker] _saveToNotifHistory failed: $e',
      );
  }
}

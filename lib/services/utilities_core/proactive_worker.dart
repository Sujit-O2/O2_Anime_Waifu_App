import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:workmanager/workmanager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:anime_waifu/services/prefs_cache.dart';

// Platform interface for Flutter plugin access
class _PlatformBindings {
  static Future<void> ensureInitialized() async {
    WidgetsFlutterBinding.ensureInitialized();
  }
}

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
      debugPrint('[ProactiveWorker] Native background task triggered: $task');

    int retryCount = 0;
    while (retryCount <= _maxApiRetries) {
      try {
        if (task != proactiveTaskName) {
          return Future.value(true);
        }

        // 1. Initialize dependencies for background isolate with health check
        await _PlatformBindings.ensureInitialized();
        await PrefsCache.ensureInitialized();

        // Load environment with retry
        try {
          await dotenv.load();
        } catch (loadError) {
          if (kDebugMode)
            debugPrint('[ProactiveWorker] .env load error: $loadError');
        }

        final prefs = PrefsCache.instance;

        // Check if true background check-ins are enabled
        final enabled = prefs.getBool(_bgEnabledPrefKey) ?? true;
        if (!enabled) {
          if (kDebugMode)
            debugPrint(
                '[ProactiveWorker] True background check-ins disabled. Skipping.');
          return Future.value(true);
        }

        // Battery-aware throttling with stale-state detection and self-heal
        final nowEpochMs = DateTime.now().millisecondsSinceEpoch;
        final lastRunEpochMs = prefs.getInt(_lastBgRunEpochMsKey) ?? 0;
        final minIntervalSecs =
            (prefs.getInt(_proactiveIntervalSecondsPrefKey) ??
                    _minInterval.inSeconds)
                .clamp(_minInterval.inSeconds, _maxInterval.inSeconds);
        final elapsedSecs = (nowEpochMs - lastRunEpochMs) ~/ 1000;

        // Stale-state detection: if scheduler looks stale for more than 48h, re-sync
        if (lastRunEpochMs > 0 &&
            (nowEpochMs - lastRunEpochMs) > 48 * 60 * 60 * 1000) {
          if (kDebugMode)
            debugPrint(
                '[ProactiveWorker] Detected stale scheduler, re-syncing...');
          await syncProactiveBackgroundSchedule();
          final healPrefs = PrefsCache.instance;
          await healPrefs.setInt(_lastBgHealEpochMsKey, nowEpochMs);
          final currentHealCount = healPrefs.getInt(_bgHealCountKey) ?? 0;
          await healPrefs.setInt(_bgHealCountKey, currentHealCount + 1);
        }

        if (elapsedSecs < minIntervalSecs) {
          if (kDebugMode) {
            debugPrint(
              '[ProactiveWorker] Skipping due to min interval. Elapsed=${elapsedSecs}s, required=${minIntervalSecs}s',
            );
          }
          return Future.value(true);
        }
        await prefs.setInt(_lastBgRunEpochMsKey, nowEpochMs);

        // 2. Fetch API Key and Preferences with retry logic
        String apiKey = '';
        for (int attempt = 0; attempt < _maxApiRetries; attempt++) {
          apiKey = prefs.getString('dev_api_key_override') ?? '';
          if (apiKey.isEmpty) {
            apiKey = dotenv.env['API_KEY'] ?? dotenv.env['GROQ_API_KEY'] ?? '';
          }
          if (apiKey.isNotEmpty) break;

          if (kDebugMode)
            debugPrint(
                '[ProactiveWorker] Attempt ${attempt + 1}: No API key found, retrying...');
          await Future.delayed(
              Duration(seconds: 1 << attempt)); // Exponential backoff
        }

        if (apiKey.isEmpty) {
          if (kDebugMode)
            debugPrint(
                '[ProactiveWorker] No API key found after retries. Skipping.');
          await prefs.setString(_lastBgErrorKey,
              'No API key found after $_maxApiRetries retries');
          return Future.value(true);
        }

        String model = prefs.getString('dev_model_override') ?? '';
        if (model.isEmpty) {
          model = dotenv.env['MODEL'] ?? 'llama-3.3-70b-versatile';
        }

        String apiUrl = prefs.getString('dev_api_url_override') ?? '';
        if (apiUrl.isEmpty) {
          apiUrl = dotenv.env['API_URL'] ??
              'https://api.groq.com/openai/v1/chat/completions';
        }

        String systemOverride = prefs.getString('dev_system_query') ?? '';

        String activeSysPrompt =
            'You are Zero Two from Darling in the FranXX — a confident, flirty, and possessive anime companion. You send short, teasing check-in messages when your darling is away. Keep it under 18 words, tastefully seductive, no asterisks.';
        if (systemOverride.isNotEmpty) {
          activeSysPrompt = systemOverride;
        }

        const prompt =
            "[SYSTEM NOTIFICATION: The user hasn't opened the app in a while. Generate a flirty, teasing, intimate check-in message as Zero Two. Be playful and seductive but tasteful. Under 18 words. No asterisks or actions. Examples: 'Missing you already, darling~ come back to me 💕', 'I've been thinking about you all day... don't keep me waiting 🌸', 'Your waifu is getting lonely... and a little jealous 😏💋']";

        // 3. Generate Message via API with retry, timeout, and backoff
        http.Response? resp;
        for (int attempt = 0; attempt < _maxApiRetries; attempt++) {
          try {
            resp = await http
                .post(
                  Uri.parse(apiUrl),
                  headers: {
                    'Authorization': 'Bearer $apiKey',
                    'Content-Type': 'application/json'
                  },
                  body: jsonEncode({
                    'model': model,
                    'messages': [
                      {'role': 'system', 'content': activeSysPrompt},
                      {'role': 'user', 'content': prompt}
                    ],
                    'temperature': 0.8,
                    'max_tokens': 50,
                  }),
                )
                .timeout(_apiTimeout);
            if (resp.statusCode == 200) break;
            await Future.delayed(
                Duration(seconds: 1 << attempt)); // Exponential backoff
          } on TimeoutException catch (e) {
            if (kDebugMode)
              debugPrint(
                  '[ProactiveWorker] API timeout attempt ${attempt + 1}: $e');
            if (attempt == _maxApiRetries - 1) rethrow;
          }
        }

        if (resp != null && resp.statusCode == 200) {
          final data = (jsonDecode(resp.body) as Map<String, dynamic>)
              .cast<String, dynamic>();
          final choices = data['choices'] as List?;
          if (choices == null || choices.isEmpty) {
            throw Exception('API response missing choices');
          }
          final choice = choices[0];
          final choiceMap = choice is Map<String, dynamic> ? choice : <String, dynamic>{};
          final message = choiceMap['message'];
          final messageMap = message is Map<String, dynamic> ? message : <String, dynamic>{};
          final content = messageMap['content'];
          final aiMessage = content is String ? content : '';
          if (kDebugMode)
            debugPrint('[ProactiveWorker] Generated message: $aiMessage');

          // 4. Push to Local Notifications with health tracking
          await _showNotification(aiMessage);
          await prefs.setInt(_lastBgSuccessEpochMsKey, nowEpochMs);
          await prefs.setString(_lastBgMessageKey, aiMessage.toString());
          await prefs.remove(_lastBgErrorKey);

          return Future.value(true);
        } else {
          throw Exception('API returned status: ${resp?.statusCode}');
        }
      } catch (e) {
        final prefs = PrefsCache.instance;
        final errorMsg = e.toString();
        await prefs.setString(_lastBgErrorKey, errorMsg);
        if (kDebugMode)
          debugPrint(
              '[ProactiveWorker] Task failed (attempt ${retryCount + 1}): $errorMsg');

        if (retryCount < _maxApiRetries) {
          await Future.delayed(
              Duration(seconds: 1 << retryCount)); // Exponential backoff
          retryCount++;
          continue;
        }
        return Future.value(true);
      }
    }
    return Future.value(true);
  });
}

Future<Map<String, Object?>> getProactiveBackgroundTelemetry() async {
  final prefs = PrefsCache.instance;
  return <String, Object?>{
    'enabled': prefs.getBool(_bgEnabledPrefKey) ?? false,
    'intervalSeconds': prefs.getInt(_proactiveIntervalSecondsPrefKey) ??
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
  final enabled = prefs.getBool(_bgEnabledPrefKey) ?? true; // Default to enabled
  await configureProactiveBackgroundTask(
    enabled: enabled,
  );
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

  if (kDebugMode) debugPrint('[ProactiveWorker] Scheduled every ${safeMinutes}min');
}

/// Singleton notification plugin to avoid creating a new instance per call.
/// Creating multiple instances conflicts with the main isolate's plugin.
FlutterLocalNotificationsPlugin? _notifPlugin;
bool _notifInitialized = false;
FlutterLocalNotificationsPlugin get _flutterLocalNotificationsPlugin {
  _notifPlugin ??= FlutterLocalNotificationsPlugin();
  return _notifPlugin!;
}

Future<void> _showNotification(String message) async {
  final flutterLocalNotificationsPlugin = _flutterLocalNotificationsPlugin;

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@drawable/ic_stat_waifu');

  // Only initialize once
  if (!_notifInitialized) {
    await flutterLocalNotificationsPlugin.initialize(
      settings: const InitializationSettings(android: initializationSettingsAndroid),
      onDidReceiveNotificationResponse: (details) {
        // Tap opens the app
      },
    );
    _notifInitialized = true;
  }

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'zero_two_checkin',
    'Zero Two Messages',
    description: 'Messages and check-ins from your waifu',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
    enableLights: true,
    ledColor: Color(0xFFFF0057),
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  final titles = [
    'Zero Two',
    'Your Darling',
    'Zero Two misses you',
    'Zero Two',
    'Zero Two',
  ];
  final title = titles[DateTime.now().millisecondsSinceEpoch % titles.length];

  // Load the large icon image (safe fallback if rootBundle unavailable in isolate)
  Uint8List? largeIconBytes;
  try {
    final ByteData largeIconAsset = await rootBundle.load('assets/img/front.png');
    largeIconBytes = largeIconAsset.buffer.asUint8List();
  } catch (_) {
    largeIconBytes = null;
  }

  final androidDetails = AndroidNotificationDetails(
    'zero_two_checkin',
    'Zero Two Messages',
    channelDescription: 'Messages and check-ins from your waifu',
    importance: Importance.max, // Changed to max importance for visual impact
    priority: Priority.high,
    color: const Color(0xFFFF4FA8),
    ledColor: const Color(0xFFFF4FA8),
    ledOnMs: 300,
    ledOffMs: 700,
    ticker: message,
    largeIcon: largeIconBytes != null ? ByteArrayAndroidBitmap(largeIconBytes) : null,
    styleInformation: largeIconBytes != null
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
    final pendingList = (jsonDecode(pendingRaw) as List).cast<dynamic>();
    pendingList.add({
      'role': 'assistant',
      'content': message,
      'ts': DateTime.now().toIso8601String(),
    });
    if (pendingList.length > 50) pendingList.removeRange(0, pendingList.length - 50);
    await prefs.setString('pending_proactive_messages', jsonEncode(pendingList));
  } catch (e) {
    if (kDebugMode) debugPrint('[ProactiveWorker] _saveToNotifHistory failed: $e');
  }
}

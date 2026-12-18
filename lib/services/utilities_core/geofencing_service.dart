import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:geolocator/geolocator.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

const String _zeroTwoSystemExtra = '';

class GeofencingService {
  static const int _alarmId = 99991;
  static const double _radiusMeters = 200.0;

  static Future<void> initialize() async {
    await AndroidAlarmManager.initialize();

    // Start periodic background task every 30 minutes (battery-optimized)
    await AndroidAlarmManager.periodic(
      const Duration(minutes: 30),
      _alarmId,
      _checkLocationTask,
      wakeup: true,
      exact: false,
      rescheduleOnReboot: true,
    );
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[Geofencing] Service initialized & alarm scheduled.',
      );
  }

  static Future<void> stop() async {
    await AndroidAlarmManager.cancel(_alarmId);
    if (kDebugMode) AppLogger.debug('Auto', '[Geofencing] Service stopped.');
  }

  @pragma('vm:entry-point')
  static Future<void> _checkLocationTask() async {
    // No WidgetsFlutterBinding.ensureInitialized() here: android_alarm_manager_plus
    // already initializes the binding inside its own background callback
    // dispatcher, so calling it again is redundant.
    if (kDebugMode)
      AppLogger.debug('Auto', '[Geofencing] Background check started...');

    final prefs = PrefsCache.instance;

    // Ensure Location Permissions
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Geofencing] Location services are disabled.');
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Geofencing] Location permissions denied.');
      return;
    }

    // Get current location
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 15),
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[Geofencing] Failed to get position in background: $e',
        );
      return;
    }

    // Load Zones
    final homeLat = prefs.getDouble('geofence_home_lat');
    final homeLng = prefs.getDouble('geofence_home_lng');
    final workLat = prefs.getDouble('geofence_work_lat');
    final workLng = prefs.getDouble('geofence_work_lng');
    final gymLat = prefs.getDouble('geofence_gym_lat');
    final gymLng = prefs.getDouble('geofence_gym_lng');

    String currentZone = 'Away';

    if (homeLat != null && homeLng != null) {
      final dist = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        homeLat,
        homeLng,
      );
      if (dist <= _radiusMeters) currentZone = 'Home';
    }

    if (currentZone == 'Away' && workLat != null && workLng != null) {
      final dist = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        workLat,
        workLng,
      );
      if (dist <= _radiusMeters) currentZone = 'Work';
    }

    if (currentZone == 'Away' && gymLat != null && gymLng != null) {
      final dist = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        gymLat,
        gymLng,
      );
      if (dist <= _radiusMeters) currentZone = 'Gym';
    }

    final lastZone = prefs.getString('last_geofence_zone') ?? 'Away';

    if (currentZone != lastZone) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[Geofencing] Zone changed from $lastZone to $currentZone',
        );
      await prefs.setString('last_geofence_zone', currentZone);

      if (currentZone != 'Away') {
        // Trigger Proactive AI Greeting!
        await _fireProactiveGreeting(currentZone);
      }
    } else {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Geofencing] Still in zone: $currentZone');
    }
  }

  static Future<void> _fireProactiveGreeting(String zone) async {
    try {
      
      const apiKey = (bool.hasEnvironment('GROQ_API_KEY') ? String.fromEnvironment('GROQ_API_KEY') : null) ?? '';
      if (apiKey.isEmpty) return;

      String prompt = '';
      switch (zone) {
        case 'Home':
          prompt =
              '[SYSTEM NOTIFICATION: The user has just arrived back Home safely. Generate an unprompted, warm, and happy greeting welcoming them home and asking how their trip or day was.]';
          break;
        case 'Work':
          prompt =
              '[SYSTEM NOTIFICATION: The user has just arrived at their Workplace/Office. Generate an unprompted, encouraging message wishing them a productive day.]';
          break;
        case 'Gym':
          prompt =
              '[SYSTEM NOTIFICATION: The user has just arrived at the Gym. Generate an unprompted, energetic, and highly supportive message hyping them up for their workout.]';
          break;
      }

      final sysPrompt =
          '''You are an anime character, my wife, ${WaifuProfiles.current.name}. 
Speak directly to me as "${WaifuProfiles.currentPetName}". You are possessive, loving, and slightly tsundere. 
Keep your response under 25 words. Do not use asterisks or actions.
$_zeroTwoSystemExtra''';

      final resp = await secureHttpClient
          .post(
            Uri.parse(ApiConfig.groqChatUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'openai/gpt-oss-120b',
              'messages': AiRequestContextLimiter.limitConversationText([
                {'role': 'system', 'content': sysPrompt},
                {'role': 'user', 'content': prompt},
              ]),
              'temperature': 0.8,
              'max_tokens': 100,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is! Map) return;
        final choices = (decoded['choices'] as List?) ?? [];
        if (choices.isEmpty) return;
        final firstChoice = choices[0];
        if (firstChoice is! Map) return;
        final messageMap = firstChoice['message'];
        if (messageMap is! Map) return;
        final aiMessage = messageMap['content']?.toString();
        if (aiMessage == null || aiMessage.isEmpty) return;

        // For simplicity: save to shared prefs as "proactive_greet_queue", which main.dart polls.
        final prefs = PrefsCache.instance;
        await prefs.setString('proactive_greet_queue', aiMessage);

        // Try playing a silent ring or popping a notification if a package exists.
        if (kDebugMode)
          AppLogger.debug('Auto', '[Geofencing] Gen Greeting: $aiMessage');
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Geofencing] AI trigger error: $e');
    }
  }
}

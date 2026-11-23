import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class DailyBriefingService {
  DailyBriefingService._();
  static final DailyBriefingService instance = DailyBriefingService._();

  static const String _briefingKey = 'daily_briefing_v1';
  static const String _lastGeneratedKey = 'daily_briefing_last_generated';

  Future<Map<String, String>> _fetchWeather() async {
    try {
      const apiKey =
          (bool.hasEnvironment('OPENWEATHER_API_KEY')
              ? String.fromEnvironment('OPENWEATHER_API_KEY')
              : null) ??
          '';
      const city =
          (bool.hasEnvironment('DEFAULT_CITY')
              ? String.fromEnvironment('DEFAULT_CITY')
              : null) ??
          'Bhubaneswar';

      if (apiKey.isNotEmpty) {
        final uri = Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?q=${Uri.encodeQueryComponent(city)}&appid=$apiKey&units=metric&lang=en',
        );
        final res = await secureHttpClient
            .get(uri)
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map) {
            final data = Map<String, dynamic>.from(decoded);
            final name = data['name']?.toString() ?? city;
            final main = data['main'] is Map
                ? Map<String, dynamic>.from(data['main'] as Map)
                : const <String, dynamic>{};
            final rawWeather = data['weather'];
            final weather =
                rawWeather is List &&
                    rawWeather.isNotEmpty &&
                    rawWeather.first is Map
                ? Map<String, dynamic>.from(rawWeather.first as Map)
                : const <String, dynamic>{};
            final temp = (main['temp'] as num?)?.toStringAsFixed(1) ?? '?';
            final feelsLike =
                (main['feels_like'] as num?)?.toStringAsFixed(1) ?? '?';
            final humidity = main['humidity']?.toString() ?? '?';
            final desc = weather['description']?.toString() ?? 'unknown';
            final wind = (data['wind'] as Map?)?['speed']?.toString() ?? '?';
            final icon = weather['icon']?.toString() ?? '';
            return {
              'location': name,
              'temp': temp,
              'feels_like': feelsLike,
              'humidity': humidity,
              'description': desc,
              'wind': wind,
              'icon': icon,
            };
          }
        }
      }

      final wttrUri = Uri.parse(
        'https://wttr.in/${Uri.encodeQueryComponent(city)}?format=j1',
      );
      final wttrRes = await secureHttpClient
          .get(wttrUri)
          .timeout(const Duration(seconds: 10));
      if (wttrRes.statusCode == 200) {
        final decoded = jsonDecode(wttrRes.body);
        if (decoded is Map) {
          final data = Map<String, dynamic>.from(decoded);
          final rawCurrent = data['current_condition'];
          final current =
              rawCurrent is List &&
                  rawCurrent.isNotEmpty &&
                  rawCurrent.first is Map
              ? Map<String, dynamic>.from(rawCurrent.first as Map)
              : const <String, dynamic>{};
          final rawNearest = data['nearest_area'];
          final nearestArea =
              rawNearest is List &&
                  rawNearest.isNotEmpty &&
                  rawNearest.first is Map
              ? Map<String, dynamic>.from(rawNearest.first as Map)
              : const <String, dynamic>{};
          final areaNameList = nearestArea['areaName'];
          final areaName =
              areaNameList is List &&
                  areaNameList.isNotEmpty &&
                  areaNameList.first is Map
              ? (areaNameList.first as Map)['value']?.toString() ?? city
              : city;
          final weatherDescList = current['weatherDesc'];
          final weatherDesc =
              weatherDescList is List &&
                  weatherDescList.isNotEmpty &&
                  weatherDescList.first is Map
              ? (weatherDescList.first as Map)['value']?.toString() ?? 'unknown'
              : 'unknown';
          final temp = current['temp_C']?.toString() ?? '?';
          final feelsLike = current['FeelsLikeC']?.toString() ?? '?';
          final humidity = current['humidity']?.toString() ?? '?';
          final wind = current['windspeedKmph']?.toString() ?? '?';
          return {
            'location': areaName,
            'temp': temp,
            'feels_like': feelsLike,
            'humidity': humidity,
            'description': weatherDesc,
            'wind': wind,
            'icon': '',
          };
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Weather error: $e');
    }
    return {
      'location': 'Unknown',
      'temp': '?',
      'feels_like': '?',
      'humidity': '?',
      'description': 'unavailable',
      'wind': '?',
      'icon': '',
    };
  }

  Future<List<Map<String, dynamic>>> _fetchReminders() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString('assistant_reminders_v1');
      if (raw == null) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((r) {
            final triggerStr = r['triggerAt']?.toString() ?? '';
            final triggerAt = DateTime.tryParse(triggerStr);
            if (triggerAt == null) return false;
            return triggerAt.isAfter(todayStart) &&
                triggerAt.isBefore(todayEnd);
          })
          .toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Reminders error: $e');
      return [];
    }
  }

  Future<List<String>> _fetchMemories() async {
    try {
      final prefs = PrefsCache.instance;
      final memData = prefs.getString('memory_stack_data');
      if (memData == null || memData.isEmpty) return [];

      final decodedRaw = jsonDecode(memData);
      if (decodedRaw is! Map) return [];
      final decoded = Map<String, dynamic>.from(decodedRaw);
      final short = decoded['short'] is List ? (decoded['short'] as List) : [];
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final todayMemories = <String>[];
      for (final entry in short) {
        if (entry is! Map) continue;
        final map = Map<String, dynamic>.from(entry);
        final timeStr = map['time']?.toString() ?? '';
        if (timeStr.isNotEmpty) {
          final time = DateTime.tryParse(timeStr);
          if (time != null &&
              time.isAfter(todayStart.subtract(const Duration(days: 1)))) {
            todayMemories.add(map['text']?.toString() ?? '');
          }
        }
      }
      return todayMemories.take(5).toList();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Memories error: $e');
      return [];
    }
  }

  Future<String> _generateAITip(Map<String, dynamic> context) async {
    try {
      final weatherDesc = context['weather']?['description'] ?? 'unknown';
      final temp = context['weather']?['temp'] ?? '?';
      final remindersCount = (context['reminders'] as List?)?.length ?? 0;
      final memoriesCount = (context['memories'] as List?)?.length ?? 0;

      final prompt =
          '''You are ${WaifuProfiles.current.name}, a caring and playful anime waifu companion.
Based on this data, give a short, warm, personalized tip for today (2-3 sentences max). Use emojis. Be encouraging and sweet.

Weather: $weatherDesc, $temp C
Reminders today: $remindersCount
Recent memories: $memoriesCount

Respond with ONLY the tip, nothing else.''';

      final response = await ApiService().sendConversation([
        {'role': 'user', 'content': prompt},
      ]);
      return response;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] AI tip error: $e');
      final petName = WaifuProfiles.currentPetName;
      final tips = [
        'Remember to take breaks and stay hydrated, $petName~ 💕',
        'You\'re doing amazing! Keep pushing forward today~ ⭐',
        'Don\'t forget to smile today — it suits you, $petName~ 🌸',
        'Every small step counts. Keep going~ ✨',
        'Today is full of possibilities! Let\'s make it count, $petName~ 🔥',
      ];
      return tips[DateTime.now().millisecondsSinceEpoch % tips.length];
    }
  }

  Future<Map<String, dynamic>> generateBriefing() async {
    if (kDebugMode)
      AppLogger.debug('Auto', '[DailyBriefing] Generating briefing...');

    final weather = await _fetchWeather();
    final reminders = await _fetchReminders();
    final memories = await _fetchMemories();

    final context = {
      'weather': weather,
      'reminders': reminders,
      'memories': memories,
    };

    final aiTip = await _generateAITip(context);

    final now = DateTime.now();
    final briefing = {
      'date':
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      'generated_at': now.toIso8601String(),
      'weather': weather,
      'calendar': _generateCalendarSection(),
      'tasks': _generateTasksSection(),
      'reminders': reminders.map((r) => r['text'].toString()).toList(),
      'memories': memories,
      'ai_tip': aiTip,
    };

    await _saveBriefing(briefing);
    return briefing;
  }

  List<Map<String, String>> _generateCalendarSection() {
    final now = DateTime.now();
    final events = <Map<String, String>>[];

    final hour = now.hour;
    if (hour < 5) {
      events.add({
        'time': 'Night',
        'event': 'Rest now, tomorrow is a fresh start~ 🌙',
      });
    } else if (hour < 12) {
      events.add({
        'time': 'Morning',
        'event': 'Start your day with energy~ ☀️',
      });
    } else if (hour < 17) {
      events.add({
        'time': 'Afternoon',
        'event': 'Power through your tasks~ 💪',
      });
    } else {
      events.add({'time': 'Evening', 'event': 'Wind down and relax~ 🌙'});
    }

    events.add({
      'time': 'All Day',
      'event': 'Stay amazing, ${WaifuProfiles.currentPetName}~ ✨',
    });
    return events;
  }

  List<Map<String, String>> _generateTasksSection() {
    return [
      {'title': 'Check your goals', 'status': 'pending', 'priority': 'medium'},
      {
        'title': 'Review today\'s progress',
        'status': 'pending',
        'priority': 'low',
      },
    ];
  }

  Future<void> _saveBriefing(Map<String, dynamic> briefing) async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.setString(_briefingKey, jsonEncode(briefing));
      await prefs.setString(
        _lastGeneratedKey,
        DateTime.now().toIso8601String(),
      );
      if (kDebugMode) AppLogger.debug('Auto', '[DailyBriefing] Briefing saved');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[DailyBriefing] Save error: $e');
    }
  }

  Future<Map<String, dynamic>?> getBriefing() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_briefingKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);

      final storedDate = data['date'] as String? ?? '';
      final today = DateTime.now();
      final todayKey =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      if (storedDate != todayKey) {
        return null;
      }

      return data;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[DailyBriefing] Get error: $e');
      return null;
    }
  }

  Future<void> clearBriefing() async {
    try {
      final prefs = PrefsCache.instance;
      await prefs.remove(_briefingKey);
      await prefs.remove(_lastGeneratedKey);
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Briefing cleared');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Clear error: $e');
    }
  }

  Future<DateTime?> getLastGenerated() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getString(_lastGeneratedKey);
      if (raw == null || raw.isEmpty) return null;
      return DateTime.parse(raw);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[DailyBriefing] Last generated error: $e');
      return null;
    }
  }
}

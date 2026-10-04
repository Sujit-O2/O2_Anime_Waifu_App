import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/launcher/launcher_memory_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';

class SuggestionEngine {
  SuggestionEngine._();

  static List<String> generateDefaults() {
    return [
      "What's the weather?",
      'Check notifications',
      'Set a reminder',
      'Play music',
      'Open WhatsApp',
    ];
  }

  static String resolveUserName() {
    return UserProfileService.instance.name.isNotEmpty
        ? UserProfileService.instance.name
        : '';
  }

  static Future<List<String>> loadSmartSuggestions({
    required int notificationCount,
  }) async {
    final scores = <String, double>{};
    final names = <String, String>{};

    void add(String pkg, String name, double weight) {
      if (pkg.isEmpty || name.isEmpty) return;
      scores[pkg] = (scores[pkg] ?? 0) + weight;
      names[pkg] = name;
    }

    try {
      final bridge = AndroidBridge.instance;
      final hour = DateTime.now().hour;

      final hourly = await LauncherMemoryService.instance.getHourlySuggestions(
        hour,
      );
      for (var i = 0; i < hourly.length; i++) {
        add(
          hourly[i]['package_name'] as String? ?? '',
          hourly[i]['app_name'] as String? ?? '',
          (hourly.length - i) * 3.0,
        );
      }

      final usage = await bridge.getUsageStats();
      final top = usage.apps.take(10).toList();
      for (var i = 0; i < top.length; i++) {
        add(top[i].packageName, top[i].name, (top.length - i) * 1.0);
      }

      final recents = await bridge.getRecentApps(limit: 8);
      for (var i = 0; i < recents.length; i++) {
        add(
          recents[i].packageName,
          recents[i].name,
          (recents.length - i) * 0.8,
        );
      }
    } catch (e, st) {
      AppLogger.debug(
        'Auto',
        'SuggestionEngine.loadSmartSuggestions failed: $e',
      );
    }

    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final fresh = ranked.take(4).map((e) {
      final name = names[e.key] ?? '';
      return 'Open $name';
    }).toList();

    fresh.add("What's the weather?");
    fresh.add(notificationCount > 0 ? 'Check notifications' : 'Set a reminder');

    return fresh;
  }
}

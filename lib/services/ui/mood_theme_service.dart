// TODO(#133): Widget code in services — AdaptiveThemeWrapper is a StatelessWidget.
// Move to lib/widgets/adaptive_theme_wrapper.dart and re-export. Keep service
// pure per architecture boundary.
import 'package:flutter/material.dart';
import 'package:anime_waifu/services/prefs_cache.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

class MoodThemeService {
  static final MoodThemeService _instance = MoodThemeService._();
  factory MoodThemeService() => _instance;
  MoodThemeService._();

  /// Explicit singleton accessor for #19
  static MoodThemeService get instance => _instance;

  static final Map<WaifuMood, Map<String, Color>> _moodColors = {
    WaifuMood.happy: {
      'primary': const Color(0xFFFF69B4),
      'secondary': const Color(0xFFFF1493),
      'accent': const Color(0xFFFFD700),
      'background': const Color(0xFF1a0022),
    },
    WaifuMood.clingy: {
      'primary': const Color(0xFFFF69B4),
      'secondary': const Color(0xFFFF1493),
      'accent': const Color(0xFFFF0000),
      'background': const Color(0xFF220011),
    },
    WaifuMood.jealous: {
      'primary': const Color(0xFFFF4500),
      'secondary': LauncherColors.orange,
      'accent': const Color(0xFFFF0000),
      'background': const Color(0xFF1a0000),
    },
    WaifuMood.playful: {
      'primary': const Color(0xFFFF69B4),
      'secondary': const Color(0xFFFFD700),
      'accent': const Color(0xFFFFA500),
      'background': const Color(0xFF001a1a),
    },
    WaifuMood.sad: {
      'primary': const Color(0xFF808080),
      'secondary': const Color(0xFF696969),
      'accent': const Color(0xFFC0C0C0),
      'background': const Color(0xFF0a0a0a),
    },
    WaifuMood.cold: {
      'primary': const Color(0xFFA9A9A9),
      'secondary': const Color(0xFF808080),
      'accent': const Color(0xFFD3D3D3),
      'background': const Color(0xFF0d0d0d),
    },
    WaifuMood.guarded: {
      'primary': const Color(0xFF4B0082),
      'secondary': const Color(0xFF8A2BE2),
      'accent': const Color(0xFF9370DB),
      'background': const Color(0xFF0a001a),
    },
    WaifuMood.sleepy: {
      'primary': const Color(0xFF006400),
      'secondary': const Color(0xFF007A00),
      'accent': const Color(0xFF98FB98),
      'background': const Color(0xFF000a00),
    },
  };

  ValueNotifier<Color> primaryColor = ValueNotifier(const Color(0xFFFF69B4));
  ValueNotifier<Color> secondaryColor = ValueNotifier(const Color(0xFFFF1493));
  ValueNotifier<Color> accentColor = ValueNotifier(const Color(0xFFFFD700));
  ValueNotifier<Color> backgroundColor = ValueNotifier(const Color(0xFF1a0022));

  void updateMood(WaifuMood mood) {
    final colors = _moodColors[mood] ?? _moodColors[WaifuMood.happy]!;
    primaryColor.value = colors['primary']!;
    secondaryColor.value = colors['secondary']!;
    accentColor.value = colors['accent']!;
    backgroundColor.value = colors['background']!;
    _persistMood(mood);
  }

  Future<void> _persistMood(WaifuMood mood) async {
    await PrefsCache.instance.setString('last_mood', mood.name);
  }

  WaifuMood? getCachedMood() {
    final moodName = PrefsCache.instance.getString('last_mood') ?? '';
    return WaifuMood.values.where((m) => m.name == moodName).firstOrNull;
  }
}

// TODO(#133): Move to lib/widgets/ — see file header.
class AdaptiveThemeWrapper extends StatelessWidget {
  final Widget child;
  const AdaptiveThemeWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: MoodThemeService().primaryColor,
      builder: (_, primary, __) {
        return ValueListenableBuilder<Color>(
          valueListenable: MoodThemeService().backgroundColor,
          builder: (_, bg, __) {
            return AnimatedTheme(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: primary,
                  surface: bg,
                ),
              ),
              child: child,
            );
          },
        );
      },
    );
  }
}

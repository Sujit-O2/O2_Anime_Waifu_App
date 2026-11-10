import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'dart:ui' show Color;
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

export 'package:anime_waifu/widgets/adaptive_theme_wrapper.dart'
    show AdaptiveThemeWrapper;

class MoodThemeService {
  static final MoodThemeService _instance = MoodThemeService._();
  factory MoodThemeService() => _instance;
  MoodThemeService._();

  /// Explicit singleton accessor for #19
  static MoodThemeService get instance => _instance;

  static final Map<WaifuMood, Map<String, Color>> _moodColors = {
    WaifuMood.happy: {
      'primary': AppPalette.cFFFF69B4,
      'secondary': AppPalette.cFFFF1493,
      'accent': AppPalette.cFFFFD700,
      'background': AppPalette.cFF1A0022,
    },
    WaifuMood.clingy: {
      'primary': AppPalette.cFFFF69B4,
      'secondary': AppPalette.cFFFF1493,
      'accent': AppPalette.cFFFF0000,
      'background': AppPalette.cFF220011,
    },
    WaifuMood.jealous: {
      'primary': AppPalette.cFFFF4500,
      'secondary': LauncherColors.orange,
      'accent': AppPalette.cFFFF0000,
      'background': AppPalette.cFF1A0000,
    },
    WaifuMood.playful: {
      'primary': AppPalette.cFFFF69B4,
      'secondary': AppPalette.cFFFFD700,
      'accent': AppPalette.cFFFFA500,
      'background': AppPalette.cFF001A1A,
    },
    WaifuMood.sad: {
      'primary': AppPalette.cFF808080,
      'secondary': AppPalette.cFF696969,
      'accent': AppPalette.cFFC0C0C0,
      'background': AppPalette.cFF0A0A0A,
    },
    WaifuMood.cold: {
      'primary': AppPalette.cFFA9A9A9,
      'secondary': AppPalette.cFF808080,
      'accent': AppPalette.cFFD3D3D3,
      'background': AppPalette.cFF0D0D0D,
    },
    WaifuMood.guarded: {
      'primary': AppPalette.cFF4B0082,
      'secondary': AppPalette.cFF8A2BE2,
      'accent': AppPalette.cFF9370DB,
      'background': AppPalette.cFF0A001A,
    },
    WaifuMood.sleepy: {
      'primary': AppPalette.cFF006400,
      'secondary': AppPalette.cFF007A00,
      'accent': AppPalette.cFF98FB98,
      'background': AppPalette.cFF000A00,
    },
  };

  ValueNotifier<Color> primaryColor = ValueNotifier(AppPalette.cFFFF69B4);
  ValueNotifier<Color> secondaryColor = ValueNotifier(AppPalette.cFFFF1493);
  ValueNotifier<Color> accentColor = ValueNotifier(AppPalette.cFFFFD700);
  ValueNotifier<Color> backgroundColor = ValueNotifier(AppPalette.cFF1A0022);

  void updateMood(WaifuMood mood) {
    final colors = _moodColors[mood] ??
        _moodColors[WaifuMood.happy] ??
        const <String, Color>{};
    if (colors['primary'] case final Color c) primaryColor.value = c;
    if (colors['secondary'] case final Color c) secondaryColor.value = c;
    if (colors['accent'] case final Color c) accentColor.value = c;
    if (colors['background'] case final Color c) backgroundColor.value = c;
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

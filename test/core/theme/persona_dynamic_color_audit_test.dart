import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const brandHexes = <String>[
    '0xFFFF1744',
    '0xFF7DD8FF',
    '0xFF00E5FF',
    '0xFFFF6D00',
  ];

  const allowedRawUses = <String, String>{
    'lib/config/app_palette.dart': 'canonical brand palette definitions',
    'lib/screens/creative/cosplay_guide_page.dart': 'source-specific tag color',
    'lib/screens/social/chat_cards_page.dart': 'social card metadata',
    'lib/screens/social/collaborative_playlist_page.dart': 'mood category data',
    'lib/screens/social/ai_pen_pal_page.dart': 'pen-pal identity data',
    'lib/screens/utilities/multi_agent_brain_page.dart': 'agent category color',
    'lib/screens/productivity/code_review_helper_page.dart': 'severity color',
    'lib/screens/utilities/digital_twin_page.dart': 'agent category color',
    'lib/screens/media/manga_section_page.dart': 'semantic secondary action',
    'lib/screens/utilities/error_memory_page.dart': 'severity color',
    'lib/screens/media/hianime_webview_page.dart': 'source branding',
    'lib/screens/utilities/daily_streak_rewards_page.dart': 'reward tier color',
    'lib/screens/utilities/knowledge_graph_page.dart': 'fallback graph color',
    'lib/screens/utilities/habit_streak_page.dart': 'streak tier color',
    'lib/screens/utilities/ai_photo_animeifier_page.dart': 'style metadata',
    'lib/screens/games/whack_a_mole_page.dart': 'game character color',
    'lib/screens/utilities/mood_wallpaper_page.dart': 'mood gradient metadata',
  };

  const personaFacingFiles = <String>{
    'lib/config/app_themes.dart',
    'lib/models/waifu_profile.dart',
    'lib/screens/ai_tools/ai_personality_modes_page.dart',
    'lib/screens/utilities/multiple_personas_page.dart',
    'lib/screens/utilities/theme_accent_page.dart',
    'lib/screens/utilities/theme_switcher_page.dart',
  };

  bool hasRawBrandColor(String source) =>
      brandHexes.any(source.contains);

  test('raw persona brand colors are confined to documented sources', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in files) {
      final relative = file.path.replaceAll(r'\', '/');
      final source = file.readAsStringSync();
      if (hasRawBrandColor(source)) {
        expect(
          allowedRawUses.containsKey(relative),
          isTrue,
          reason: '$relative uses a raw persona brand color; add it to the '
              'audit allowlist with a reason or use AppPalette',
        );
      }
      if (personaFacingFiles.contains(relative)) {
        expect(
          hasRawBrandColor(source),
          isFalse,
          reason: '$relative must read persona colors from AppPalette or '
              'WaifuProfile.accentColor',
        );
      }
    }
  });
}

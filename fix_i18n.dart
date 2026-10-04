import 'dart:io';

void main() {
  final files = [
    'lib/screens/smart_features/focus_mode_coach_page.dart',
    'lib/screens/smart_features/inbox_copilot_page.dart',
    'lib/screens/smart_features/knowledge_search_page.dart',
    'lib/screens/smart_features/life_timeline_page.dart',
    'lib/screens/smart_features/smart_daily_briefing_page.dart',
    'lib/screens/smart_features/smart_study_page.dart',
    'lib/screens/smart_features/voice_automation_page.dart',
    'lib/screens/social/achievement_room_page.dart',
    'lib/screens/social/achievements_gallery_page.dart',
    'lib/screens/social/achievements_screen.dart',
    'lib/screens/social_advanced/contacts_lookup_page.dart',
    'lib/screens/social_advanced/social_features_page.dart',
    'lib/screens/social/ai_pen_pal_page.dart',
    'lib/screens/social/chat_cards_page.dart',
    'lib/screens/social/collaborative_playlist_page.dart',
  ];

  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) continue;
    
    var content = file.readAsStringSync();
    
    // match Text(\n '...' or Text('...'
    content = content.replaceAllMapped(RegExp(r'([ \t]*)Text\(\s*([\047"])([a-zA-Z].*?)\2'), (match) {
      final indent = match.group(1)!;
      return '$indent// TODO(i18n): wrap with AppLocalizations\n${match.group(0)}';
    });

    file.writeAsStringSync(content);
  }
}

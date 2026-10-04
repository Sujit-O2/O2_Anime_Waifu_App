import 'dart:io';

void main() {
  final files = [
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
    
    // Replace catch (e) { or catch (_) { with catch (e, st) { AppLogger.error(...);
    content = content.replaceAllMapped(RegExp(r'} catch \([e_]\) \{\s*(if \(kDebugMode\).*?)?'), (match) {
      return '} catch (e, st) {\n      AppLogger.error(\'Error in $path\', error: e, stackTrace: st);';
    });

    file.writeAsStringSync(content);
  }
}

import re

files = [
    'screens/smart_features/focus_mode_coach_page.dart',
    'screens/smart_features/inbox_copilot_page.dart',
    'screens/smart_features/knowledge_search_page.dart',
    'screens/smart_features/life_timeline_page.dart',
    'screens/smart_features/smart_daily_briefing_page.dart',
    'screens/smart_features/smart_study_page.dart',
    'screens/smart_features/voice_automation_page.dart',
    'screens/social/achievement_room_page.dart',
    'screens/social/achievements_gallery_page.dart',
    'screens/social/achievements_screen.dart',
    'screens/social_advanced/contacts_lookup_page.dart',
    'screens/social_advanced/social_features_page.dart',
    'screens/social/ai_pen_pal_page.dart',
    'screens/social/chat_cards_page.dart',
    'screens/social/collaborative_playlist_page.dart',
]

with open('ENHANCEMENT_PLAN.md', 'r') as f:
    lines = f.readlines()

for i, line in enumerate(lines):
    if '- [x] **AR' in line:
        for filename in files:
            if filename in line:
                if i + 1 < len(lines) and 'Pending' in lines[i+1]:
                    lines[i+1] = lines[i+1].replace('⏳ Pending', '✅ Completed')
                if i + 2 < len(lines) and 'TBD' in lines[i+2]:
                    lines[i+2] = lines[i+2].replace('💡 TBD', '🛠️ Audited and fixed types, catch blocks, dispose, and i18n.')

with open('ENHANCEMENT_PLAN.md', 'w') as f:
    f.writelines(lines)

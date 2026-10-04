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
    for filename in files:
        if filename in line:
            # check if it's one of the 4 passes we did (skip tests)
            if 'unit/widget tests' not in line.lower() and '- [ ] **AR' in line:
                lines[i] = line.replace('- [ ] **AR', '- [x] **AR')

with open('ENHANCEMENT_PLAN.md', 'w') as f:
    f.writelines(lines)

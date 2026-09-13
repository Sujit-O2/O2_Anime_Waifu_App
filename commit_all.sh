#!/bin/bash

# 2. Launcher UI
git add lib/widgets/launcher/launcher_top_bar.dart lib/screens/launcher/o2_launcher_home.dart lib/screens/home/launcher_shell.dart lib/widgets/launcher/launcher_greeting_hero.dart
git commit -m "feat(launcher): move customize icon to left and keep battery on right"

# 3. Media & Jikan API
git add lib/services/anime_media/free_apis_service.dart lib/screens/media/manga_section_page.dart lib/screens/media/episode_alerts_page.dart lib/screens/media/hianime_webview_page.dart lib/screens/utilities/anime_section_page.dart
git commit -m "fix(media): add offline fallback for Jikan API and fix manga header"

# 4. Games
git add lib/screens/games/anime_quiz_page.dart lib/screens/games/word_association_page.dart lib/screens/games/ditf_trivia_page.dart
git commit -m "fix(games): fix anime quiz images and ditf trivia alignment" || true

# 5. UI Widgets
git add lib/widgets/
git commit -m "style(ui): update premium widgets, glass cards, and spacing"

# 6. Memory & AI removal
git add lib/core/router/app_router.dart
git commit -m "refactor(router): remove deprecated memory and ai_advanced routes" || true

# 7. Utilities - Secret Notes
git add lib/screens/utilities/secret_notes_page.dart
git commit -m "feat(utilities): add forgotten PIN reset for secret notes"

# 8. Profile
git add lib/screens/utilities/profile_screen.dart
git commit -m "feat(profile): show initial letter fallback when photo is missing"

# 9. Social
git add lib/screens/social_advanced/contacts_lookup_page.dart
git commit -m "fix(social): fix contacts lookup UI and parsing"

# 10. Utilities - Features Hub
git add lib/screens/utilities/features_hub_page.dart
git commit -m "refactor(utilities): remove memory & AI sections from features hub"

# 11. Services - Contacts
git add lib/services/integrations/contacts_lookup_service.dart
git commit -m "fix(services): upgrade contacts lookup to support flutter_contacts v2.5.0 API"

# 12. Pubspec
git add pubspec.yaml pubspec.lock
git commit -m "chore(deps): update package dependencies"

# 13. New Features / Services
git add lib/screens/media/book_reader_page.dart lib/services/utilities_core/late_night_service.dart
git commit -m "feat: add book reader page and late night service"

# 14. Test files
git add lib/test_*.dart
git commit -m "test: add testing scripts for jikan, quiz, and FCM"

# 15. Main Settings
git add lib/screens/utilities/main_settings.dart
git commit -m "refactor(settings): clean up main settings and remove memory explorer"

# 16. Services general
git add lib/services/
git commit -m "fix(services): update voice automation and content services"

# 17. Social & Wellness
git add lib/screens/social/ lib/screens/wellness/ lib/screens/wellness_advanced/
git commit -m "fix(social/wellness): minor bug fixes and UI alignment"

# 18. Smart Features
git add lib/screens/smart_features/ lib/screens/search/ lib/screens/rituals/
git commit -m "fix(features): enhance smart features and rituals"

# 19. Utilities general
git add lib/screens/utilities/
git commit -m "fix(utilities): update miscellaneous utility screens"

# 20. Main & leftover
git add .
git commit -m "chore: final cleanup and main app initialization fixes"


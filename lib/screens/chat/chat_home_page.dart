// TODO: Extract ChatHomePage from main.dart into this file.
// ChatHomePage is currently defined in main.dart (lines 728-8001).
// To extract it:
//   1. Move global ValueNotifier declarations (themeNotifier, etc.) to a shared file
//   2. Copy the ChatHomePage class and _ChatHomePageState here
//   3. Replace the definition in main.dart with `export 'chat/chat_home_page.dart';`
//   4. Add all required imports
//
// This was not fully extracted because:
//   - ChatHomePage is tightly coupled to main.dart globals (~20 ValueNotifiers)
//   - It references providers via context.read<>() which is fine
//   - It uses many file-level helper functions also defined in main.dart
//
// See also: lib/core/di/service_locator.dart for DI container setup.

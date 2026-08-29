import 'package:flutter/material.dart';

/// #87 Placeholder for future ChatHomePage extraction.
///
/// `ChatHomePage` currently lives in `lib/main.dart` as a God Object (~5843 lines).
/// This file provides a lightweight placeholder so the import is not dead code
/// and `flutter analyze` does not flag an empty file. When extraction is ready,
/// move the full `ChatHomePage` implementation here and re-export from `main.dart`.
///
/// See `lib/core/di/service_locator.dart` for DI container setup and
/// `ALL_ISSUES.md` #87 for the extraction checklist.
class ChatHomePagePlaceholder extends StatelessWidget {
  const ChatHomePagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Chat — placeholder'),
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'ChatHomePage lives in main.dart',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'This placeholder keeps lib/screens/chat/chat_home_page.dart '
                'from being dead code until the full extraction (#87) lands. '
                'Use the main ChatHomePage from lib/main.dart via LauncherShell.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// TODO(#87): Extract ChatHomePage from main.dart into this file when ready:
//   1. Move global ValueNotifier declarations (themeNotifier, etc.) to a shared file
//   2. Copy the ChatHomePage class and _ChatHomePageState here
//   3. Replace the definition in main.dart with `export 'chat/chat_home_page.dart';`
//   4. Add all required imports (ChatProvider, VoiceProvider, etc.)
// See ALL_ISSUES.md #87.

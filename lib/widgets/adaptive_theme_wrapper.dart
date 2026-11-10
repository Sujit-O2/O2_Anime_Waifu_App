import 'package:flutter/material.dart';
import 'package:anime_waifu/services/ui/mood_theme_service.dart';

/// Rebuilds the subtree with an animated theme driven by [MoodThemeService].
///
/// Moved out of `lib/services/ui/mood_theme_service.dart` per completed issue #133
/// so the service stays pure logic. The service file re-exports this
/// widget for backward compatibility.
class AdaptiveThemeWrapper extends StatelessWidget {
  final Widget child;
  const AdaptiveThemeWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: MoodThemeService().primaryColor,
      builder: (_, primary, _) {
        return ValueListenableBuilder<Color>(
          valueListenable: MoodThemeService().backgroundColor,
          builder: (_, bg, _) {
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

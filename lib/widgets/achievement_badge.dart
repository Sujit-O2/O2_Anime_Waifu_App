import 'package:flutter/material.dart';
import 'package:anime_waifu/services/games_gamification/achievements_service.dart';

/// Widget to display achievement badges on the achievements page.
///
/// Moved out of `lib/services/games_gamification/achievements_service.dart`
/// per completed issue #133 so the service stays pure logic. The service file
/// re-exports this widget for backward compatibility.
class AchievementBadge extends StatelessWidget {
  final AchievementDef def;
  final bool unlocked;

  const AchievementBadge({
    super.key,
    required this.def,
    required this.unlocked,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Opacity(
      opacity: unlocked ? 1.0 : 0.35,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: unlocked
              ? LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.2),
                    Theme.of(
                      context,
                    ).colorScheme.tertiary.withValues(alpha: 0.15),
                  ],
                )
              : null,
          color: unlocked
              ? Colors.transparent
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: unlocked ? accent.withValues(alpha: 0.5) : Colors.white12,
            width: unlocked ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(def.emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 6),
            Text(
              def.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: unlocked ? Colors.white : Colors.white38,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              def.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: unlocked ? Colors.white54 : Colors.white24,
                fontSize: 9,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

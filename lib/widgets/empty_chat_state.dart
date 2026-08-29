import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

/// Empty Chat State Widget
/// Shows when there are no messages in chat
class EmptyChatState extends StatelessWidget {
  final VoidCallback? onStartChat;

  const EmptyChatState({super.key, this.onStartChat});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // BEAST Zero Two halo
            Semantics(
              label: 'Zero Two avatar',
              image: true,
              child: Container(
                width: 132,
                height: 132,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [accent, LauncherColors.accentSoft, LauncherColors.secondary]),
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 28, spreadRadius: -4)],
                ),
                child: Container(
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: LauncherColors.darkSurface),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset('assets/img/z2s.jpg', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.favorite_rounded, size: 56, color: Colors.pinkAccent)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ShaderMask(
              shaderCallback: (b) => LinearGradient(colors: [accent, LauncherColors.accentSoft]).createShader(b),
              child: Text(
                'Start a Conversation',
                style: (textTheme.headlineSmall ?? GoogleFonts.outfit()).copyWith(
                  fontSize: textTheme.headlineSmall?.fontSize ?? 22,
                  fontWeight: FontWeight.w800,
                  color: onSurface,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Zero Two is waiting to talk with you~ 💕',
              textAlign: TextAlign.center,
              style: (textTheme.bodyMedium ?? GoogleFonts.outfit()).copyWith(
                fontSize: textTheme.bodyMedium?.fontSize ?? 13.5,
                color: onSurface.withValues(alpha: 0.56),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            // BEAST starters — glass pills
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _suggestedChip(context, '👋 Say hello', accent),
                _suggestedChip(context, '💭 Tell me about your day', accent),
                _suggestedChip(context, '🎵 Play some music', accent),
                _suggestedChip(context, '❤️ I love you', accent),
              ],
            ),
            const SizedBox(height: 16),
            Text('Tap a starter or type below',
                style: (textTheme.labelSmall ?? GoogleFonts.outfit()).copyWith(
                  color: onSurface.withValues(alpha: 0.32),
                  fontSize: textTheme.labelSmall?.fontSize ?? 11,
                )),
          ],
        ),
      ),
    );
  }

  Widget _suggestedChip(BuildContext context, String text, Color accent) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: 'Suggested prompt: $text',
      button: true,
      child: GestureDetector(
        onTap: onStartChat,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [onSurface.withValues(alpha: 0.08), onSurface.withValues(alpha: 0.04)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.16), width: 0.9),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 10, spreadRadius: -6)],
          ),
          child: Text(text,
              style: (textTheme.labelLarge ?? GoogleFonts.outfit()).copyWith(
                color: onSurface.withValues(alpha: 0.88),
                fontSize: textTheme.labelLarge?.fontSize ?? 12.5,
                fontWeight: FontWeight.w600,
              )),
        ),
      ),
    );
  }
}

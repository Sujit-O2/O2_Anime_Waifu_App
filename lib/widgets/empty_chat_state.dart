import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';

/// Empty Chat State Widget
/// Shows when there are no messages in chat
class EmptyChatState extends StatelessWidget {
  final VoidCallback? onStartChat;

  const EmptyChatState({super.key, this.onStartChat});

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final accent = Theme.of(context).colorScheme.primary;
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final textTheme = Theme.of(context).textTheme;
    final waifu = WaifuProfiles.current;
    return Center(
      child: Transform.translate(
        offset: const Offset(0, -30),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // BEAST Zero Two halo
            Semantics(
              label: '${waifu.name} avatar',
              image: true,
              child: Container(
                width: 132,
                height: 132,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      accent,
                      LauncherColors.accentSoft,
                      LauncherColors.secondary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 28,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: LauncherColors.darkSurface,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    waifu.avatar,
                    fit: BoxFit.cover,
                    // AQ63: the avatar renders at 132pt; without a decode hint a
                    // multi-megabyte portrait is decoded at full resolution.
                    cacheWidth: ImageDecodeBudget.tile(
                      132,
                      MediaQuery.devicePixelRatioOf(context),
                    ),
                    cacheHeight: ImageDecodeBudget.tile(
                      132,
                      MediaQuery.devicePixelRatioOf(context),
                    ),
                    errorBuilder: (_, _, _) => Icon(
                      Icons.favorite_rounded,
                      size: 56,
                      color: tokens.glowColor,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ShaderMask(
              shaderCallback: (b) => LinearGradient(
                colors: [accent, LauncherColors.accentSoft],
              ).createShader(b),
              child: Text(
                'Start a Conversation',
                style: (textTheme.headlineSmall ?? GoogleFonts.outfit())
                    .copyWith(
                      fontSize: textTheme.headlineSmall?.fontSize ?? 22,
                      fontWeight: FontWeight.w800,
                      color: onSurface,
                      letterSpacing: 0.2,
                    ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              waifu.greetingLine,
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
            Text(
              'Tap a starter or type below',
              style: (textTheme.labelSmall ?? GoogleFonts.outfit()).copyWith(
                color: onSurface.withValues(alpha: 0.32),
                fontSize: textTheme.labelSmall?.fontSize ?? 11,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _suggestedChip(BuildContext context, String text, Color accent) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final textTheme = theme.textTheme;
    // #197: prefer the app's ChipTheme so starters match every other chip.
    final chipTheme = theme.chipTheme;
    final chipBase =
        chipTheme.backgroundColor ?? onSurface.withValues(alpha: 0.08);
    final chipShape = chipTheme.shape;
    final chipLabelStyle = chipTheme.labelStyle;
    return Semantics(
      label: 'Suggested prompt: $text',
      button: true,
      child: GestureDetector(
        onTap: onStartChat,
        child: Container(
          padding:
              chipTheme.padding ??
              const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              colors: [
                chipBase,
                chipBase.withValues(alpha: (chipBase.a * 0.5).clamp(0.0, 1.0)),
              ],
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 10,
                spreadRadius: -6,
              ),
            ],
            shape:
                chipShape ??
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: accent.withValues(alpha: 0.16),
                    width: 0.9,
                  ),
                ),
          ),
          child: Text(
            text,
            style:
                (chipLabelStyle ?? textTheme.labelLarge ?? GoogleFonts.outfit())
                    .copyWith(
                      color: onSurface.withValues(alpha: 0.88),
                      fontSize:
                          chipLabelStyle?.fontSize ??
                          textTheme.labelLarge?.fontSize ??
                          12.5,
                      fontWeight: FontWeight.w600,
                    ),
          ),
        ),
      ),
    );
  }
}

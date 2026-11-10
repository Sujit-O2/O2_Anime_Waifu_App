import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'launcher_widget_spacing.dart';

/// PremiumGlassCard — Shared reusable frosted glass card for all launcher widgets.
///
/// Real frosted glass: a live [BackdropFilter] blur of whatever sits behind
/// the card (aurora, other cards), a translucent accent-tinted fill, a crisp
/// hairline border, a soft top inner-highlight, and a layered drop shadow for
/// genuine depth. Pass [gradient] for vivid solid-colour cards (news, weather);
/// leave it null for the default glass look.
class PremiumGlassCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? accentColor;
  final double borderWidth;
  final double blurSigma;
  final EdgeInsets? padding;
  final double radius;

  const PremiumGlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.gradient,
    this.accentColor,
    this.borderWidth = 1.0,
    this.blurSigma = 14.0,
    this.padding = const EdgeInsets.symmetric(
      horizontal: LauncherWidgetSpacing.cardPaddingHorizontal,
      vertical: LauncherWidgetSpacing.cardPaddingVertical,
    ),
    this.radius = 14.0,
  });

  @override
  State<PremiumGlassCard> createState() => _PremiumGlassCardState();
}

class _PremiumGlassCardState extends State<PremiumGlassCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor ?? Colors.white;
    final br = BorderRadius.circular(widget.radius);

    // NOTE: intentionally NOT using a live BackdropFilter here. Rendering a
    // real blur per card costs a full-screen sample every frame, and with
    // 10+ cards on a scrolling launcher that tanks the frame rate. Instead we
    // fake frosted glass with a translucent tinted fill over the dark aurora —
    // visually close, but essentially free. (The dock/nav keep a real blur;
    // there are only one or two of those.)
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: br,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: _pressed ? 0.22 : 0.10),
              blurRadius: _pressed ? 24 : 18,
              spreadRadius: -10,
              offset: Offset(0, _pressed ? 6 : 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: _pressed ? 0.22 : 0.30),
              blurRadius: 18,
              spreadRadius: -10,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Material(
            color: Colors.transparent,
            borderRadius: br,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: _setPressed,
              splashColor: accent.withValues(alpha: 0.10),
              highlightColor: accent.withValues(alpha: 0.04),
              child: Ink(
                padding: widget.padding,
                decoration: BoxDecoration(
                  gradient:
                      widget.gradient ??
                      LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.10),
                          Colors.white.withValues(alpha: 0.035),
                        ],
                      ),
                  borderRadius: br,
                  border: Border.all(
                    color: accent.withValues(alpha: _pressed ? 0.38 : 0.22),
                    width: _pressed
                        ? widget.borderWidth + 0.2
                        : widget.borderWidth,
                  ),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// GlassCardHeader — Consistent section header for all widgets.
class GlassCardHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color? accentColor;

  const GlassCardHeader({
    super.key,
    required this.title,
    required this.icon,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? Colors.white;

    return Row(
      children: [
        Container(
          width: LauncherWidgetSpacing.iconContainerSmall,
          height: LauncherWidgetSpacing.iconContainerSmall,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(
              LauncherWidgetSpacing.radiusTiny,
            ),
            border: Border.all(color: color.withValues(alpha: 0.20)),
          ),
          child: Icon(
            icon,
            color: color.withValues(alpha: 0.7),
            size: LauncherWidgetSpacing.iconSmall,
          ),
        ),
        const SizedBox(width: LauncherWidgetSpacing.small),
        Text(
          title.toUpperCase(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.58),
            fontSize: LauncherWidgetSpacing.fontTiny,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Accent palettes for consistent theming across widgets.
class GlassAccents {
  static const Color cyan = LauncherColors.cyan;
  static const Color purple = LauncherColors.secondary;
  static const Color pink = LauncherColors.accent;
  static const Color amber = AppPalette.cFFFFC107;
  static const Color green = AppPalette.cFF10B981;
  static const Color gold = AppPalette.cFFFFD700;
}

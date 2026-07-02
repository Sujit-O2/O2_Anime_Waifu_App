import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// PremiumGlassCard — Shared reusable frosted glass card for all launcher widgets.
///
/// Real frosted glass: a live [BackdropFilter] blur of whatever sits behind
/// the card (aurora, other cards), a translucent accent-tinted fill, a crisp
/// hairline border, a soft top inner-highlight, and a layered drop shadow for
/// genuine depth. Pass [gradient] for vivid solid-colour cards (news, weather);
/// leave it null for the default glass look.
class PremiumGlassCard extends StatelessWidget {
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
    this.borderWidth = 0.8,
    this.blurSigma = 14.0,
    this.padding = const EdgeInsets.all(14),
    this.radius = 20.0,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? Colors.white;
    final br = BorderRadius.circular(radius);

    // NOTE: intentionally NOT using a live BackdropFilter here. Rendering a
    // real blur per card costs a full-screen sample every frame, and with
    // 10+ cards on a scrolling launcher that tanks the frame rate. Instead we
    // fake frosted glass with a translucent tinted fill over the dark aurora —
    // visually close, but essentially free. (The dock/nav keep a real blur;
    // there are only one or two of those.)
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: br,
        splashColor: accent.withValues(alpha: 0.10),
        highlightColor: accent.withValues(alpha: 0.04),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            gradient: gradient ??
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
              color: accent.withValues(alpha: 0.18),
              width: borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.12),
                blurRadius: 24,
                spreadRadius: -10,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.26),
                blurRadius: 16,
                spreadRadius: -6,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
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
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            color: color.withValues(alpha: 0.7),
            size: 13,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title.toUpperCase(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }
}

/// Accent palettes for consistent theming across widgets.
class GlassAccents {
  static const Color cyan = Color(0xFF06B6D4);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color pink = Color(0xFFFF2D6F);
  static const Color amber = Color(0xFFFFC107);
  static const Color green = Color(0xFF10B981);
  static const Color gold = Color(0xFFFFD700);
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// PremiumGlassCard — Shared reusable frosted glass card for all launcher widgets.
/// Consistent styling: blur, border, shadow, gradient support.
class PremiumGlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? accentColor;
  final double borderWidth;
  final double blurSigma;
  final EdgeInsets? padding;

  const PremiumGlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.gradient,
    this.accentColor,
    this.borderWidth = 0.8,
    this.blurSigma = 12.0,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            gradient: gradient ?? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [Color(0xFF1E293B), Color(0xFF0F172A)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: (accentColor ?? Colors.white).withValues(alpha: 0.2),
              width: borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: (accentColor ?? Colors.white).withValues(alpha: 0.15),
                blurRadius: 16,
                spreadRadius: -4,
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
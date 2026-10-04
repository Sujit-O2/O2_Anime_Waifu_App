import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class SectionHeader extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final double bottomSpacing;

  const SectionHeader({
    super.key,
    required this.label,
    this.trailing,
    this.bottomSpacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    final header = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Gradient accent bar — small branded flourish before every label.
        Container(
          width: 3,
          height: 13,
          margin: const EdgeInsets.only(right: 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [LauncherColors.accent, LauncherColors.secondary],
            ),
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              BoxShadow(
                color: LauncherColors.accent.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: -1,
              ),
            ],
          ),
        ),
        Text(
          label.toUpperCase(),
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2.5,
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: trailing != null
          ? Row(
              children: [
                header,
                const Spacer(),
                trailing!,
              ],
            )
          : header,
    );
  }
}

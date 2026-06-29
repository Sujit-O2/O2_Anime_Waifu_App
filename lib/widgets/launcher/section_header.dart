import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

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
    final header = Text(
      label.toUpperCase(),
      style: GoogleFonts.outfit(
        color: LauncherColors.textMuted(Colors.white),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.5,
      ),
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

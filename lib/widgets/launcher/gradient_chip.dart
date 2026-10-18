import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class GradientChip extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  const GradientChip({super.key, required this.label, this.onTap});

  @override
  State<GradientChip> createState() => GradientChipState();
}

class GradientChipState extends State<GradientChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        HapticGate.run(HapticFeedback.lightImpact);
        widget.onTap?.call();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, _) {
          final t = _pressController.value;
          final scale = 1.0 - t * 0.06;
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.06 + t * 0.04),
                    Colors.white.withValues(alpha: 0.03 + t * 0.02),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: LauncherColors.secondary.withValues(
                    alpha: 0.12 + t * 0.1,
                  ),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LauncherColors.secondary.withValues(
                      alpha: 0.05 + t * 0.05,
                    ),
                    blurRadius: 8 + t * 4,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Text(
                widget.label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.75 + t * 0.15),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

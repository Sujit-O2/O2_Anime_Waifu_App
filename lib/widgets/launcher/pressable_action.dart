import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class PressableAction extends StatefulWidget {
  final QuickAction action;
  const PressableAction({super.key, required this.action});

  @override
  State<PressableAction> createState() => PressableActionState();
}

class PressableActionState extends State<PressableAction>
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
    final a = widget.action;
    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) {
        _pressController.reverse();
        HapticGate.run(HapticFeedback.lightImpact);
        a.onTap();
      },
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (context, _) {
          final t = _pressController.value;
          final scale = 1.0 - t * 0.08;
          return Transform.scale(
            scale: scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        a.color.withValues(alpha: 0.15 + t * 0.1),
                        a.color.withValues(alpha: 0.05),
                      ],
                    ),
                    border: Border.all(
                      color: a.color.withValues(alpha: 0.2 + t * 0.15),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: a.color.withValues(alpha: 0.1 + t * 0.1),
                        blurRadius: 16 + t * 8,
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                  child: Icon(a.icon, color: a.color, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  a.label,
                  style: GoogleFonts.outfit(
                    color: a.color.withValues(alpha: 0.7 + t * 0.2),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

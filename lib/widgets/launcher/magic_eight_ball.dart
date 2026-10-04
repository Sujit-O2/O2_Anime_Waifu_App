import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// MagicEightBall — Interactive fortune/magic 8-ball with premium glass UI.
class MagicEightBall extends StatefulWidget {
  const MagicEightBall({super.key});

  @override
  State<MagicEightBall> createState() => _MagicEightBallState();
}

class _MagicEightBallState extends State<MagicEightBall>
    with SingleTickerProviderStateMixin {
  late AnimationController _shakeController;
  String _response = 'Tap to ask~';
  Color _responseColor = Colors.white54;
  final _random = math.Random();

  static List<(String, Color)> get _responses {
    final pcc =
        WaifuProfiles.currentPetName[0].toUpperCase() +
        WaifuProfiles.currentPetName.substring(1);
    return [
      ('It is certain~! ✨', LauncherColors.cyan),
      ('Without a doubt! 💕', LauncherColors.accent),
      ('Yes, $pcc! 💖', LauncherColors.secondary),
      ('Reply hazy, try again... 🌫️', Colors.white54),
      ('Ask me later~', LauncherColors.gold),
      ('Don\'t count on it 😤', LauncherColors.red),
      ('My sources say yes! 🌟', const Color(0xFF10B981)),
      ('Very doubtful... 😒', LauncherColors.chipGray),
      (
        '${WaifuProfiles.current.name} says GO FOR IT! 🔥',
        LauncherColors.accent,
      ),
      ('I think not, $pcc~ 💅', const Color(0xFFA855F7)),
      ('Signs point to yes! ✨', LauncherColors.cyan),
      ('Better not tell you now 🤫', LauncherColors.gold),
      ('My heart says yes! 💗', LauncherColors.accentSoft),
      ('The stars align~ 🌙', LauncherColors.secondary),
      ('Only if you believe! 💫', const Color(0xFF10B981)),
    ];
  }

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _shake() {
    HapticGate.run(HapticFeedback.heavyImpact);
    if (_shakeController.isAnimating) _shakeController.stop();
    _shakeController.reset();
    _shakeController.forward().then((_) {
      if (mounted) {
        setState(() {
          final pair = _responses[_random.nextInt(_responses.length)];
          _response = pair.$1;
          _responseColor = pair.$2;
        });
        _shakeController.reset();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _shake,
      child: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          final shake = math.sin(_shakeController.value * 6 * math.pi) * 4;
          return Transform.translate(offset: Offset(shake, 0), child: child);
        },
        child: PremiumGlassCard(
          accentColor: _responseColor,
          child: Column(
            children: [
              GlassCardHeader(
                title: 'MAGIC 8-BALL',
                icon: Icons.auto_awesome_rounded,
                accentColor: _responseColor,
              ),
              const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: GoogleFonts.outfit(
                  color: _responseColor,
                  fontSize: LauncherWidgetSpacing.fontSubtitle,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                child: Text(_response),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

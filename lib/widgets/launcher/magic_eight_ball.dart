import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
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
      ('My sources say yes! 🌟', AppPalette.cFF10B981),
      ('Very doubtful... 😒', LauncherColors.chipGray),
      (
        '${WaifuProfiles.current.name} says GO FOR IT! 🔥',
        LauncherColors.accent,
      ),
      ('I think not, $pcc~ 💅', AppPalette.cFFA855F7),
      ('Signs point to yes! ✨', LauncherColors.cyan),
      ('Better not tell you now 🤫', LauncherColors.gold),
      ('My heart says yes! 💗', LauncherColors.accentSoft),
      ('The stars align~ 🌙', LauncherColors.secondary),
      ('Only if you believe! 💫', AppPalette.cFF10B981),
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
              SizedBox(
                width: 154,
                height: 154,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.35, -0.45),
                      radius: 0.9,
                      colors: [
                        AppPalette.cFF4B5368,
                        AppPalette.cFF151722,
                        AppPalette.cFF05060A,
                      ],
                      stops: [0, 0.38, 1],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 18,
                        offset: const Offset(0, 9),
                      ),
                      BoxShadow(
                        color: _responseColor.withValues(alpha: 0.17),
                        blurRadius: 24,
                        spreadRadius: -5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: ClipPath(
                      clipper: const _EightBallWindowClipper(),
                      child: Container(
                        width: 94,
                        height: 82,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.fromLTRB(17, 21, 17, 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _responseColor.withValues(alpha: 0.92),
                              AppPalette.cFF17213D,
                            ],
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            _response,
                            key: ValueKey(_response),
                            maxLines: 3,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.fade,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 10,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.small),
              Text(
                'TAP THE BALL TO ASK',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.42),
                  fontSize: LauncherWidgetSpacing.fontTiny,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EightBallWindowClipper extends CustomClipper<Path> {
  const _EightBallWindowClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width / 2, 0)
    ..lineTo(size.width, size.height * 0.72)
    ..quadraticBezierTo(size.width, size.height, size.width * 0.76, size.height)
    ..lineTo(size.width * 0.24, size.height)
    ..quadraticBezierTo(0, size.height, 0, size.height * 0.72)
    ..close();

  @override
  bool shouldReclip(covariant _EightBallWindowClipper oldClipper) => false;
}

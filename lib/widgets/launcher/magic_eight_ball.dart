import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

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

  static const _responses = [
    ('It is certain~! ✨', Color(0xFF06B6D4)),
    ('Without a doubt! 💕', Color(0xFFFF2D6F)),
    ('Yes, darling! 💖', Color(0xFF8B5CF6)),
    ('Reply hazy, try again... 🌫️', Colors.white54),
    ('Ask me later~', Color(0xFFF59E0B)),
    ('Don\'t count on it 😤', Color(0xFFEF4444)),
    ('My sources say yes! 🌟', Color(0xFF10B981)),
    ('Very doubtful... 😒', Color(0xFF6B7280)),
    ('Zero Two says GO FOR IT! 🔥', Color(0xFFFF2D6F)),
    ('I think not, honey~ 💅', Color(0xFFA855F7)),
    ('Signs point to yes! ✨', Color(0xFF06B6D4)),
    ('Better not tell you now 🤫', Color(0xFFF59E0B)),
    ('My heart says yes! 💗', Color(0xFFFF6B9D)),
    ('The stars align~ 🌙', Color(0xFF8B5CF6)),
    ('Only if you believe! 💫', Color(0xFF10B981)),
  ];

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
    HapticFeedback.heavyImpact();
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
          return Transform.translate(
            offset: Offset(shake, 0),
            child: child,
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _responseColor.withValues(alpha: 0.04),
                Colors.white.withValues(alpha: 0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _responseColor.withValues(alpha: 0.1),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: _responseColor.withValues(alpha: 0.04),
                blurRadius: 12,
                spreadRadius: -4,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 10,
                spreadRadius: -4,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _responseColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '🎱',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'MAGIC 8-BALL',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 300),
                style: GoogleFonts.outfit(
                  color: _responseColor,
                  fontSize: 13,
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

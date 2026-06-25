import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AiOrb extends StatefulWidget {
  final bool isListening;
  final bool isSpeaking;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color accentColor;
  final double? amplitude;

  const AiOrb({
    super.key,
    this.isListening = false,
    this.isSpeaking = false,
    this.onTap,
    this.onLongPress,
    this.accentColor = const Color(0xFFFF0057),
    this.amplitude,
  });

  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late AnimationController _glowController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _updatePulse();
  }

  @override
  void didUpdateWidget(AiOrb old) {
    super.didUpdateWidget(old);
    if (widget.isListening != old.isListening ||
        widget.isSpeaking != old.isSpeaking) {
      _updatePulse();
    }
    if (widget.isListening && !old.isListening) {
      _waveController.repeat(reverse: true);
    } else if (!widget.isListening && old.isListening) {
      _waveController.stop();
      _waveController.reset();
    }
  }

  void _updatePulse() {
    if (widget.isListening || widget.isSpeaking) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _glowController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accentColor;
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onTap?.call();
      },
      onLongPress: () {
        HapticFeedback.heavyImpact();
        widget.onLongPress?.call();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _pulseController,
          _glowController,
          _rotateController,
          _waveController,
        ]),
        builder: (context, _) {
          final pulse = _pulseController.value;
          final glow = _glowController.value;
          final rotate = _rotateController.value;
          final wave = _waveController.value;
          final isActive = widget.isListening || widget.isSpeaking;
          final baseSize = isActive ? 115.0 : 100.0;
          final scale = 1.0 + (isActive ? 0.12 : 0.04) * pulse;
          final amp = widget.amplitude ?? 0.0;

          return SizedBox(
            width: baseSize * 2.4,
            height: baseSize * 2.4,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer glow rings
                for (int i = 3; i >= 0; i--)
                  Transform.scale(
                    scale: scale + i * 0.08,
                    child: Container(
                      width: baseSize,
                      height: baseSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(
                                alpha: (isActive ? 0.18 : 0.06) / (i + 1)),
                            accent.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Rotating ring
                Transform.rotate(
                  angle: rotate * 2 * math.pi,
                  child: Container(
                    width: baseSize + 24,
                    height: baseSize + 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.12 + 0.08 * glow),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),

                // Listening waveform ring
                if (widget.isListening)
                  Transform.scale(
                    scale: scale + 0.05 * wave,
                    child: Container(
                      width: baseSize + 8,
                      height: baseSize + 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.3 + 0.2 * amp),
                          width: 2 + amp * 2,
                        ),
                      ),
                    ),
                  ),

                // Main orb
                Transform.scale(
                  scale: scale,
                  child: Container(
                    width: baseSize,
                    height: baseSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        radius: 1.2,
                        colors: [
                          accent.withValues(alpha: 0.35 + 0.15 * pulse + 0.1 * amp),
                          accent.withValues(alpha: 0.12),
                          const Color(0xFF0A0015).withValues(alpha: 0.8),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(
                              alpha: 0.3 + 0.2 * glow + 0.15 * amp),
                          blurRadius: 30 + 15 * pulse + 10 * amp,
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: baseSize * (0.45 + 0.05 * amp),
                        height: baseSize * (0.45 + 0.05 * amp),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accent.withValues(alpha: 0.6 + 0.3 * pulse + 0.1 * amp),
                              accent.withValues(alpha: 0.15),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Inner waveform bars (when listening)
                if (widget.isListening)
                  ...List.generate(8, (i) {
                    final angle = (i / 8) * 2 * math.pi;
                    final barHeight = 8.0 + 12.0 * amp * math.sin(wave * math.pi * 2 + i * 0.8);
                    final distance = baseSize * 0.32;
                    return Transform(
                      transform: Matrix4.identity()
                        ..translate(
                          math.cos(angle) * distance,
                          math.sin(angle) * distance,
                        )
                        ..rotateZ(angle + math.pi / 2),
                      child: Container(
                        width: 3,
                        height: barHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1.5),
                          color: accent.withValues(alpha: 0.5 + 0.3 * amp),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

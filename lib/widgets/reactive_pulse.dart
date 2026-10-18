import 'package:flutter/material.dart';

class ReactivePulse extends StatefulWidget {
  final bool isSpeaking;
  final bool isListening;
  final Color baseColor;
  final Widget child;

  const ReactivePulse({
    super.key,
    required this.isSpeaking,
    required this.isListening,
    required this.baseColor,
    required this.child,
  });

  @override
  State<ReactivePulse> createState() => _ReactivePulseState();
}

class _ReactivePulseState extends State<ReactivePulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _updateAnimation();
  }

  @override
  void didUpdateWidget(ReactivePulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpeaking != oldWidget.isSpeaking ||
        widget.isListening != oldWidget.isListening) {
      _updateAnimation();
    }
  }

  void _updateAnimation() {
    if (widget.isSpeaking || widget.isListening) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale =
            1.0 +
            (widget.isSpeaking ? 0.2 : (widget.isListening ? 0.1 : 0.05)) *
                _pulseController.value;
        final opacity =
            (widget.isSpeaking ? 0.6 : (widget.isListening ? 0.4 : 0.25)) *
            (1.0 - _pulseController.value);

        return Stack(
          alignment: Alignment.center,
          children: [
            for (int i = 0; i < 3; i++)
              Transform.scale(
                scale: scale + (i * 0.15),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        widget.baseColor.withValues(alpha: opacity / (i + 1)),
                        widget.baseColor.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            widget.child,
          ],
        );
      },
    );
  }
}

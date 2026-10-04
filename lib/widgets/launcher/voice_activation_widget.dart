import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'dart:ui';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// VoiceActivationWidget — Voice command trigger with animated sound visualization.
///
/// Premium floating widget with gradient orb and animated wave bars.
/// Tap to start voice conversation with the AI assistant.
class VoiceActivationWidget extends StatefulWidget {
  final bool isListening;
  final VoidCallback? onToggleListening;
  final VoidCallback? onLongPress;

  const VoiceActivationWidget({
    super.key,
    this.isListening = false,
    this.onToggleListening,
    this.onLongPress,
  });

  @override
  State<VoiceActivationWidget> createState() => _VoiceActivationWidgetState();
}

class _VoiceActivationWidgetState extends State<VoiceActivationWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      onLongPress: _handleLongPress,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _pulseController,
          _waveController,
          _rotateController,
        ]),
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Outer rotating ring
              if (widget.isListening)
                Transform.rotate(
                  angle: _rotateController.value * 2 * 3.14159,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: LauncherColors.accent.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              // Main orb
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: widget.isListening
                        ? [
                            LauncherColors.accent.withValues(alpha: 0.9),
                            const Color(0xFF9333EA).withValues(alpha: 0.6),
                            const Color(0xFF1E1B4B).withValues(alpha: 0.4),
                          ]
                        : [
                            LauncherColors.secondary.withValues(alpha: 0.8),
                            const Color(0xFF6B46C1).withValues(alpha: 0.5),
                          ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: LauncherColors.accent
                          .withValues(alpha: 0.4 + _pulseController.value * 0.2),
                      blurRadius: 20 + _pulseController.value * 10,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Icon(
                  widget.isListening
                      ? Icons.mic_rounded
                      : Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              // Wave visualization when listening
              if (widget.isListening) ...[
                ...List.generate(5, (i) {
                  final waveHeight = 4.0 + (_waveController.value * 8);
                  final waveWidth = 2.0 + (_waveController.value * 2);
                  return Positioned(
                    left: 16 + i * 12.0,
                    child: Container(
                      width: waveWidth,
                      height: waveHeight,
                      decoration: BoxDecoration(
                        color: LauncherColors.accent.withValues(
                          alpha: 0.6 + _waveController.value * 0.4,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }

  void _handleTap() {
    HapticGate.run(HapticFeedback.lightImpact);
    widget.onToggleListening?.call();
  }

  void _handleLongPress() {
    HapticGate.run(HapticFeedback.heavyImpact);
    widget.onLongPress?.call();
  }
}

/// VoiceCommandPrompt — Slide-up panel with voice visualization and suggestions.
class VoiceCommandPrompt extends StatefulWidget {
  final bool isVisible;
  final bool isListening;
  final VoidCallback? onClose;
  final VoidCallback? onToggleListening;
  final ValueChanged<String>? onCommand;

  const VoiceCommandPrompt({
    super.key,
    this.isVisible = false,
    this.isListening = false,
    this.onClose,
    this.onToggleListening,
    this.onCommand,
  });

  @override
  State<VoiceCommandPrompt> createState() => _VoiceCommandPromptState();
}

class _VoiceCommandPromptState extends State<VoiceCommandPrompt>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant VoiceCommandPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      if (widget.isVisible) {
        _slideController.forward();
      } else {
        _slideController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, child) {
        final t = _slideController.value;
        return Transform.translate(
          offset: Offset(0, MediaQuery.of(context).size.height * (1 - t)),
          child: Opacity(
            opacity: t,
            child: child,
          ),
        );
      },
      child: _buildPanel(),
    );
  }

  Widget _buildPanel() {
    return GestureDetector(
      onTap: widget.onClose,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.black.withValues(alpha: 0.4),
          child: Center(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    LauncherColors.surface,
                    Color(0xFF0A0012),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: LauncherColors.accent.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VoiceActivationWidget(isListening: true),
                  const SizedBox(height: 20),
                  Text(
                    widget.isListening
                        ? 'Listening...'
                        : 'Tap to speak',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildQuickCommands(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCommands() {
    final commands = [
      'What\'s the weather?',
      'Open WhatsApp',
      'Play music',
      'Set alarm',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: commands.map((cmd) {
        return GestureDetector(
          onTap: () => widget.onCommand?.call(cmd),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: LauncherColors.secondary.withValues(alpha: 0.2),
                width: 0.5,
              ),
            ),
            child: Text(
              cmd,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

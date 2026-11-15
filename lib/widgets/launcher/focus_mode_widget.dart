import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class FocusModeWidget extends StatefulWidget {
  const FocusModeWidget({super.key});

  @override
  State<FocusModeWidget> createState() => _FocusModeWidgetState();
}

class _FocusModeWidgetState extends State<FocusModeWidget>
    with TickerProviderStateMixin {
  bool _isActive = false;
  int _minutes = 25;
  int _remainingSeconds = 0;
  Timer? _timer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleFocus(bool active) {
    HapticGate.run(HapticFeedback.mediumImpact);
    if (active) {
      _remainingSeconds = _minutes * 60;
      _startTimer();
    } else {
      _timer?.cancel();
      _remainingSeconds = 0;
    }
    setState(() => _isActive = active);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        _timer?.cancel();
        HapticGate.run(HapticFeedback.heavyImpact);
        setState(() => _isActive = false);
      }
    });
  }

  String get _timeDisplay {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [LauncherColors.secondary, AppPalette.cFF7C3AED],
      ),
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────────
          Row(
            children: [
              const GlassCardHeader(
                title: 'FOCUS MODE',
                icon: Icons.timer_outlined,
                accentColor: GlassAccents.purple,
              ),
              const Spacer(),
              Switch(
                value: _isActive,
                onChanged: _toggleFocus,
                activeColor: GlassAccents.purple,
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.medium),

          // ── Active / Idle state ────────────────────────────────────────
          if (_isActive) ...[
            Text(
              _timeDisplay,
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: LauncherWidgetSpacing.fontLarge * 1.75,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.tiny),
            Text(
              '$_minutes min session',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.50),
                fontSize: LauncherWidgetSpacing.fontMedium,
              ),
            ),
          ] else ...[
            Text(
              '$_minutes min',
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: LauncherWidgetSpacing.fontLarge,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: LauncherWidgetSpacing.small),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildControlButton(
                  Icons.remove,
                  () => setState(() => _minutes = (_minutes - 5).clamp(5, 120)),
                ),
                const SizedBox(width: LauncherWidgetSpacing.xlarge),
                _buildControlButton(
                  Icons.add,
                  () => setState(() => _minutes = (_minutes + 5).clamp(5, 120)),
                ),
              ],
            ),
            const SizedBox(height: LauncherWidgetSpacing.tiny),
            Text(
              'Tap switch to start',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.50),
                fontSize: LauncherWidgetSpacing.fontMedium,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(
            LauncherWidgetSpacing.radiusSmall,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: LauncherWidgetSpacing.iconLarge,
        ),
      ),
    );
  }
}

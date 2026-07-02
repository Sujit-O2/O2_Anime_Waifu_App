import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';

class FocusModeWidget extends StatefulWidget {
  const FocusModeWidget({super.key});

  @override
  State<FocusModeWidget> createState() => _FocusModeWidgetState();
}

class _FocusModeWidgetState extends State<FocusModeWidget> with TickerProviderStateMixin {
  bool _isActive = false;
  int _minutes = 25;
  int _remainingSeconds = 0;
  Timer? _timer;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleFocus(bool active) {
    HapticFeedback.mediumImpact();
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
        HapticFeedback.heavyImpact();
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
        colors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
      ),
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                child: Icon(Icons.timer_outlined, color: Colors.white.withValues(alpha: 0.9), size: 13),
              ),
              const SizedBox(width: 8),
              Text('FOCUS MODE', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2)),
              const Spacer(),
              Switch(value: _isActive, onChanged: _toggleFocus, activeColor: GlassAccents.purple),
            ],
          ),
          const SizedBox(height: 12),
          if (_isActive) ...[
            Text(_timeDisplay, style: GoogleFonts.orbitron(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('$_minutes min session', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
          ] else ...[
            Text('$_minutes min', style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildControlButton(Icons.remove, () => setState(() => _minutes = (_minutes - 5).clamp(5, 120))),
                const SizedBox(width: 20),
                _buildControlButton(Icons.add, () => setState(() => _minutes = (_minutes + 5).clamp(5, 120))),
              ],
            ),
            const SizedBox(height: 4),
            Text('Tap switch to start', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
          ],
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class PomodoroTimer extends StatefulWidget {
  const PomodoroTimer({super.key});

  @override
  State<PomodoroTimer> createState() => _PomodoroTimerState();
}

class _PomodoroTimerState extends State<PomodoroTimer> {
  static const _workMinutes = 25;
  static const _breakMinutes = 5;
  static const _longBreakMinutes = 15;

  int _totalSeconds = _workMinutes * 60;
  int _currentSeconds = _workMinutes * 60;
  bool _isRunning = false;
  bool _isBreak = false;
  int _sessionsCompleted = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (_isRunning) return;
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_currentSeconds > 0) {
        setState(() => _currentSeconds--);
      } else {
        _onSessionComplete();
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _currentSeconds = _workMinutes * 60;
      _totalSeconds = _workMinutes * 60;
    });
  }

  void _onSessionComplete() {
    _timer?.cancel();
    HapticFeedback.heavyImpact();

    if (!_isBreak) {
      _sessionsCompleted++;
      final isLongBreak = _sessionsCompleted % 4 == 0;
      final breakMin = isLongBreak ? _longBreakMinutes : _breakMinutes;
      setState(() {
        _isBreak = true;
        _currentSeconds = breakMin * 60;
        _totalSeconds = breakMin * 60;
        _isRunning = false;
      });
    } else {
      setState(() {
        _isBreak = false;
        _currentSeconds = _workMinutes * 60;
        _totalSeconds = _workMinutes * 60;
        _isRunning = false;
      });
    }
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress => 1 - (_currentSeconds / _totalSeconds);

  @override
  Widget build(BuildContext context) {
    final accent = _isBreak ? const Color(0xFF4CAF50) : const Color(0xFFFF0057);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: accent.withValues(alpha: 0.06),
          border: Border.all(color: accent.withValues(alpha: 0.15)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.timer_rounded,
                  color: accent.withValues(alpha: 0.6),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  _isBreak ? 'BREAK TIME' : 'POMODORO',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent.withValues(alpha: 0.7),
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                Text(
                  '$_sessionsCompleted/4',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: accent.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 140,
              height: 140,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: CircularProgressIndicator(
                      value: _progress,
                      strokeWidth: 6,
                      backgroundColor: accent.withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation(accent),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTime(_currentSeconds),
                        style: GoogleFonts.orbitron(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _isBreak ? 'Relax' : 'Focus',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: accent.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _PomButton(
                  icon: Icons.replay_rounded,
                  color: accent,
                  onTap: _reset,
                ),
                const SizedBox(width: 16),
                _PomButton(
                  icon: _isRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: accent,
                  onTap: _isRunning ? _pause : _start,
                  isLarge: true,
                ),
                const SizedBox(width: 16),
                _PomButton(
                  icon: Icons.skip_next_rounded,
                  color: accent,
                  onTap: _onSessionComplete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PomButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isLarge;

  const _PomButton({
    required this.icon,
    required this.color,
    required this.onTap,
    this.isLarge = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = isLarge ? 52.0 : 40.0;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: isLarge ? 0.2 : 0.1),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Icon(
          icon,
          color: color,
          size: isLarge ? 28 : 20,
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// PomodoroTimerWidget — Premium compact pomodoro timer with gradient ring.
class PomodoroTimerWidget extends StatefulWidget {
  const PomodoroTimerWidget({super.key});

  @override
  State<PomodoroTimerWidget> createState() => _PomodoroTimerWidgetState();
}

class _PomodoroTimerWidgetState extends State<PomodoroTimerWidget>
    with SingleTickerProviderStateMixin {
  static const int _workMinutes = 25;
  static const int _breakMinutes = 5;
  static const String _sessionsKey = 'pomodoro_sessions';

  late AnimationController _progressController;
  Timer? _timer;
  bool _isRunning = false;
  bool _isBreak = false;
  int _remainingSeconds = _workMinutes * 60;
  int _totalSeconds = _workMinutes * 60;
  int _sessionsCompleted = 0;

  @override
  void initState() {
    super.initState();
    _sessionsCompleted = _loadSessionCount();
    _progressController = AnimationController(
      duration: Duration(seconds: _totalSeconds),
      vsync: this,
      value: 1.0,
    );
  }

  int _loadSessionCount() {
    try {
      return PrefsCache.instance.getInt(_sessionsKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _saveSessions() async {
    await PrefsCache.instance.setInt(_sessionsKey, _sessionsCompleted);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progressController.dispose();
    super.dispose();
  }

  void _startTimer() {
    if (_isRunning) return;
    setState(() => _isRunning = true);
    _progressController.duration = Duration(seconds: _remainingSeconds);
    _progressController.reverse(from: 1.0);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_remainingSeconds <= 0) {
        _onTimerComplete();
        return;
      }
      setState(() => _remainingSeconds--);
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    _progressController.stop();
    if (mounted) setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    _progressController.stop();
    _progressController.value = 1.0;
    if (mounted) {
      setState(() {
        _isRunning = false;
        _isBreak = false;
        _remainingSeconds = _workMinutes * 60;
        _totalSeconds = _workMinutes * 60;
      });
    }
  }

  void _onTimerComplete() {
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    if (!mounted) return;
    if (!_isBreak) {
      _sessionsCompleted++;
      _saveSessions();
      setState(() {
        _isBreak = true;
        _remainingSeconds = _breakMinutes * 60;
        _totalSeconds = _breakMinutes * 60;
        _isRunning = false;
      });
      _progressController.duration = const Duration(seconds: _breakMinutes * 60);
      _progressController.value = 1.0;
      _progressController.reverse(from: 1.0);
    } else {
      setState(() {
        _isBreak = false;
        _remainingSeconds = _workMinutes * 60;
        _totalSeconds = _workMinutes * 60;
        _isRunning = false;
      });
      _progressController.duration = const Duration(seconds: _workMinutes * 60);
      _progressController.value = 1.0;
    }
  }

  String get _timeDisplay {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _accent => _isBreak
      ? const Color(0xFF06B6D4)
      : const Color(0xFFFF2D6F);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _accent.withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: 0.05),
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
          // Header
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  _isBreak ? Icons.coffee_rounded : Icons.timer_rounded,
                  color: _accent.withValues(alpha: 0.9),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _isBreak ? 'BREAK' : 'FOCUS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Text(
                '$_sessionsCompleted',
                style: GoogleFonts.orbitron(
                  color: _accent.withValues(alpha: 0.6),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Timer Ring
          SizedBox(
            width: 100,
            height: 100,
            child: AnimatedBuilder(
              animation: _progressController,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Glow behind ring
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _accent.withValues(
                                alpha: 0.1 + _progressController.value * 0.1),
                            blurRadius: 20,
                            spreadRadius: -5,
                          ),
                        ],
                      ),
                    ),
                    // Background ring
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 4,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                    // Progress ring
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: _progressController.value,
                        strokeWidth: 4,
                        color: _accent,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    // Time text
                    Text(
                      _timeDisplay,
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _controlButton(
                icon: Icons.replay_rounded,
                onTap: _resetTimer,
                size: 30,
              ),
              const SizedBox(width: 16),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _isRunning ? _pauseTimer() : _startTimer();
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isBreak
                          ? [const Color(0xFF06B6D4), const Color(0xFF0891B2)]
                          : [const Color(0xFFFF2D6F), const Color(0xFFE11D48)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              _controlButton(
                icon: Icons.skip_next_rounded,
                onTap: _onTimerComplete,
                size: 30,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _controlButton({
    required IconData icon,
    required VoidCallback onTap,
    required double size,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.5,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white.withValues(alpha: 0.5),
          size: 15,
        ),
      ),
    );
  }
}

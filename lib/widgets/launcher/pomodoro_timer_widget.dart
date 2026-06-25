import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// PomodoroTimerWidget — Compact pomodoro timer for the launcher home.
///
/// Shows a circular progress ring with countdown, start/pause/reset controls.
class PomodoroTimerWidget extends StatefulWidget {
  const PomodoroTimerWidget({super.key});

  @override
  State<PomodoroTimerWidget> createState() => _PomodoroTimerWidgetState();
}

class _PomodoroTimerWidgetState extends State<PomodoroTimerWidget>
    with SingleTickerProviderStateMixin {
  static const int _workMinutes = 25;
  static const int _breakMinutes = 5;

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
    _progressController = AnimationController(
      duration: Duration(seconds: _totalSeconds),
      vsync: this,
      value: 1.0,
    );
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
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    _progressController.stop();
    _progressController.value = 1.0;
    setState(() {
      _isRunning = false;
      _isBreak = false;
      _remainingSeconds = _workMinutes * 60;
      _totalSeconds = _workMinutes * 60;
    });
  }

  void _onTimerComplete() {
    _timer?.cancel();
    HapticFeedback.heavyImpact();

    if (!_isBreak) {
      _sessionsCompleted++;
      setState(() {
        _isBreak = true;
        _remainingSeconds = _breakMinutes * 60;
        _totalSeconds = _breakMinutes * 60;
        _isRunning = false;
      });
      _progressController.duration = Duration(seconds: _breakMinutes * 60);
      _progressController.value = 1.0;
    } else {
      setState(() {
        _isBreak = false;
        _remainingSeconds = _workMinutes * 60;
        _totalSeconds = _workMinutes * 60;
        _isRunning = false;
      });
      _progressController.duration = Duration(seconds: _workMinutes * 60);
      _progressController.value = 1.0;
    }
  }

  String get _timeDisplay {
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.timer_rounded,
                color: _isBreak
                    ? const Color(0xFF06B6D4)
                    : const Color(0xFFFF2D6F),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                _isBreak ? 'BREAK' : 'FOCUS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              Text(
                '$_sessionsCompleted completed',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.3),
                  fontSize: 10,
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
                    // Background ring
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 4,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    // Progress ring
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: _progressController.value,
                        strokeWidth: 4,
                        color: _isBreak
                            ? const Color(0xFF06B6D4)
                            : const Color(0xFFFF2D6F),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    // Time text
                    Text(
                      _timeDisplay,
                      style: GoogleFonts.orbitron(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Reset
              GestureDetector(
                onTap: _resetTimer,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.replay_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Play/Pause
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_isRunning) {
                    _pauseTimer();
                  } else {
                    _startTimer();
                  }
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isBreak
                          ? [const Color(0xFF06B6D4), const Color(0xFF0891B2)]
                          : [const Color(0xFFFF2D6F), const Color(0xFFE11D48)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Skip
              GestureDetector(
                onTap: _onTimerComplete,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.skip_next_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

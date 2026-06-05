import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class WorkoutTimerPage extends StatefulWidget {
  const WorkoutTimerPage({super.key});
  @override
  State<WorkoutTimerPage> createState() => _WorkoutTimerPageState();
}

class _WorkoutTimerPageState extends State<WorkoutTimerPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  Timer? _timer;
  int _workSeconds = 30;
  int _restSeconds = 10;
  int _currentSeconds = 30;
  int _rounds = 0;
  int _totalRounds = 8;
  bool _isWork = true;
  bool _running = false;
  bool _paused = false;

  static const _workouts = [
    {'name': 'Jumping Jacks', 'icon': '⭐', 'duration': 30},
    {'name': 'Push-ups', 'icon': '💪', 'duration': 20},
    {'name': 'Squats', 'icon': '🦵', 'duration': 25},
    {'name': 'Plank', 'icon': '🧘', 'duration': 30},
    {'name': 'Burpees', 'icon': '🔥', 'duration': 20},
    {'name': 'Mountain Climbers', 'icon': '⛰️', 'duration': 25},
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _startWorkout() {
    setState(() {
      _running = true;
      _paused = false;
      _rounds = 0;
      _isWork = true;
      _currentSeconds = _workSeconds;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_currentSeconds > 0) {
        setState(() => _currentSeconds--);
      } else {
        HapticFeedback.heavyImpact();
        if (_isWork) {
          _rounds++;
          if (_rounds >= _totalRounds) {
            _stopWorkout();
            return;
          }
          setState(() {
            _isWork = false;
            _currentSeconds = _restSeconds;
          });
        } else {
          setState(() {
            _isWork = true;
            _currentSeconds = _workSeconds;
          });
        }
      }
    });
  }

  void _stopWorkout() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
    });
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _timer?.cancel();
    } else {
      _startTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(tokens, theme),
              if (_running) ...[
                _buildTimerDisplay(tokens, theme),
                _buildProgressDots(tokens, theme),
                _buildControls(tokens, theme),
              ] else ...[
                _buildWorkoutConfig(tokens, theme),
                Expanded(child: _buildWorkoutList(tokens)),
                _buildStartButton(tokens, theme),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_new, color: tokens.onSurface, size: 20),
          ),
          const SizedBox(width: 8),
          Icon(Icons.timer, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text('Workout Timer', style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay(AppDesignTokens tokens, ThemeData theme) {
    final mins = _currentSeconds ~/ 60;
    final secs = _currentSeconds % 60;
    final isWork = _isWork;

    return Expanded(
      flex: 3,
      child: Center(
        child: AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isWork ? theme.colorScheme.primary : const Color(0xFF4CAF50)).withValues(alpha: 0.1 + _pulseCtrl.value * 0.1),
              border: Border.all(
                color: (isWork ? theme.colorScheme.primary : const Color(0xFF4CAF50)).withValues(alpha: 0.5 + _pulseCtrl.value * 0.3),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isWork ? theme.colorScheme.primary : const Color(0xFF4CAF50)).withValues(alpha: 0.2 * _pulseCtrl.value),
                  blurRadius: 40,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isWork ? 'WORK' : 'REST',
                  style: GoogleFonts.outfit(
                    color: isWork ? theme.colorScheme.primary : const Color(0xFF4CAF50),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
                  style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 48, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Round ${_rounds + 1}/$_totalRounds',
                  style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressDots(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_totalRounds, (i) {
          final completed = i < _rounds;
          final current = i == _rounds;
          return Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: completed
                  ? const Color(0xFF4CAF50)
                  : current
                      ? theme.colorScheme.primary
                      : tokens.panelElevated,
              border: Border.all(
                color: completed ? const Color(0xFF4CAF50) : tokens.outline,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildControls(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _controlButton(Icons.stop, 'Stop', const Color(0xFFFF0057), _stopWorkout),
          _controlButton(
            _paused ? Icons.play_arrow : Icons.pause,
            _paused ? 'Resume' : 'Pause',
            theme.colorScheme.primary,
            _togglePause,
          ),
        ],
      ),
    );
  }

  Widget _controlButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 6),
          Text(label, style: GoogleFonts.outfit(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildWorkoutConfig(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          _configRow('Work Duration', '$_workSeconds s', tokens, (v) => setState(() { _workSeconds = v; _currentSeconds = v; })),
          const Divider(color: Colors.white12),
          _configRow('Rest Duration', '$_restSeconds s', tokens, null),
          const Divider(color: Colors.white12),
          _configRow('Total Rounds', '$_totalRounds', tokens, null),
        ],
      ),
    );
  }

  Widget _configRow(String label, String value, AppDesignTokens tokens, Function(int)? onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 14)),
          Row(
            children: [
              if (onChanged != null)
                IconButton(
                  onPressed: () => onChanged((_workSeconds - 5).clamp(10, 120)),
                  icon: Icon(Icons.remove_circle_outline, color: tokens.textMuted, size: 20),
                ),
              Text(value, style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w700, fontSize: 16)),
              if (onChanged != null)
                IconButton(
                  onPressed: () => onChanged((_workSeconds + 5).clamp(10, 120)),
                  icon: Icon(Icons.add_circle_outline, color: tokens.textMuted, size: 20),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkoutList(AppDesignTokens tokens) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _workouts.length,
      itemBuilder: (_, i) {
        final w = _workouts[i];
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Text(w['icon'] as String, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(w['name'] as String, style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Text('${w['duration']}s', style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStartButton(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: PremiumButton(
        text: 'Start HIIT Workout',
        icon: Icons.play_arrow,
        onPressed: _startWorkout,
        width: double.infinity,
      ),
    );
  }
}

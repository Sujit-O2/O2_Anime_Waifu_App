import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/utils/persistent_timer_state.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class FocusTimerPage extends StatefulWidget {
  const FocusTimerPage({super.key});
  @override
  State<FocusTimerPage> createState() => _FocusTimerPageState();
}

class _FocusTimerPageState extends State<FocusTimerPage>
    with SingleTickerProviderStateMixin {
  int _focusMinutes = 25;
  int _breakMinutes = 5;
  int _currentSeconds = 0;
  bool _isFocus = true;
  bool _running = false;
  bool _paused = false;
  int _sessions = 0;
  Timer? _timer;
  late AnimationController _pulseCtrl;
  late AnimationController _ringCtrl;

  /// Keeps the running session alive across backgrounding / process death.
  final _stateStore = PersistentTimerState('focus_timer');

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _currentSeconds = _focusMinutes * 60;
    _restoreState();
  }

  /// Restore a previously running session, fast-forwarded by the time the app
  /// spent in the background.
  void _restoreState() {
    final snap = _stateStore.restore();
    if (snap == null || !snap.running) return;

    setState(() {
      _focusMinutes =
          (snap.extra['focusMinutes'] as num?)?.toInt() ?? _focusMinutes;
      _breakMinutes =
          (snap.extra['breakMinutes'] as num?)?.toInt() ?? _breakMinutes;
      _sessions = (snap.extra['sessions'] as num?)?.toInt() ?? 0;
      _isFocus = snap.extra['isFocus'] as bool? ?? true;
      _running = true;
      _paused = snap.paused;
      _currentSeconds = snap.remainingSeconds;
    });
    _ringCtrl.forward(from: 0);
    _tick();
  }

  /// Snapshot the current state so it can be resumed later.
  void _persistState() {
    unawaited(
      _stateStore.save(
        remainingSeconds: _currentSeconds,
        running: _running,
        paused: _paused,
        extra: {
          'isFocus': _isFocus,
          'sessions': _sessions,
          'focusMinutes': _focusMinutes,
          'breakMinutes': _breakMinutes,
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _paused = false;
    });
    _ringCtrl.forward(from: 0);
    _persistState();
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_currentSeconds > 0 && !_paused) {
        setState(() => _currentSeconds--);
        _persistState();
      } else if (_currentSeconds <= 0) {
        HapticGate.run(HapticFeedback.heavyImpact);
        if (_isFocus) {
          setState(() {
            _sessions++;
            _isFocus = false;
            _currentSeconds = _breakMinutes * 60;
          });
          _showPhaseSnack(
            '🎉 Focus session complete! Take a break.',
            const Color(0xFF4CAF50),
          );
        } else {
          setState(() {
            _isFocus = true;
            _currentSeconds = _focusMinutes * 60;
          });
          _showPhaseSnack(
            '⏰ Break over! Ready to focus?',
            const Color(0xFF2196F3),
          );
        }
        _persistState();
      }
    });
  }

  /// Phase-change notification. Guards `mounted` because the timer callback can
  /// outlive the widget by one tick.
  void _showPhaseSnack(String message, Color background) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.outfit()),
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _pause() {
    setState(() => _paused = !_paused);
    _persistState();
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _paused = false;
      _isFocus = true;
      _currentSeconds = _focusMinutes * 60;
    });
    unawaited(_stateStore.clear());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final mins = _currentSeconds ~/ 60;
    final secs = _currentSeconds % 60;
    final total = _isFocus ? _focusMinutes * 60 : _breakMinutes * 60;
    final progress = total > 0 ? 1 - (_currentSeconds / total) : 0.0;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor,
              tokens.panel,
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              const Spacer(),
              if (_running) ...[
                _buildTimerDisplay(tokens, theme, mins, secs, progress),
                const SizedBox(height: 20),
                _buildSessionDots(tokens, theme),
                const SizedBox(height: 20),
                _buildControls(tokens, theme),
              ] else ...[
                _buildConfig(tokens, theme),
                const SizedBox(height: 20),
                _buildStartButton(tokens, theme),
              ],
              const Spacer(),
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
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.timer, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Focus Timer',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            '$_sessions sessions',
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay(
    AppDesignTokens tokens,
    ThemeData theme,
    int mins,
    int secs,
    double progress,
  ) {
    final color = _isFocus
        ? theme.colorScheme.primary
        : const Color(0xFF4CAF50);

    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (_, _) => Column(
        children: [
          Text(
            _isFocus ? '🎯 FOCUS TIME' : '☕ BREAK TIME',
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(
                          alpha: 0.08 + _pulseCtrl.value * 0.06,
                        ),
                        blurRadius: 50,
                        spreadRadius: 15,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 220,
                  height: 220,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 8,
                    backgroundColor: tokens.panelElevated,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(
                      alpha: 0.05 + _pulseCtrl.value * 0.05,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.1 * _pulseCtrl.value),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
                        style: GoogleFonts.outfit(
                          color: tokens.onSurface,
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _paused ? 'PAUSED' : 'ACTIVE',
                        style: GoogleFonts.outfit(
                          color: _paused ? const Color(0xFFFFEB3B) : color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionDots(AppDesignTokens tokens, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(max(_sessions, 1), (i) {
        final completed = i < _sessions;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: completed ? 12 : 10,
          height: completed ? 12 : 10,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: completed ? const Color(0xFF4CAF50) : tokens.panelElevated,
            boxShadow: completed
                ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildControls(AppDesignTokens tokens, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ctrlButton(
          Icons.stop,
          'Stop',
          Theme.of(context).colorScheme.error,
          _stop,
        ),
        const SizedBox(width: 32),
        _ctrlButton(
          _paused ? Icons.play_arrow : Icons.pause,
          _paused ? 'Resume' : 'Pause',
          theme.colorScheme.primary,
          _pause,
        ),
      ],
    );
  }

  Widget _ctrlButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
              border: Border.all(color: color, width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.2),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfig(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _configRow(
            'Focus Duration',
            '${_focusMinutes}min',
            tokens,
            () => setState(() {
              _focusMinutes = (_focusMinutes + 5).clamp(5, 60);
              _currentSeconds = _focusMinutes * 60;
            }),
            () => setState(() {
              _focusMinutes = (_focusMinutes - 5).clamp(5, 60);
              _currentSeconds = _focusMinutes * 60;
            }),
          ),
          const Divider(color: Colors.white12),
          _configRow(
            'Break Duration',
            '${_breakMinutes}min',
            tokens,
            () => setState(
              () => _breakMinutes = (_breakMinutes + 1).clamp(1, 15),
            ),
            () => setState(
              () => _breakMinutes = (_breakMinutes - 1).clamp(1, 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _configRow(
    String label,
    String value,
    AppDesignTokens tokens,
    VoidCallback onInc,
    VoidCallback onDec,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 14),
          ),
          Row(
            children: [
              IconButton(
                onPressed: onDec,
                icon: Icon(
                  Icons.remove_circle_outline,
                  color: tokens.textMuted,
                  size: 20,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: tokens.onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              IconButton(
                onPressed: onInc,
                icon: Icon(
                  Icons.add_circle_outline,
                  color: tokens.textMuted,
                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: PremiumButton(
        text: 'Start Focus Session',
        icon: Icons.play_arrow,
        onPressed: _start,
        width: double.infinity,
      ),
    );
  }
}

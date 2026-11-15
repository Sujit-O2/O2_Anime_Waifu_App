import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/utils/persistent_timer_state.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class PomodoroPage extends StatefulWidget {
  const PomodoroPage({super.key});
  @override
  State<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends State<PomodoroPage>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  int _remaining = 25 * 60;
  bool _running = false;
  int _session = 0; // completed pomodoros
  bool _isBreak = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  // Settings
  int _workMins = 25;
  int _shortBreakMins = 5;
  int _longBreakMins = 15;

  List<Map<String, dynamic>> _log = [];
  // #121: Surface JSON corruption instead of silently leaving log empty.
  String? _logLoadError;

  /// #130: keeps a running pomodoro alive across backgrounding / restart.
  final _stateStore = PersistentTimerState('pomodoro');

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('pomodoro'));
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.97,
      end: 1.03,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _remaining = _workMins * 60;
    _loadLog();
    _restoreTimerState();
  }

  /// Restore an in-flight pomodoro, fast-forwarded by the elapsed wall time.
  void _restoreTimerState() {
    final snap = _stateStore.restore();
    if (snap == null || !snap.running) return;
    setState(() {
      _session = (snap.extra['session'] as num?)?.toInt() ?? 0;
      _isBreak = snap.extra['isBreak'] as bool? ?? false;
      _remaining = snap.remainingSeconds;
    });
    if (snap.remainingSeconds <= 0) {
      // Ran out while we were away — settle the session immediately.
      unawaited(_onComplete());
    } else {
      _start();
    }
  }

  /// Snapshot timer state for [_restoreTimerState].
  void _persistTimerState() {
    unawaited(
      _stateStore.save(
        remainingSeconds: _remaining,
        running: _running,
        extra: {'isBreak': _isBreak, 'session': _session},
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLog() async {
    final p = PrefsCache.instance;
    try {
      final raw = p.getString('pomodoro_log') ?? '[]';
      if (!mounted) return;
      final decoded = await Isolate.run(() {
        final parsed = jsonDecode(raw);
        if (parsed is List) {
          return parsed
              .whereType<Map<dynamic, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return <Map<String, dynamic>>[];
      });
      if (!mounted) return;
      setState(() {
        _log = decoded;
        _logLoadError = null;
      });
    } catch (e, st) {
      AppLogger.error('PomodoroPage._loadLog: decode failed', '', e, st);
      if (kDebugMode)
        AppLogger.debug('Auto', '[Pomodoro] _loadLog decode failed: $e');
      if (!mounted) return;
      setState(
        () => _logLoadError =
            'Saved sessions corrupted — showing empty log. Error: $e',
      );
    }
  }

  Future<void> _saveLog() async {
    final p = PrefsCache.instance;
    final encoded = await Isolate.run(() => jsonEncode(_log));
    await p.setString('pomodoro_log', encoded);
  }

  int get _totalSeconds => _isBreak
      ? (_session % 4 == 0 && _session > 0
            ? _longBreakMins * 60
            : _shortBreakMins * 60)
      : _workMins * 60;

  void _start() {
    _timer?.cancel();
    if (_remaining <= 0) _reset();
    if (!mounted) return;
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remaining <= 1) {
        t.cancel();
        HapticGate.run(HapticFeedback.heavyImpact);
        unawaited(_onComplete());
      } else {
        setState(() => _remaining--);
        _persistTimerState();
      }
    });
    _persistTimerState();
  }

  Future<void> _onComplete() async {
    _timer?.cancel();
    if (!_isBreak) {
      final newCount = _session + 1;
      _log.insert(0, {
        'session': newCount,
        'time': DateTime.now().millisecondsSinceEpoch,
        'type': 'work',
      });
      await _saveLog();
      if (!mounted) return;
      setState(() {
        _session = newCount;
        _isBreak = true;
        _running = false;
      });
      _remaining = _totalSeconds;
    } else {
      if (!mounted) return;
      setState(() {
        _isBreak = false;
        _running = false;
      });
      _remaining = _workMins * 60;
    }
    unawaited(_stateStore.clear());
    HapticGate.run(HapticFeedback.mediumImpact);
  }

  void _pause() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _running = false);
    _persistTimerState();
  }

  void _reset() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() {
      _running = false;
      _isBreak = false;
      _remaining = _workMins * 60;
    });
    unawaited(_stateStore.clear());
  }

  Future<void> _skip() async {
    _timer?.cancel();
    await _onComplete();
  }

  String _fmt(int secs) {
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get _progress => _totalSeconds > 0 ? _remaining / _totalSeconds : 0;

  /// FEAT-LIFE-003: companion status by phase.
  String get _companionStatus {
    if (_isBreak) return 'Break time — stretch with me!';
    if (_running || _remaining < _totalSeconds) {
      return 'Studying with you...';
    }
    return 'Ready when you are';
  }

  /// FEAT-LIFE-003: today's completed work sessions from [_log].
  /// Log entries have shape {'session': int, 'time': msEpoch, 'type': 'work'}
  /// with no stored duration, so each counts as [_workMins] minutes
  /// (or its 'minutes' value if one was ever stored). Derived only —
  /// nothing new is persisted.
  ({int minutes, int sessions}) get _todayFocus {
    final now = DateTime.now();
    var minutes = 0;
    var sessions = 0;
    for (final e in _log) {
      if ((e['type']?.toString() ?? 'work') != 'work') continue;
      final t = e['time'];
      final int? ms = t is int
          ? t
          : (t is num ? t.toInt() : int.tryParse(t?.toString() ?? ''));
      if (ms == null) continue;
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      if (d.year != now.year || d.month != now.month || d.day != now.day) {
        continue;
      }
      final m = e['minutes'];
      minutes += m is num ? m.toInt() : _workMins;
      sessions++;
    }
    return (minutes: minutes, sessions: sessions);
  }

  String get _todayFocusLabel {
    final f = _todayFocus;
    return 'Today: ${f.minutes ~/ 60}h ${f.minutes % 60}m focused '
        '· ${f.sessions} session${f.sessions == 1 ? '' : 's'}';
  }

  Widget _buildCompanionCard() {
    WaifuProfile waifu;
    try {
      waifu = WaifuProfiles.current;
    } catch (_) {
      waifu = WaifuProfiles.zeroTwo;
    }
    final avatarPath = waifu.avatar.isNotEmpty
        ? waifu.avatar
        : WaifuProfiles.zeroTwo.avatar;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            ClipOval(
              child: Image.asset(
                avatarPath,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Image.asset(
                  WaifuProfiles.zeroTwo.avatar,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    waifu.name,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _companionStatus,
                    style: GoogleFonts.outfit(
                      color: _themeColor.withValues(alpha: 0.85),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _todayFocusLabel,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color get _themeColor =>
      _isBreak ? Colors.greenAccent : Theme.of(context).colorScheme.primary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.09,
        tint: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        _timer?.cancel();
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white.withValues(alpha: 0.60),
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'POMODORO TIMER',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            '$_session sessions completed${_session >= 4 ? ' ??' : ''}',
                            style: GoogleFonts.outfit(
                              color: _themeColor.withValues(alpha: 0.7),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // FEAT-LIFE-003: companion studies-alongside card + today's total
              _buildCompanionCard(),

              const SizedBox(height: 12),

              // Mode indicator
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _modeChip('Work', !_isBreak),
                    const SizedBox(width: 8),
                    _modeChip(
                      'Short Break',
                      _isBreak && (_session % 4 != 0 || _session == 0),
                    ),
                    const SizedBox(width: 8),
                    _modeChip(
                      'Long Break',
                      _isBreak && _session % 4 == 0 && _session > 0,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Timer circle
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (ctx, _) => Transform.scale(
                  scale: _running ? _pulseAnim.value : 1.0,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.04),
                      border: Border.all(
                        color: _themeColor.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 210,
                          height: 210,
                          child: CircularProgressIndicator(
                            value: _progress,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.05,
                            ),
                            valueColor: AlwaysStoppedAnimation(_themeColor),
                            strokeWidth: 8,
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isBreak ? '\u2615' : '\uD83D\uDC95',
                              style: const TextStyle(fontSize: 28),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _fmt(_remaining),
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _isBreak ? 'BREAK' : 'FOCUS',
                              style: GoogleFonts.outfit(
                                color: _themeColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Pomodoro dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (i) => Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < (_session % 4)
                          ? Theme.of(context).colorScheme.primary
                          : Colors.white.withValues(alpha: 0.1),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ctrlBtn(
                    Icons.skip_previous_rounded,
                    Colors.white.withValues(alpha: 0.38),
                    _reset,
                  ),
                  const SizedBox(width: 20),
                  _ctrlBtn(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    _themeColor,
                    _running ? _pause : _start,
                    large: true,
                  ),
                  const SizedBox(width: 20),
                  _ctrlBtn(
                    Icons.skip_next_rounded,
                    Colors.white.withValues(alpha: 0.38),
                    _skip,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Settings row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _settingChip('Work', _workMins, (v) {
                      if (!mounted) return;
                      setState(() {
                        _workMins = v;
                        if (!_running && !_isBreak) _remaining = v * 60;
                      });
                    }),
                    _settingChip('Short', _shortBreakMins, (v) {
                      if (!mounted) return;
                      setState(() => _shortBreakMins = v);
                    }),
                    _settingChip('Long', _longBreakMins, (v) {
                      if (!mounted) return;
                      setState(() => _longBreakMins = v);
                    }),
                  ],
                ),
              ),

              // #121: Show error UI when JSON corruption was detected.
              if (_logLoadError case final err?) ...[
                const Divider(color: Colors.white12, height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.redAccent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Colors.redAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Couldn\'t load sessions',
                                style: GoogleFonts.outfit(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                err,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () async {
                            final p = PrefsCache.instance;
                            await p.remove('pomodoro_log');
                            if (!mounted) return;
                            setState(() {
                              _log = [];
                              _logLoadError = null;
                            });
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Corrupted log cleared'),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Clear',
                              style: GoogleFonts.outfit(
                                color: Colors.redAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_log.isNotEmpty)
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _log.length.clamp(0, 5),
                      itemBuilder: (ctx, i) {
                        final l = _log[i];
                        final d = DateTime.fromMillisecondsSinceEpoch(
                          (l['time'] as num?)?.toInt() ?? 0,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              const Text(
                                '\uD83D\uDC95',
                                style: TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Session #${l['session']}',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${d.hour}:${d.minute.toString().padLeft(2, '0')}',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                else
                  const Spacer(),
              ] else if (_log.isNotEmpty) ...[
                const Divider(color: Colors.white12, height: 20),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Row(
                    children: [
                      Text(
                        'Recent sessions',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 11,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_log.length} total \uD83D\uDC95',
                        style: GoogleFonts.outfit(
                          color: _themeColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: _log.length.clamp(0, 5),
                    itemBuilder: (ctx, i) {
                      final l = _log[i];
                      final d = DateTime.fromMillisecondsSinceEpoch(
                        (l['time'] as num?)?.toInt() ?? 0,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Text(
                              '\uD83D\uDC95',
                              style: TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Session #${l['session']}',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${d.hour}:${d.minute.toString().padLeft(2, '0')}',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.24),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ] else
                const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeChip(String label, bool active) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: active
          ? _themeColor.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.04),
      border: Border.all(color: active ? _themeColor : Colors.white12),
    ),
    child: Text(
      label,
      style: GoogleFonts.outfit(
        color: active ? _themeColor : Colors.white.withValues(alpha: 0.24),
        fontSize: 10,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
  );

  Widget _ctrlBtn(
    IconData icon,
    Color color,
    VoidCallback onTap, {
    bool large = false,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: large ? 64 : 48,
      height: large ? 64 : 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: large ? 0.5 : 0.3)),
      ),
      child: Icon(icon, color: color, size: large ? 32 : 22),
    ),
  );

  static const _cycleValues = [5, 10, 15, 20, 25, 45, 60];

  Widget _settingChip(String label, int val, void Function(int) onChange) =>
      GestureDetector(
        onTap: () {
          final idx = _cycleValues.indexOf(val);
          final newVal = idx == -1
              ? _cycleValues.first
              : _cycleValues[(idx + 1) % _cycleValues.length];
          onChange(newVal);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.white.withValues(alpha: 0.04),
            border: Border.all(color: Colors.white12),
          ),
          child: Text(
            '$label: ${val}m',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 11,
            ),
          ),
        ),
      );
}

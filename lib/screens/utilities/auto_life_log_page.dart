import 'package:anime_waifu/core/cache/prefs_cache.dart';
// ignore_for_file: curly_braces_in_flow_control_structures, unnecessary_cast

import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Auto Life Log v2 — Automatic activity tracking with animated cards,
/// timeline visualization, stats overview, and Zero Two context.
class AutoLifeLogPage extends StatefulWidget {
  const AutoLifeLogPage({super.key});
  @override
  State<AutoLifeLogPage> createState() => _AutoLifeLogPageState();
}

class _AutoLifeLogPageState extends State<AutoLifeLogPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeCtrl;
  List<Map<String, dynamic>> _logs = [];
  bool _autoTrack = true;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('auto_life_log'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _load();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = PrefsCache.instance;
    final d = prefs.getString('auto_life_log');
    if (d != null && d.isNotEmpty) {
      if (!mounted) return;
      setState(
        () => _logs = d.split('||').map((e) {
          final parts = e.split('|');
          return {
            'activity': parts[0],
            'detail': parts.length > 1 ? parts[1] : '',
            'time': parts.length > 2
                ? parts[2]
                : DateTime.now().toIso8601String(),
            'emoji': parts.length > 3 ? parts[3] : '📱',
          };
        }).toList(),
      );
    } else {
      if (!mounted) return;
      setState(() => _logs = _generateDefaultLogs());
      unawaited(_save());
    }
    _autoTrack = prefs.getBool('auto_track') ?? true;
  }

  List<Map<String, dynamic>> _generateDefaultLogs() {
    final now = DateTime.now();
    return [
      {
        'activity': 'Woke up with Zero Two',
        'detail': 'Checked morning greeting & briefing',
        'time': now.subtract(const Duration(hours: 3)).toIso8601String(),
        'emoji': '☀️',
      },
      {
        'activity': 'Focus & Work Session',
        'detail': 'Productivity flow with waifu companion',
        'time': now
            .subtract(const Duration(hours: 1, minutes: 30))
            .toIso8601String(),
        'emoji': '💻',
      },
      {
        'activity': 'Chat & Affection Moment',
        'detail': 'Sweet chat exchange with darling',
        'time': now.subtract(const Duration(minutes: 20)).toIso8601String(),
        'emoji': '💕',
      },
    ];
  }

  Future<void> _save() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(
      'auto_life_log',
      _logs
          .map(
            (l) => '${l['activity']}|${l['detail']}|${l['time']}|${l['emoji']}',
          )
          .join('||'),
    );
    await prefs.setBool('auto_track', _autoTrack);
  }

  void _showAddActivityDialog() {
    final actCtrl = TextEditingController();
    final detCtrl = TextEditingController();
    String selectedEmoji = '✨';
    final emojis = ['✨', '💻', '💕', '☕', '🎮', '🏃', '📚', '🍕'];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF161B22),
          title: Text(
            'Log Activity',
            style: GoogleFonts.outfit(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: emojis
                    .map(
                      (e) => GestureDetector(
                        onTap: () => setDlgState(() => selectedEmoji = e),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: selectedEmoji == e
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.3)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selectedEmoji == e
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.transparent,
                            ),
                          ),
                          child: Text(e, style: const TextStyle(fontSize: 20)),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: actCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Activity Name',
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: detCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Details / Note',
                  labelStyle: TextStyle(color: Colors.white60),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final act = actCtrl.text.trim();
                if (act.isEmpty) return;
                setState(() {
                  _logs.insert(0, {
                    'activity': act,
                    'detail': detCtrl.text.trim(),
                    'time': DateTime.now().toIso8601String(),
                    'emoji': selectedEmoji,
                  });
                  _save();
                });
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final today = DateTime.now();
    final todayLogs = _logs.where((l) {
      final t = DateTime.tryParse(l['time'] ?? '');
      return t != null &&
          t.day == today.day &&
          t.month == today.month &&
          t.year == today.year;
    }).toList();

    return FeaturePageV2(
      title: 'AUTO LIFE LOG',
      subtitle: '${todayLogs.length} activities today • ${_logs.length} total',
      onBack: () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: _showAddActivityDialog,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () {
            HapticGate.run(HapticFeedback.lightImpact);
            if (!mounted) return;
            setState(() {
              _autoTrack = !_autoTrack;
              _save();
            });
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _autoTrack
                  ? Colors.greenAccent.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _autoTrack ? Colors.greenAccent : Colors.white12,
              ),
            ),
            child: Icon(
              _autoTrack ? Icons.toggle_on : Icons.toggle_off,
              color: _autoTrack
                  ? Colors.greenAccent
                  : Colors.white.withValues(alpha: 0.30),
              size: 24,
            ),
          ),
        ),
      ],
      content: FadeTransition(
        opacity: _fadeCtrl,
        child: Column(
          children: [
            // Today summary card
            AnimatedEntry(
              index: 0,
              child: GlassCard(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TODAY',
                          style: GoogleFonts.outfit(
                            color: Colors.deepPurpleAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          '${todayLogs.length} activities logged',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.54),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${_logs.length}',
                          style: GoogleFonts.outfit(
                            color: Colors.tealAccent,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'TOTAL',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.30),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Timeline header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.timeline_rounded,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'ACTIVITY TIMELINE',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _logs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('📱', style: TextStyle(fontSize: 48)),
                          const SizedBox(height: 12),
                          Text(
                            'No activities logged yet',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.30),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'I\'ll track your day automatically~',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.24),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) => _buildLogCard(i, _logs[i]),
                    ),
            ),

            // ── Waifu Card ──
            AnimatedEntry(
              index: 10,
              child: WaifuCommentary(
                text: _logs.isEmpty
                    ? '"I\'ll keep track of everything for you, Darling~"'
                    : _logs.length > 10
                    ? '"You\'ve been so active, Darling! Keep it up~ 💕"'
                    : '"Every moment with you is worth remembering~"',
                themeColor: tokens.glowColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(int index, Map<String, dynamic> log) {
    final t = DateTime.tryParse(log['time'] ?? '');
    final timeStr = t != null
        ? '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}'
        : '';
    final dateStr = t != null ? '${t.day}/${t.month}' : '';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + index * 50),
      curve: Curves.easeOut,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - val)),
          child: child,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.deepPurpleAccent.withValues(alpha: 0.7),
                ),
              ),
              if (index < _logs.length - 1)
                Container(
                  width: 2,
                  height: 40,
                  color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Text(
                    log['emoji'] ?? '📱',
                    style: const TextStyle(fontSize: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log['activity'] ?? '',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          log['detail'] ?? '',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.30),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        timeStr,
                        style: GoogleFonts.outfit(
                          color: Colors.deepPurpleAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        dateStr,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.24),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/widgets/particle_effects_engine.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// SMART MOOD JOURNAL WITH AI INSIGHTS
///
/// Log moods with notes, view emotional heatmap, trend charts, and get
/// AI-powered insights about your emotional patterns.
/// ═══════════════════════════════════════════════════════════════════════════

class SmartMoodJournalPage extends StatefulWidget {
  const SmartMoodJournalPage({super.key});

  @override
  State<SmartMoodJournalPage> createState() => _SmartMoodJournalPageState();
}

class _SmartMoodJournalPageState extends State<SmartMoodJournalPage>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  List<_MoodEntry> _entries = [];
  int _selectedMood = -1;
  final _noteCtrl = TextEditingController();

  static const _moods = [
    {'emoji': '😄', 'label': 'Happy', 'color': 0xFF4CAF50, 'value': 5},
    {'emoji': '🙂', 'label': 'Good', 'color': 0xFF8BC34A, 'value': 4},
    {'emoji': '😐', 'label': 'Meh', 'color': 0xFFFFEB3B, 'value': 3},
    {'emoji': '😔', 'label': 'Sad', 'color': 0xFF2196F3, 'value': 2},
    {'emoji': '😠', 'label': 'Angry', 'color': 0xFFF44336, 'value': 1},
    {'emoji': '😴', 'label': 'Tired', 'color': 0xFF9C27B0, 'value': 2},
  ];

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _loadEntries();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('smart_mood_journal') ?? '[]';
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final parsed = <_MoodEntry>[];
        for (final item in decoded) {
          if (item is Map) {
            parsed.add(_MoodEntry.fromJson(Map<String, dynamic>.from(item)));
          }
        }
        if (mounted) {
          setState(() {
            _entries = parsed..sort((a, b) => b.time.compareTo(a.time));
          });
        }
      }
    } catch (e, st) {
      AppLogger.warn('SmartMoodJournal', 'Caught: $e', e, st);
    }
  }

  Future<void> _saveEntries() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(
      'smart_mood_journal',
      jsonEncode(_entries.map((e) => e.toJson()).toList()),
    );
  }

  void _addEntry() {
    if (_selectedMood < 0 || _selectedMood >= _moods.length) return;
    HapticGate.run(HapticFeedback.mediumImpact);
    final mood = _moods[_selectedMood];
    setState(() {
      _entries.insert(
        0,
        _MoodEntry(
          emoji: mood['emoji']?.toString() ?? '😐',
          label: mood['label']?.toString() ?? 'Unknown',
          value: (mood['value'] as num?)?.toInt() ?? 3,
          color: (mood['color'] as num?)?.toInt() ?? 0xFF4CAF50,
          note: _noteCtrl.text.trim(),
          time: DateTime.now(),
        ),
      );
      _selectedMood = -1;
    });
    _noteCtrl.clear();
    _saveEntries();
  }

  // ── AI Insight computation ──────────────────────────────────────────────
  String get _aiInsight {
    if (_entries.length < 3)
      return 'Log 3+ entries to unlock AI insights about your emotional patterns.';

    final last7 = _entries
        .where(
          (e) =>
              e.time.isAfter(DateTime.now().subtract(const Duration(days: 7))),
        )
        .toList();
    final avg = last7.isEmpty
        ? 3.0
        : last7.map((e) => e.value).reduce((a, b) => a + b) / last7.length;

    final moodCounts = <String, int>{};
    for (final e in last7) {
      moodCounts[e.label] = (moodCounts[e.label] ?? 0) + 1;
    }
    final topMood = moodCounts.isNotEmpty
        ? (moodCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key
        : 'None';

    if (avg >= 4)
      return '🌟 Your mood has been excellent this week! $topMood is your dominant emotion. Keep up the positive energy!';
    if (avg >= 3)
      return '😊 You\'re feeling balanced. Your most frequent mood is $topMood. Consider what triggers your best days.';
    if (avg >= 2)
      return '💜 You\'ve had some tough days. Your top mood was $topMood. Try a breathing exercise or journaling to process feelings.';
    return '💙 It seems like a challenging period. Your dominant mood is $topMood. Consider reaching out to someone you trust.';
  }

  int get _weeklyEntries => _entries
      .where(
        (e) => e.time.isAfter(DateTime.now().subtract(const Duration(days: 7))),
      )
      .length;

  double get _avgMood {
    final last7 = _entries
        .where(
          (e) =>
              e.time.isAfter(DateTime.now().subtract(const Duration(days: 7))),
        )
        .toList();
    if (last7.isEmpty) return 3.0;
    return last7.map((e) => e.value).reduce((a, b) => a + b) / last7.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ParticleEffects(
        preset: _avgMood >= 3.5
            ? ParticlePreset.sakura
            : _avgMood >= 2.5
            ? ParticlePreset.bubbles
            : ParticlePreset.rain,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0A2E), Color(0xFF0A0A1A), Color(0xFF050510)],
            ),
          ),
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _entranceCtrl,
              builder: (_, child) => Opacity(
                opacity: _entranceCtrl.value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - _entranceCtrl.value)),
                  child: child,
                ),
              ),
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    backgroundColor: Colors.transparent,
                    pinned: true,
                    expandedHeight: 80,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        'Mood Journal',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStatsRow(),
                          const SizedBox(height: 16),
                          _buildInsightCard(),
                          const SizedBox(height: 16),
                          _buildMoodSelector(),
                          const SizedBox(height: 12),
                          _buildNoteInput(),
                          const SizedBox(height: 12),
                          _buildSaveButton(),
                          const SizedBox(height: 24),
                          Text(
                            'JOURNAL ENTRIES',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.35),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                  if (_entries.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('📝', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 12),
                            Text(
                              'No entries yet',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.separated(
                        itemCount: _entries.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _buildEntryCard(_entries[i]),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _statChip(
          Icons.timeline_rounded,
          '${_entries.length}',
          'Entries',
          const Color(0xFF7C4DFF),
        ),
        const SizedBox(width: 10),
        _statChip(
          Icons.calendar_view_week_rounded,
          '$_weeklyEntries',
          'This Week',
          const Color(0xFF00BCD4),
        ),
        const SizedBox(width: 10),
        _statChip(
          Icons.mood_rounded,
          _avgMood.toStringAsFixed(1),
          'Avg Mood',
          const Color(0xFFFFB74D),
        ),
      ],
    );
  }

  Widget _statChip(IconData icon, String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.1), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color.withValues(alpha: 0.6), size: 16),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF7C4DFF).withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF7C4DFF).withValues(alpha: 0.12),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: const Color(0xFF7C4DFF).withValues(alpha: 0.7),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'AI INSIGHT',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF7C4DFF).withValues(alpha: 0.6),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _aiInsight,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(_moods.length, (i) {
        final m = _moods[i];
        final selected = _selectedMood == i;
        final colorVal = (m['color'] as num?)?.toInt() ?? 0xFF7C4DFF;
        final emojiStr = m['emoji']?.toString() ?? '😐';
        final labelStr = m['label']?.toString() ?? '';
        return GestureDetector(
          onTap: () {
            HapticGate.run(HapticFeedback.selectionClick);
            setState(() => _selectedMood = i);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 50,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: selected
                  ? Color(colorVal).withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.04),
              border: Border.all(
                color: selected ? Color(colorVal) : Colors.white12,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  emojiStr,
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(height: 2),
                Text(
                  labelStr,
                  style: GoogleFonts.outfit(
                    color: selected
                        ? Color(colorVal)
                        : Colors.white.withValues(alpha: 0.38),
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNoteInput() {
    return TextField(
      controller: _noteCtrl,
      style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
      maxLines: 3,
      decoration: InputDecoration(
        hintText: 'Add a note... (optional)',
        hintStyle: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.30),
          fontSize: 12,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: const Color(0xFF7C4DFF).withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7C4DFF), width: 1.2),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _selectedMood >= 0 ? _addEntry : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: _selectedMood >= 0
              ? const LinearGradient(
                  colors: [Color(0xFF7C4DFF), Color(0xFFE040FB)],
                )
              : null,
          color: _selectedMood >= 0
              ? null
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          boxShadow: _selectedMood >= 0
              ? [
                  BoxShadow(
                    color: const Color(0xFF7C4DFF).withValues(alpha: 0.25),
                    blurRadius: 12,
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            'Save Mood Entry',
            style: GoogleFonts.outfit(
              color: _selectedMood >= 0
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.30),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntryCard(_MoodEntry entry) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Text(entry.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.label,
                  style: GoogleFonts.outfit(
                    color: Color(entry.color),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (entry.note.isNotEmpty)
                  Text(
                    entry.note,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Text(
            _timeAgo(entry.time),
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.24),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${d.day}/${d.month}';
  }
}

class _MoodEntry {
  final String emoji;
  final String label;
  final int value;
  final int color;
  final String note;
  final DateTime time;

  _MoodEntry({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
    required this.note,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
    'emoji': emoji,
    'label': label,
    'value': value,
    'color': color,
    'note': note,
    'time': time.millisecondsSinceEpoch,
  };

  factory _MoodEntry.fromJson(Map<String, dynamic> json) => _MoodEntry(
    emoji: json['emoji']?.toString() ?? '😐',
    label: json['label']?.toString() ?? 'Unknown',
    value: (json['value'] as num?)?.toInt() ?? 3,
    color: (json['color'] as num?)?.toInt() ?? 0xFFAAAAAA,
    note: json['note']?.toString() ?? '',
    time: DateTime.fromMillisecondsSinceEpoch(
      (json['time'] as num?)?.toInt() ?? 0,
    ),
  );
}

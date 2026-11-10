import 'dart:async' show unawaited;
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/wellness/hydration_nutrition_service.dart';
import 'package:anime_waifu/services/wellness/mood_correlation.dart';

import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/wellness/mood_repository.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

/// Mood Tracker — UI only; all persistence lives in [MoodRepository] (V1).
class MoodTrackerPage extends StatefulWidget {
  const MoodTrackerPage({super.key});
  @override
  State<MoodTrackerPage> createState() => _MoodTrackerPageState();
}

class _MoodTrackerPageState extends State<MoodTrackerPage>
    with SingleTickerProviderStateMixin {
  static const int _kPageSize = 30;

  final _repo = MoodRepository.instance;
  final _noteCtrl = TextEditingController();
  final _noteFocus = FocusNode(); // V7
  final _scrollCtrl = ScrollController(); // V10
  late AnimationController _fadeCtrl;

  // V3/V13 — sorted cache + derived weekly count (never recomputed in build).
  List<Map<String, dynamic>> _entries = [];
  int _cachedWeeklyCount = 0;
  int _visibleCount = _kPageSize;
  bool _loading = true;
  bool _saving = false;
  int _selectedMood = -1;

  String? get _uid => _repo.uid;
  String get _selectedMoodLabel =>
      _selectedMood < 0 ? 'Waiting' : MoodType.values[_selectedMood].label;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('mood_tracker'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scrollCtrl.addListener(_onScroll); // V10
    _loadEntries();
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _fadeCtrl.dispose();
    _noteCtrl.dispose();
    _noteFocus.dispose(); // V7
    super.dispose();
  }

  void _onScroll() {
    // V10 — paginate when near bottom.
    if (!_scrollCtrl.hasClients || _loading) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 400 &&
        _visibleCount < _entries.length) {
      setState(() {
        _visibleCount = (_visibleCount + _kPageSize).clamp(0, _entries.length);
      });
    }
  }

  void _refreshDerived() {
    // V3 (sorted invariant) + V13 (cached weekly count).
    _entries.sort(
      (a, b) => ((b['time'] as num?)?.toInt() ?? 0).compareTo((a['time'] as num?)?.toInt() ?? 0),
    );
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    _cachedWeeklyCount = _entries
        .where((e) => ((e['time'] as num?)?.toInt() ?? 0) >= cutoff)
        .length;
    _visibleCount = _visibleCount.clamp(
      0,
      _entries.isEmpty ? _kPageSize : _entries.length.clamp(1, 1 << 30),
    );
    if (_entries.length <= _kPageSize) {
      _visibleCount = _entries.length;
    } else if (_visibleCount < _kPageSize) {
      _visibleCount = _kPageSize.clamp(0, _entries.length);
    }
  }

  Future<void> _loadEntries() async {
    setState(() => _loading = true);
    try {
      // V11 — timeout lives inside the repository (adaptive, not 1200ms).
      _entries = await _repo.loadEntries();
      _refreshDerived();
    } catch (e, st) {
      // V16 — structured log (repository already reports to Crashlytics).
      AppLogger.error('MoodTracker', 'loadEntries failed', e, st);
      _entries = _repo.loadLocal();
      _refreshDerived();
    }
    // V4 — best-effort retry of offline queue when back online.
    unawaited(
      _repo.syncPending().catchError((Object e, StackTrace st) {
        AppLogger.error('MoodTracker', 'syncPending failed', e, st);
        return 0;
      }),
    );
    if (mounted) {
      setState(() => _loading = false);
      _fadeCtrl.forward();
    }
  }

  Future<void> _saveEntry() async {
    if (_selectedMood < 0 || _saving) return;
    _noteFocus.unfocus(); // V7 — dismiss keyboard on save.
    HapticGate.run(HapticFeedback.mediumImpact);
    final mood = MoodType.values[_selectedMood];
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entry = {
      'id': 'mood_${nowMs}_$_selectedMood',
      'emoji': mood.emoji,
      'label': mood.label,
      'note': _noteCtrl.text.trim(),
      'time': nowMs,
    };
    setState(() => _saving = true);
    bool persisted = false;
    try {
      persisted = await _repo.saveEntry(entry);
    } catch (e, st) {
      AppLogger.error('MoodTracker', 'saveEntry failed', e, st);
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (persisted) {
        _entries = [..._entries, entry];
        _refreshDerived();
        _selectedMood = -1;
      }
    });
    if (persisted) {
      _noteCtrl.clear();
      _snack('Mood saved to your journal.');
    } else {
      showErrorSnackbar(context, 'Could not save mood. Please try again.');
    }
  }

  Future<void> _deleteEntryById(String id, int idx) async {
    if (idx < 0 || idx >= _entries.length) return;
    final removed = Map<String, dynamic>.from(_entries[idx]);
    setState(() {
      _entries = [..._entries]..removeAt(idx);
      _refreshDerived();
    });
    try {
      await _repo.deleteEntry(id);
    } catch (e, st) {
      AppLogger.error('MoodTracker', 'deleteEntry failed', e, st);
    }
    if (!mounted) return;
    // V9 — undo SnackBar.
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Deleted " ${removed[AppLocalizations.of(context).label]}".',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        backgroundColor: AppPalette.cFF2A2A3A,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'UNDO',
          textColor: V2Theme.primaryColor,
          onPressed: () async {
            try {
              await _repo.saveEntry(removed);
            } catch (e, st) {
              AppLogger.error('MoodTracker', 'undo failed', e, st);
            }
            if (!mounted) return;
            setState(() {
              final next = [..._entries];
              next.insert(idx.clamp(0, next.length), removed);
              _entries = next;
              _refreshDerived();
            });
          },
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _editEntry(Map<String, dynamic> entry) async {
    // V17 — swipe-to-edit: correct note of a past entry.
    final ctrl = TextEditingController(text: entry['note']?.toString() ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.cFF23232F,
        title: Text(
          AppLocalizations.of(context).editNoteLabel(entry['label']),
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          style: GoogleFonts.outfit(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Update your note…',
            hintStyle: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.35),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).cancel ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(AppLocalizations.of(context).save ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null || !mounted) return;
    final id = entry['id']?.toString();
    if (id == null) return;
    try {
      await _repo.updateEntry(id, {'note': result});
    } catch (e, st) {
      AppLogger.error('MoodTracker', 'updateEntry failed', e, st);
    }
    if (!mounted) return;
    setState(() {
      final i = _entries.indexWhere((e) => e['id']?.toString() == id);
      if (i >= 0) {
        _entries = [..._entries];
        _entries[i] = {..._entries[i], 'note': result};
        _refreshDerived();
      }
    });
    _snack('Entry updated.');
  }

  void _snack(String msg) {
    if (!mounted) return;
    showSuccessSnackbar(context, msg);
  }

  // V8 — intl for absolute dates; short relative labels for recency.

  /// FEAT-LIFE-006 — mood ↔ lifestyle correlation card.
  ///
  /// Reads the same stores the rest of the app writes: mood entries (label
  /// mapped to a 1–5 rating), hydration logs (250 ml = 1 glass) and the
  /// health-dashboard prefs for today's sleep hours / focus minutes. The
  /// analysis itself lives in [mood_correlation.dart] and is pure.
  Widget _buildCorrelationCard() {
    if (_entries.isEmpty) return const SizedBox.shrink();
    const ratings = {
      'Happy': 5.0,
      'Good': 4.0,
      'Meh': 3.0,
      'Sad': 2.0,
      'Angry': 1.0,
      'Tired': 2.0,
    };
    final moodDays = <MoodDayRating>[];
    for (final e in _entries) {
      final ms = (e['time'] as num?)?.toInt() ?? 0;
      if (ms <= 0) continue;
      moodDays.add(MoodDayRating(
        day: DateTime.fromMillisecondsSinceEpoch(ms),
        rating: ratings[e['label']?.toString()] ?? 3.0,
      ));
    }
    final waterByDay = <DateTime, double>{};
    for (final log
        in HydrationNutritionService.instance.getRecentWaterLogs(limit: 365)) {
      waterByDay.update(
        log.timestamp,
        (v) => v + log.amountMl / 250.0,
        ifAbsent: () => log.amountMl / 250.0,
      );
    }
    final prefs = PrefsCache.instance;
    final today = DateTime.now();
    final sleepVal = prefs.getDouble('health_sleep');
    final focusVal = prefs.getInt('wellness_focus_minutes');
    final result = analyzeMoodCorrelation(
      moodDays: moodDays,
      sleepHoursByDay: sleepVal == null ? const {} : {today: sleepVal},
      waterGlassesByDay: waterByDay,
      focusMinutesByDay: focusVal == null
          ? const {}
          : {today: focusVal.toDouble()},
    );
    String fmt(double? v, String unit) =>
        v == null ? '—' : '${v.toStringAsFixed(1)} $unit';
    String fmtCorr(double? r, String label) => r == null
        ? '$label: n/a'
        : '$label ρ=${r.toStringAsFixed(2)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassCard(
        margin: EdgeInsets.zero,
        glow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insights_rounded,
                    color: V2Theme.primaryColor, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Correlation & Weekly Summary',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              result.weeklySummary,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 12,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _CorrelationChip(
                    label: 'Avg mood',
                    value: switch (result.avgMood) {
                      final avgMood? => avgMood.toStringAsFixed(2),
                      _ => '—',
                    }),
                _CorrelationChip(
                    label: 'Avg sleep',
                    value: fmt(result.avgSleepHours, 'h')),
                _CorrelationChip(
                    label: 'Avg water',
                    value: fmt(result.avgWaterGlasses, 'glasses')),
                _CorrelationChip(
                    label: 'Avg focus',
                    value: fmt(result.avgFocusMinutes, 'min')),
                _CorrelationChip(
                    label: fmtCorr(result.sleepCorrelation, 'Sleep'),
                    value: 'ρ'),
                _CorrelationChip(
                    label: fmtCorr(result.waterCorrelation, 'Water'),
                    value: 'ρ'),
                _CorrelationChip(
                    label: fmtCorr(result.focusCorrelation, 'Focus'),
                    value: 'ρ'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    try {
      return DateFormat.yMMMd().format(d);
    } catch (e) {
      return '${d.day}/${d.month}/${d.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.09,
        tint: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildSnapshotCard(),
              _buildComposer(),
              _buildCorrelationCard(),
              const SizedBox(height: 16),
              Expanded(child: _buildHistory()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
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
                  AppLocalizations.of(context).moodTracker ,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  AppLocalizations.of(context).pEntriesSyncedToYourTimeline(_entries.length) ,
                  style: GoogleFonts.outfit(
                    color: Colors.greenAccent.withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _loadEntries,
            child: Icon(
              Icons.refresh_rounded,
              color: Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSnapshotCard() {
    final selectedEmoji = _selectedMood < 0
        ? '🙂'
        : MoodType.values[_selectedMood].emoji;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          GlassCard(
            margin: EdgeInsets.zero,
            glow: true,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context).moodSnapshot ,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _selectedMood < 0
                            ? 'Check in with yourself'
                            : 'Ready to log $_selectedMoodLabel',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _entries.isEmpty
                            ? 'Start your first mood entry and build a clearer emotional history over time.'
                            : 'You logged $_cachedWeeklyCount entries in the last 7 days. Short notes help the pattern make sense later.',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                ProgressRing(
                  progress: (_entries.length.clamp(0, 14)) / 14,
                  foreground: V2Theme.primaryColor,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(selectedEmoji, style: const TextStyle(fontSize: 30)),
                      const SizedBox(height: 6),
                      Text(
                        AppLocalizations.of(context).p5(_entries.length) ,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        AppLocalizations.of(context).entries ,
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Entries',
                  value: '${_entries.length}',
                  icon: Icons.timeline_rounded,
                  color: V2Theme.primaryColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  title: 'This Week',
                  value: '$_cachedWeeklyCount',
                  icon: Icons.calendar_view_week_rounded,
                  color: V2Theme.secondaryColor,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Selected',
                  value: _selectedMoodLabel,
                  icon: Icons.emoji_emotions_outlined,
                  color: Colors.amberAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  title: 'Storage',
                  value: _uid == null ? 'Local' : 'Cloud',
                  icon: Icons.cloud_done_outlined,
                  color: Colors.lightGreenAccent,
                ),
              ),
            ],
          ),
          // V18 — fl_chart weekly trend summary.
          if (_entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            _WeeklyTrendChart(entries: _entries),
          ],
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).howAreYouFeeling ,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(MoodType.values.length, (i) {
                final mood = MoodType.values[i];
                final sel = _selectedMood == i;
                // V12 — label uses precomputed readable color on selection.
                final labelColor = sel
                    ? mood.readableTextColor
                    : Colors.white.withValues(alpha: 0.38);
                return Semantics(
                  button: true,
                  selected: sel,
                  label: 'Mood ${mood.label}',
                  child: GestureDetector(
                    onTap: () {
                      HapticGate.run(HapticFeedback.selectionClick);
                      setState(() => _selectedMood = i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 50,
                      height: 56,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: sel
                            ? mood.color.withValues(alpha: 0.85)
                            : Colors.white.withValues(alpha: 0.04),
                        border: Border.all(
                          color: sel ? mood.color : Colors.white12,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            mood.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mood.label,
                            style: GoogleFonts.outfit(
                              color: labelColor,
                              fontSize: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            focusNode: _noteFocus, // V7
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveEntry(),
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
            cursorColor: V2Theme.primaryColor,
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
                  color: V2Theme.primaryColor.withValues(alpha: 0.2),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: V2Theme.primaryColor.withValues(alpha: 0.5),
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_selectedMood < 0 || _saving) ? null : _saveEntry,
              // V14 — native WidgetStateProperty for disabled state.
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.disabled)) {
                    return Colors.white12;
                  }
                  if (states.contains(WidgetState.pressed)) {
                    return V2Theme.primaryColor.withValues(alpha: 0.8);
                  }
                  return V2Theme.primaryColor;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.disabled)) {
                    return Colors.white.withValues(alpha: 0.38);
                  }
                  return Colors.white;
                }),
                elevation: WidgetStateProperty.all(0),
                shape: WidgetStateProperty.all(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      AppLocalizations.of(context).saveMood ,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: V2Theme.primaryColor,
        ),
      );
    }
    if (_entries.isEmpty) {
      return const EmptyState(
        icon: Icons.sentiment_satisfied_alt_outlined,
        title: 'No moods tracked yet',
        subtitle:
            'Log your first mood entry and this screen will start building your emotional timeline.',
      );
    }
    // V10 — paginated window over the cached sorted list.
    final visible = _entries.take(_visibleCount).toList();
    final hasMore = _visibleCount < _entries.length;
    return FadeTransition(
      opacity: _fadeCtrl,
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: visible.length + (hasMore ? 1 : 0),
        // V5 — stable identity for Dismissible across rebuilds/pagination.
        findChildIndexCallback: (Key key) {
          if (key is! ValueKey) return null;
          final target = key.value;
          final idx = _entries.indexWhere(
            (e) => (e['id'] ?? e['time']) == target,
          );
          if (idx < 0 || idx >= _visibleCount) return null;
          return idx;
        },
        itemBuilder: (ctx, i) {
          if (i >= visible.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: TextButton(
                  onPressed: () {
                    setState(() {
                      _visibleCount = (_visibleCount + _kPageSize).clamp(
                        0,
                        _entries.length,
                      );
                    });
                  },
                  child: Text(
                    AppLocalizations.of(context).loadMorePRemaining(_entries.length - _visibleCount) ,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            );
          }
          final e = visible[i];
          final id = (e['id'] ?? '${e['time']}_$i').toString();
          return Dismissible(
            key: ValueKey(e['id'] ?? e['time']),
            // V17 — startToEnd = edit, endToStart = delete.
            direction: DismissDirection.horizontal,
            confirmDismiss: (dir) async {
              if (dir == DismissDirection.startToEnd) {
                await _editEntry(e);
                return false;
              }
              return true;
            },
            background: Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 16),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.blueAccent.withValues(alpha: 0.15),
              ),
              child: const Icon(Icons.edit_outlined, color: Colors.blueAccent),
            ),
            secondaryBackground: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.redAccent.withValues(alpha: 0.15),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
              ),
            ),
            onDismissed: (_) {
              final realIdx = _entries.indexWhere(
                (x) => x['id']?.toString() == id,
              );
              unawaited(_deleteEntryById(id, realIdx));
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white.withValues(alpha: 0.04),
                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              ),
              child: Row(
                children: [
                  Text(
                    e['emoji']?.toString() ?? '😐',
                    style: const TextStyle(fontSize: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e['label']?.toString() ?? 'Unknown',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if ((e['note']?.toString() ?? '').isNotEmpty)
                          Text(
                            e['note'].toString(),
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
                    _formatTime(((e['time'] as num?)?.toInt()) ?? 0),
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.24),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// FEAT-LIFE-006 — small stat chip for the correlation card.
class _CorrelationChip extends StatelessWidget {
  final String label;
  final String value;
  const _CorrelationChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Text(
        '$label: $value',
        style: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.75),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// V18 — weekly trend chart (fl_chart). Counts per day over the last 7 days.
class _WeeklyTrendChart extends StatelessWidget {
  final List<Map<String, dynamic>> entries;
  const _WeeklyTrendChart({required this.entries});

  List<int> _counts() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final counts = List<int>.filled(7, 0);
    for (final e in entries) {
      final ms = (e['time'] as num?)?.toInt() ?? 0;
      if (ms <= 0) continue;
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      final day = DateTime(d.year, d.month, d.day);
      final diff = today.difference(day).inDays;
      if (diff >= 0 && diff < 7) counts[6 - diff]++;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts();
    final maxY =
        (counts.isEmpty ? 0 : counts.reduce((a, b) => a > b ? a : b))
            .toDouble() +
        1;
    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final weekday = DateTime.now().weekday; // 1 = Mon
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).weeklyTrend ,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barTouchData: const BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= 7)
                          return const Text(
                            '',
                          );
                        // Map bar index back to weekday label.
                        final label = dayLabels[(weekday - 7 + i + 70) % 7];
                        return Text(
                          label,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.54),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(7, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: counts[i].toDouble(),
                        color: V2Theme.primaryColor,
                        width: 18,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

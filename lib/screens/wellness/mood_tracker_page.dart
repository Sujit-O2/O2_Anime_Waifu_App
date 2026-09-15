import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:anime_waifu/core/v2_upgrade_kit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// Mood Tracker ? saves mood entries to Firestore + local cache
/// Firestore: mood/{uid} ? { entries: "[{...}]", updatedAt: Timestamp }
class MoodTrackerPage extends StatefulWidget {
  const MoodTrackerPage({super.key});
  @override
  State<MoodTrackerPage> createState() => _MoodTrackerPageState();
}

class _MoodTrackerPageState extends State<MoodTrackerPage>
    with SingleTickerProviderStateMixin {
  FirebaseFirestore? _db;
  FirebaseAuth? _auth;

  void _initFirebase() {
    if (Platform.isLinux) return;
    _db ??= FirebaseFirestore.instance;
    _auth ??= FirebaseAuth.instance;
  }
  final _noteCtrl = TextEditingController();
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;
  bool _saving = false;
  int _selectedMood = -1;
  late AnimationController _fadeCtrl;

  static const _moods = [
    {'emoji': '😄', 'label': 'Happy', 'color': 0xFF4CAF50},
    {'emoji': '🙂', 'label': 'Good', 'color': 0xFF8BC34A},
    {'emoji': '😐', 'label': 'Meh', 'color': 0xFFFFEB3B},
    {'emoji': '😔', 'label': 'Sad', 'color': 0xFF2196F3},
    {'emoji': '😠', 'label': 'Angry', 'color': 0xFFF44336},
    {'emoji': '😴', 'label': 'Tired', 'color': 0xFF9C27B0},
  ];

  String? get _uid => _auth?.currentUser?.uid;
  int get _weeklyEntries => _entries.where((entry) {
        final time = entry['time'] as int? ?? 0;
        return DateTime.now()
                .difference(DateTime.fromMillisecondsSinceEpoch(time))
                .inDays <
            7;
      }).length;

  String get _selectedMoodLabel =>
      _selectedMood < 0 ? 'Waiting' : _moods[_selectedMood]['label'].toString();

  @override
  void initState() {
    super.initState();
    _initFirebase();
    unawaited(AppDB.instance.recordUsage('mood_tracker'));
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _loadEntries();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    _initFirebase();
    if (_db == null) { setState(() => _loading = false); return; }
    setState(() => _loading = true);
    // Try Firestore first (500ms timeout to keep UI fast offline)
    if (_uid != null) {
      try {
        final doc = await _db!.collection('mood').doc(_uid).get().timeout(const Duration(milliseconds: 1200));
        if (doc.exists) {
          final raw = doc.data()?['entries'] as String?;
          if (raw != null && raw.isNotEmpty) {
            final decoded = jsonDecode(raw) as List;
            _entries =
                decoded.map((e) => Map<String, dynamic>.from(e)).toList();
            // Backfill missing id for old entries
            for (final e in _entries) {
              e['id'] ??= 'mood_${e['time']}_${e['label']}';
            }
            _entries
                .sort((a, b) => (b['time'] as int? ?? 0).compareTo(a['time'] as int? ?? 0));
            // Sync to local for offline
            await PrefsCache.instance.setString('mood_entries', jsonEncode(_entries));
            if (mounted) {
              setState(() => _loading = false);
              _fadeCtrl.forward();
            }
            return;
          }
        }
      } catch (e) { if (kDebugMode) debugPrint('MoodTracker: $e'); }
    }
    // Fallback: local cache (always works offline)
    final prefs = PrefsCache.instance;
    final raw = prefs.getString('mood_entries') ?? '[]';
    try {
      final decoded = jsonDecode(raw) as List;
      _entries = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      for (final e in _entries) {
        e['id'] ??= 'mood_${e['time']}_${e['label']}';
      }
      _entries.sort((a, b) => (b['time'] as int? ?? 0).compareTo(a['time'] as int? ?? 0));
    } catch (e) { if (kDebugMode) debugPrint('MoodTracker: $e'); }
    if (mounted) {
      setState(() => _loading = false);
      _fadeCtrl.forward();
    }
  }

  Future<void> _saveEntry() async {
    _initFirebase();
    if (_db == null) return;
    if (_selectedMood < 0 || _saving) return;
    HapticFeedback.mediumImpact();
    final mood = _moods[_selectedMood];
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final entry = {
      'id': 'mood_${nowMs}_$_selectedMood',
      'emoji': mood['emoji'],
      'label': mood['label'],
      'note': _noteCtrl.text.trim(),
      'time': nowMs,
    };
    final previous = _entries;
    final updated = [entry, ..._entries];
    // Keep the pending entry visible but block further taps until the write
    // completes, so the user never sees "saved" state for lost data.
    setState(() => _saving = true);

    final encoded = jsonEncode(updated);
    var persisted = false;
    try {
      // Save local (source of truth for offline)
      await PrefsCache.instance.setString('mood_entries', encoded);
      persisted = true;
      // Save Firestore (best-effort mirror)
      if (_uid != null) {
        try {
          await _db!.collection('mood').doc(_uid).set({
            'entries': encoded,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          if (kDebugMode) debugPrint('MoodTracker: $e');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('MoodTracker: $e');
    }

    if (!mounted) return;
    setState(() {
      _saving = false;
      if (persisted) {
        _entries = updated;
        _selectedMood = -1;
      } else {
        _entries = previous;
      }
    });
    if (persisted) {
      _noteCtrl.clear();
      _snack('Mood saved to your journal.');
    } else {
      showErrorSnackbar(context, 'Could not save mood. Please try again.');
    }
  }

  Future<void> _deleteEntry(int idx) async {
    _initFirebase();
    final updated = [..._entries]..removeAt(idx);
    setState(() => _entries = updated);
    final encoded = jsonEncode(updated);
    final prefs = PrefsCache.instance;
    await prefs.setString('mood_entries', encoded);
    if (_uid != null) {
      try {
        await _db!.collection('mood').doc(_uid).set({
          'entries': encoded,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) { if (kDebugMode) debugPrint('MoodTracker: $e'); }
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    showSuccessSnackbar(context, msg);
  }

  String _timeAgo(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.09,
        tint: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
            child: Column(children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(children: [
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
                  child: Icon(Icons.arrow_back_ios_new,
                      color: Colors.white.withValues(alpha: 0.60), size: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MOOD TRACKER',
                          style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5)),
                      Text('${_entries.length} entries synced to your timeline',
                          style: GoogleFonts.outfit(
                              color: Colors.greenAccent.withValues(alpha: 0.6),
                              fontSize: 11)),
                    ]),
              ),
              GestureDetector(
                onTap: _loadEntries,
                child: Icon(Icons.refresh_rounded,
                    color: Colors.white.withValues(alpha: 0.38), size: 20),
              ),
            ]),
          ),

          Padding(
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
                              'Mood snapshot',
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
                                  : 'You logged $_weeklyEntries entries in the last 7 days. Short notes help the pattern make sense later.',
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
                            Text(
                              _selectedMood < 0
                                  ? '🙂'
                                  : _moods[_selectedMood]['emoji'].toString(),
                              style: const TextStyle(fontSize: 30),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_entries.length}',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Entries',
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
                        value: '$_weeklyEntries',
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
              ],
            ),
          ),

          // Mood selector
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('How are you feeling?',
                  style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(_moods.length, (i) {
                  final sel = _selectedMood == i;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedMood = i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 50,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: sel
                            ? Color(_moods[i]['color'] as int)
                                .withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.04),
                        border: Border.all(
                          color: sel
                              ? Color(_moods[i]['color'] as int)
                              : Colors.white12,
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_moods[i]['emoji']?.toString() ?? '',
                                style: const TextStyle(fontSize: 22)),
                            const SizedBox(height: 2),
                            Text(_moods[i]['label']?.toString() ?? '',
                                style: GoogleFonts.outfit(
                                    color: sel
                                        ? Color(_moods[i]['color'] as int)
                                        : Colors.white.withValues(alpha: 0.38),
                                    fontSize: 8)),
                          ]),
                    ),
                  );
                }),
                ),
              ),
              const SizedBox(height: 10),
              // Note field
              TextField(
                controller: _noteCtrl,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                cursorColor: V2Theme.primaryColor,
                decoration: InputDecoration(
                  hintText: 'Add a note... (optional)',
                  hintStyle:
                      GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.30), fontSize: 12),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: V2Theme.primaryColor.withValues(alpha: 0.2)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                        color: V2Theme.primaryColor.withValues(alpha: 0.5)),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_selectedMood < 0 || _saving) ? null : _saveEntry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: V2Theme.primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white12,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text('Save Mood',
                          style: GoogleFonts.outfit(
                              fontSize: 14, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 16),

          // History
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: V2Theme.primaryColor))
                : _entries.isEmpty
                    ? const EmptyState(
                        icon: Icons.sentiment_satisfied_alt_outlined,
                        title: 'No moods tracked yet',
                        subtitle:
                            'Log your first mood entry and this screen will start building your emotional timeline.')
                    : FadeTransition(
                        opacity: _fadeCtrl,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: _entries.length,
                          itemBuilder: (ctx, i) {
                            final e = _entries[i];
                            return Dismissible(
                              key: ValueKey(e['id'] ?? '${e['time']}_$i'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 16),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color:
                                      Colors.redAccent.withValues(alpha: 0.15),
                                ),
                                child: const Icon(Icons.delete_outline_rounded,
                                    color: Colors.redAccent),
                              ),
                              onDismissed: (_) => _deleteEntry(i),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: Colors.white.withValues(alpha: 0.04),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.07)),
                                ),
                                child: Row(children: [
                                  Text(e['emoji']?.toString() ?? '😐',
                                      style: const TextStyle(fontSize: 28)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              e['label']?.toString() ??
                                                  'Unknown',
                                              style: GoogleFonts.outfit(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700)),
                                          if ((e['note']?.toString() ?? '')
                                              .isNotEmpty)
                                            Text(e['note'].toString(),
                                                style: GoogleFonts.outfit(
                                                    color: Colors.white.withValues(alpha: 0.54),
                                                    fontSize: 12),
                                                maxLines: 2,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                        ]),
                                  ),
                                  Text(_timeAgo(e['time'] as int),
                                      style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(alpha: 0.24), fontSize: 10)),
                                ]),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ])),
      ),
    );
  }
}




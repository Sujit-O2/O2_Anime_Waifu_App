// TODO(#304): Duplicate file — canonical is lib/screens/social/gratitude_journal_page.dart
// This copy in screens/utilities is deprecated; use the social version.
import 'dart:async' show unawaited;
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/core/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/prefs_cache.dart';
import 'package:anime_waifu/services/utilities_core/reminder_service.dart';

/// Gratitude Journal — Firestore: gratitude/{uid} → { entries, streak, longestStreak }
class GratitudeJournalPage extends StatefulWidget {
  const GratitudeJournalPage({super.key});
  @override
  State<GratitudeJournalPage> createState() => _GratitudeJournalPageState();
}

class _GratitudeJournalPageState extends State<GratitudeJournalPage>
    with SingleTickerProviderStateMixin {
  FirebaseFirestore? _db;
  FirebaseAuth? _auth;

  void _initFirebase() {
    if (Platform.isLinux) return;
    _db ??= FirebaseFirestore.instance;
    _auth ??= FirebaseAuth.instance;
  }
  List<Map<String, dynamic>> _entries = [];
  int _streak = 0;
  int _longestStreak = 0;
  bool _loading = true;
  bool _reminderEnabled = false;
  late AnimationController _fadeCtrl;
  String? get _uid => _auth?.currentUser?.uid;

  static const List<String> _gratitudePrompts = [
    'What made you smile today?',
    'Who helped you today?',
    'What simple pleasure did you enjoy?',
    'What challenge helped you grow?',
    'What are you looking forward to?',
    'What skill or ability are you grateful for?',
    'What beautiful thing did you notice today?',
    'What food or drink brought you joy?',
    'What memory made you happy?',
    'What technology made your life easier today?',
  ];

  @override
  void initState() {
    super.initState();
    _initFirebase();
    unawaited(AppDB.instance.recordUsage('gratitude_journal'));
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _load();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}_${now.month}_${now.day}';
  }

  bool _hasEntryToday() {
    final tk = _todayKey();
    return _entries.any((e) => e['dateKey'] == tk);
  }

  Future<void> _load() async {
    _initFirebase();
    setState(() => _loading = true);

    // Try Firestore first
    if (_uid != null) {
      try {
        final doc = await _db!.collection('gratitude').doc(_uid).get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            final raw = data['entries'] as String?;
            if (raw != null && raw.isNotEmpty) {
              _entries = (jsonDecode(raw) as List)
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              _streak = data['streak'] as int? ?? 0;
              _longestStreak = data['longestStreak'] as int? ?? 0;
              _reminderEnabled = ReminderService.instance.gratitudeEnabled;
    _recalcStreak();
              if (mounted) {
                setState(() => _loading = false);
                _fadeCtrl.forward();
                return;
              }
            }
          }
        }
      } catch (e) {
        if (kDebugMode) debugPrint('[Gratitude] Firestore load failed: $e');
      }
    }

    // Fallback to SharedPreferences
    final p = PrefsCache.instance;
    try {
      final raw = p.getString('gratitude_entries') ?? '[]';
      _entries = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[Gratitude] Prefs load failed: $e');
    }
    _streak = p.getInt('gratitude_streak') ?? 0;
    _longestStreak = p.getInt('gratitude_longest_streak') ?? 0;
    _recalcStreak();

    if (mounted) {
      setState(() => _loading = false);
      _fadeCtrl.forward();
    }
  }

  Future<void> _sync() async {
    _initFirebase();
    // Always save locally
    final encoded = jsonEncode(_entries);
    final p = PrefsCache.instance;
    await p.setString('gratitude_entries', encoded);
    await p.setInt('gratitude_streak', _streak);
    await p.setInt('gratitude_longest_streak', _longestStreak);

    // Sync to Firestore
    if (_uid != null) {
      try {
        await _db!.collection('gratitude').doc(_uid).set({
          'entries': encoded,
          'streak': _streak,
          'longestStreak': _longestStreak,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (kDebugMode) debugPrint('[Gratitude] Firestore sync failed: $e');
      }
    }
  }

  void _recalcStreak() {
    if (_entries.isEmpty) {
      _streak = 0;
      return;
    }
    final sorted = List<Map<String, dynamic>>.from(_entries)
      ..sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));

    int streak = 0;
    DateTime? expected = DateTime.now();
    final todayKey = _todayKey();

    if (sorted.isEmpty || sorted.first['dateKey'] != todayKey) {
      expected = DateTime.now().subtract(const Duration(days: 1));
    }

    for (final entry in sorted) {
      final entryKey = entry['dateKey'] as String? ?? '';
      if (expected == null) break;
      final expectedKey = '${expected.year}_${expected.month}_${expected.day}';
      if (entryKey == expectedKey) {
        streak++;
        expected = expected.subtract(const Duration(days: 1));
      } else if (entryKey == todayKey && streak == 0) {
        expected = expected.subtract(const Duration(days: 1));
        streak++;
      } else {
        break;
      }
    }
    _streak = streak;
    if (_streak > _longestStreak) _longestStreak = _streak;
  }

  void _addEntry() {
    final itemsCtrl = [
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
    ];
    String prompt = _gratitudePrompts[
        DateTime.now().millisecondsSinceEpoch % _gratitudePrompts.length];
    String mood = '😊';
    final moods = ['😊', '🥰', '✨', '🙏', '💪', '🌸', '☀️', '💜'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setBS) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          decoration: const BoxDecoration(
            color: Color(0xFF12101E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
            children: [
              Row(children: [
                IconButton(
                    icon: Icon(Icons.close, color: Colors.white.withValues(alpha: 0.38)),
                    onPressed: () => Navigator.pop(ctx)),
                Expanded(
                    child: Text('Gratitude Entry',
                        style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.54), fontSize: 13),
                        textAlign: TextAlign.center)),
                IconButton(
                  icon: const Icon(Icons.check_rounded, color: Colors.amberAccent),
                  onPressed: () {
                    final items = itemsCtrl
                        .map((c) => c.text.trim())
                        .where((t) => t.isNotEmpty)
                        .toList();
                    if (items.isEmpty) return;
                    HapticFeedback.mediumImpact();
                    setState(() {
                      _entries.insert(0, {
                        'items': items,
                        'mood': mood,
                        'prompt': prompt,
                        'time': DateTime.now().millisecondsSinceEpoch,
                        'dateKey': _todayKey(),
                      });
                      _recalcStreak();
                    });
                    _sync();
                    Navigator.pop(ctx);
                  },
                ),
              ]),
              // Prompt
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amberAccent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Text('💡 ', style: TextStyle(fontSize: 16)),
                      Expanded(
                        child: Text(prompt,
                            style: GoogleFonts.outfit(
                                color: Colors.amberAccent.withValues(alpha: 0.8),
                                fontSize: 12,
                                fontStyle: FontStyle.italic)),
                      ),
                      GestureDetector(
                        onTap: () {
                          setBS(() {
                            prompt = _gratitudePrompts[
                                (DateTime.now().millisecondsSinceEpoch +
                                        _gratitudePrompts.indexOf(prompt) +
                                        1) %
                                    _gratitudePrompts.length];
                          });
                        },
                        child: const Icon(Icons.refresh_rounded,
                            color: Colors.amberAccent, size: 16),
                      ),
                    ],
                  ),
                ),
              ),
              // Mood picker
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: moods
                      .map((m) => GestureDetector(
                            onTap: () => setBS(() => mood = m),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 36,
                              height: 36,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: mood == m
                                    ? Colors.amberAccent.withValues(alpha: 0.2)
                                    : Colors.white.withValues(alpha: 0.04),
                                border: Border.all(
                                    color: mood == m ? Colors.amberAccent : Colors.white12),
                              ),
                              child: Center(
                                  child: Text(m, style: const TextStyle(fontSize: 18))),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const Divider(color: Colors.white12, height: 16),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: itemsCtrl.length + 1,
                  itemBuilder: (ctx, i) {
                    if (i == itemsCtrl.length) {
                      return GestureDetector(
                        onTap: () => setBS(() => itemsCtrl.add(TextEditingController())),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                          child: Row(
                            children: [
                              Icon(Icons.add_circle_outline_rounded,
                                  color: Colors.amberAccent.withValues(alpha: 0.5), size: 18),
                              const SizedBox(width: 8),
                              Text('Add another',
                                  style: GoogleFonts.outfit(
                                      color: Colors.amberAccent.withValues(alpha: 0.5),
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text('✦',
                              style: TextStyle(
                                  color: Colors.amberAccent.withValues(alpha: 0.4),
                                  fontSize: 12)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: itemsCtrl[i],
                              style: GoogleFonts.outfit(color: Colors.white, fontSize: 14),
                              cursorColor: Colors.amberAccent,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'I\'m grateful for...',
                                hintStyle: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.24)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      for (final c in itemsCtrl) {
        c.dispose();
      }
    });
  }

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return FeaturePageV2(
        title: 'GRATITUDE JOURNAL',
        onBack: () => Navigator.pop(context),
        content: const Center(
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amberAccent)),
      );
    }

    return FeaturePageV2(
      title: 'GRATITUDE JOURNAL',
      subtitle: '${_entries.length} entries',
      onBack: () => Navigator.pop(context),
      actions: [
        GestureDetector(
          onTap: () async {
            _reminderEnabled = !_reminderEnabled;
            await ReminderService.instance.setGratitudeReminder(_reminderEnabled);
            setState(() {});
          },
          child: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: _reminderEnabled
                  ? Colors.amberAccent.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: _reminderEnabled
                      ? Colors.amberAccent.withValues(alpha: 0.4)
                      : Colors.white12),
            ),
            child: Icon(
              _reminderEnabled ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
              color: _reminderEnabled ? Colors.amberAccent : Colors.white.withValues(alpha: 0.38),
              size: 20,
            ),
          ),
        ),
        if (!_hasEntryToday())
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _addEntry,
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.amberAccent, size: 20),
              ),
            ),
          ),
      ],
      content: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
          children: [
            // Stats
            Row(
              children: [
                _statCard('🔥 Streak', '$_streak days', Colors.amberAccent),
                const SizedBox(width: 8),
                _statCard('🏆 Best', '$_longestStreak days', Colors.greenAccent),
                const SizedBox(width: 8),
                _statCard('📝 Total', '${_entries.length}', Colors.cyanAccent),
              ],
            ),
            const SizedBox(height: 16),
            // Today prompt
            if (!_hasEntryToday()) ...[
              GestureDetector(
                onTap: _addEntry,
                child: GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
                    children: [
                      const Text('☀️', style: TextStyle(fontSize: 32)),
                      const SizedBox(height: 8),
                      Text('What are you grateful for today?',
                          style: GoogleFonts.outfit(
                              color: Colors.amberAccent,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Tap to write your daily gratitude',
                          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.24), fontSize: 11)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Entries
            if (_entries.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Column(
                    children: [
                      const Text('🙏', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      Text('No entries yet',
                          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.38))),
                      const SizedBox(height: 8),
                      Text('Start your gratitude practice today',
                          style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.24), fontSize: 12)),
                    ],
                  ),
                ),
              )
            else
              FadeTransition(
                opacity: _fadeCtrl,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _entries.length,
                  itemBuilder: (ctx, i) {
                    final e = _entries[i];
                    final items = (e['items'] as List?)?.cast<String>() ?? [];
                    return Dismissible(
                      key: ValueKey(e['time']),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.redAccent.withValues(alpha: 0.12)),
                        child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                      ),
                      onDismissed: (_) {
                        setState(() => _entries.removeAt(i));
                        _recalcStreak();
                        _sync();
                      },
                      child: AnimatedEntry(
                        index: i.clamp(0, 8),
                        child: GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text(e['mood']?.toString() ?? '😊',
                                    style: const TextStyle(fontSize: 20)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_date(e['time'] as int),
                                      style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(alpha: 0.54), fontSize: 11)),
                                ),
                                Text(e['dateKey']?.toString() == _todayKey() ? 'Today' : '',
                                    style: GoogleFonts.outfit(
                                        color: Colors.amberAccent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600)),
                              ]),
                              if (e['prompt'] != null) ...[
                                const SizedBox(height: 4),
                                Text('💡 ${e['prompt']}',
                                    style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(alpha: 0.24),
                                        fontSize: 10,
                                        fontStyle: FontStyle.italic)),
                              ],
                              const SizedBox(height: 8),
                              ...items.map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('✦ ',
                                            style: TextStyle(
                                                color: Colors.amberAccent.withValues(alpha: 0.4),
                                                fontSize: 10)),
                                        Expanded(
                                          child: Text(item,
                                              style: GoogleFonts.outfit(
                                                  color: Colors.white.withValues(alpha: 0.7),
                                                  fontSize: 13,
                                                  height: 1.4)),
                                        ),
                                      ],
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Expanded(
      child: GlassCard(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                    color: color, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.38), fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

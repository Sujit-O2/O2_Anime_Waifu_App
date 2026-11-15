import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/async/safe_async.dart';

class ZeroTwoDiaryPage extends StatefulWidget {
  const ZeroTwoDiaryPage({super.key});
  @override
  State<ZeroTwoDiaryPage> createState() => _ZeroTwoDiaryPageState();
}

class _DiaryEntry {
  final String date, content;
  _DiaryEntry({required this.date, required this.content});
}

class _ZeroTwoDiaryPageState extends State<ZeroTwoDiaryPage> {
  static const String _dailyUnlockKey = 'zt_diary_unlocked_date_v1';

  List<_DiaryEntry> _entries = [];
  bool _loading = true;
  bool _generating = false;
  bool _unlockedToday = false;
  String? _error;

  bool get _tierUnlocked => AffectionService.instance.level >= 3;
  String get _unlockStorageKey =>
      '$_dailyUnlockKey:${FirebaseAuth.instance.currentUser?.uid ?? 'local'}';

  @override
  void initState() {
    super.initState();
    AffectionService.instance.addListener(_onAffectionChanged);
    unawaited(AppDB.instance.recordUsage('zero_two_diary'));
    _load();
  }

  @override
  void dispose() {
    AffectionService.instance.removeListener(_onAffectionChanged);
    super.dispose();
  }

  void _onAffectionChanged() {
    if (mounted) setState(() {});
  }

  String _todayKey() {
    final today = DateTime.now();
    return '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await _loadLocal();
    } else {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('zt_diary')
            .doc(user.uid)
            .collection('entries')
            .orderBy('date', descending: true)
            .limit(30)
            .get();
        if (mounted) {
          setState(() {
            _entries = snap.docs
                .map(
                  (d) => _DiaryEntry(
                    date: d['date']?.toString() ?? '',
                    content: d['content']?.toString() ?? '',
                  ),
                )
                .toList();
          });
        }
      } catch (e, st) {
        AppLogger.error('Auto', 'Error in zero_two_diary_page.dart', e, st);
        if (kDebugMode) {
          AppLogger.debug(
            'Auto',
            '[ZTDiary] Firebase load failed, trying local: $e',
          );
        }
        await _loadLocal();
      }
    }
    final unlockedDate = PrefsCache.instance.getString(_unlockStorageKey);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _unlockedToday = _tierUnlocked && unlockedDate == _todayKey();
    });
    if (_unlockedToday) await _generateTodayIfNeeded();
  }

  /// Load diary entries from SharedPreferences (works without Firebase)
  Future<void> _loadLocal() async {
    try {
      final prefs = PrefsCache.instance;
      final raw = prefs.getStringList('zt_diary_entries') ?? [];
      if (mounted) {
        setState(() {
          _entries = raw.map((s) {
            final parts = s.split('|||');
            return _DiaryEntry(
              date: parts.isNotEmpty ? parts[0] : '',
              content: parts.length > 1 ? parts[1] : '',
            );
          }).toList();
          _loading = false;
        });
      }
    } catch (e, st) {
      AppLogger.error('Auto', 'Error in zero_two_diary_page.dart', e, st);
      if (kDebugMode)
        AppLogger.debug('Auto', '[ZTDiary] _loadLocal failed: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Save a diary entry locally via SharedPreferences
  Future<void> _saveLocal(String date, String content) async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList('zt_diary_entries') ?? [];
    raw.removeWhere((s) => s.startsWith('$date|||'));
    raw.insert(0, '$date|||$content');
    await prefs.setStringList('zt_diary_entries', raw);
  }

  Future<void> _generateTodayIfNeeded() async {
    if (!_tierUnlocked || !_unlockedToday) return;
    final today = DateTime.now();
    final todayStr = _todayKey();
    if (_entries.isNotEmpty && _entries.first.date == todayStr) return;

    if (mounted) setState(() => _generating = true);
    try {
      final aff = AffectionService.instance;
      const systemPrompt =
          'You are Zero Two from DARLING in the FRANXX. You are writing in your personal diary. '
          'Write naturally in first person as Zero Two. Keep it sweet, vivid, personal. '
          'Use emojis occasionally. Do NOT include any Action tags or special formatting.';
      final prompt =
          'Write today\'s diary entry (${today.day} ${_monthName(today.month)} ${today.year}) '
          'about your day with your ${WaifuProfiles.currentPetName}. You are at ${aff.levelName} level (${aff.points} affection). '
          '3-4 sentences. Start with "Dear Diary,"';

      final reply = await ApiService().sendConversation([
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': prompt},
      ]);

      if (reply.isEmpty ||
          reply == 'No response' ||
          reply.contains('Action:')) {
        throw Exception('Invalid diary response from AI');
      }

      // Save to Firebase if signed in
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('zt_diary')
              .doc(user.uid)
              .collection('entries')
              .doc(todayStr)
              .set({
                'date': todayStr,
                'content': reply,
                'createdAt': FieldValue.serverTimestamp(),
              });
        } catch (fbErr, st) {
          AppLogger.error(
            'Auto',
            'Error in zero_two_diary_page.dart',
            fbErr,
            st,
          );
          if (kDebugMode)
            AppLogger.debug(
              'Auto',
              'Firebase diary save failed (permission/network): $fbErr',
            );
          // We ignore this and let it save locally
        }
      }

      // Always save locally too
      await _saveLocal(todayStr, reply);

      if (mounted) {
        setState(() {
          _entries.insert(0, _DiaryEntry(date: todayStr, content: reply));
          _generating = false;
        });
      }
      safeUnawaited(
        () => AffectionService.instance.addPoints(3),
        context: 'zero_two_diary_page.addPoints',
      );
    } catch (e, st) {
      AppLogger.error('Auto', 'Error in zero_two_diary_page.dart', e, st);
      if (kDebugMode) AppLogger.debug('Auto', 'ZT Diary generation failed: $e');
      if (mounted) {
        setState(() {
          _generating = false;
          _error = 'Could not generate diary entry: $e';
        });
      }
    }
  }

  Future<void> _manualGenerate() async {
    if (_generating || !_tierUnlocked || !_unlockedToday) return;
    await _generateTodayIfNeeded();
  }

  Future<void> _unlockToday() async {
    if (!_tierUnlocked || _unlockedToday || _generating) return;
    await PrefsCache.instance.setString(_unlockStorageKey, _todayKey());
    if (!mounted) return;
    setState(() {
      _unlockedToday = true;
      _error = null;
    });
    await _generateTodayIfNeeded();
    if (!mounted) return;
    final hasTodayEntry = _entries.any((entry) => entry.date == _todayKey());
    if (!hasTodayEntry) {
      await PrefsCache.instance.remove(_unlockStorageKey);
      if (!mounted) return;
      setState(() => _unlockedToday = false);
    }
  }

  String _monthName(int m) => [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][m - 1];

  String _formatDate(String d) {
    final parts = d.split('-');
    if (parts.length < 3) return d;
    return '${_monthName(int.parse(parts[1]))} ${parts[2]}, ${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'ZERO TWO\'S DIARY',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: tokens.glowColor),
            tooltip: 'Unlock today\'s entry',
            onPressed: _generating || !_tierUnlocked || _unlockedToday
                ? null
                : _unlockToday,
          ),
        ],
      ),
      body: WaifuBackground(
        opacity: 0.08,
        tint: const Color(0xFF0A0814),
        child: _loading
            ? Center(child: CircularProgressIndicator(color: tokens.glowColor))
            : !_tierUnlocked
            ? _buildTierLockedState()
            : !_unlockedToday
            ? _buildDailyLockedState()
            : _error != null
            ? _buildErrorState()
            : _entries.isEmpty && !_generating
            ? _buildEmptyState()
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: _generating ? _entries.length + 1 : _entries.length,
                itemBuilder: (ctx, i) {
                  if (_generating && i == 0) {
                    return _buildGeneratingCard();
                  }
                  final entry = _entries[_generating ? i - 1 : i];
                  final isToday = i == (_generating ? 1 : 0);
                  return _buildEntryCard(entry, isToday);
                },
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📓', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            'No diary entries yet~',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Zero Two is writing her first entry…',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          if (_generating)
            CircularProgressIndicator(color: tokens.glowColor)
          else
            ElevatedButton.icon(
              onPressed: _manualGenerate,
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
              label: Text(
                'Write Today\'s Entry',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.glowColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTierLockedState() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 56, color: tokens.glowColor),
            const SizedBox(height: 16),
            Text(
              'A private diary for close companions',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Reach affection level 3 to unlock Zero Two’s daily diary.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Text(
              '${AffectionService.instance.points} / 200 affection',
              style: GoogleFonts.outfit(color: tokens.glowColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyLockedState() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📓', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'Today’s entry is waiting',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Unlock one entry today to read what Zero Two wrote about your day.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(color: Colors.white70),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                'The entry could not be created. Check your connection and try again.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.redAccent),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _generating ? null : _unlockToday,
              icon: _generating
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_open_rounded),
              label: Text(_generating ? 'Writing…' : 'Unlock today’s entry'),
              style: FilledButton.styleFrom(backgroundColor: tokens.glowColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('💕', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratingCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: tokens.glowColor.withValues(alpha: 0.07),
        border: Border.all(color: tokens.glowColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Zero Two is writing today\'s entry… 🌸',
            style: GoogleFonts.outfit(
              color: tokens.glowColor,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation(tokens.glowColor),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(_DiaryEntry entry, bool isToday) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: isToday
            ? const LinearGradient(
                colors: [Color(0xFF2D0B3E), Color(0xFF0A1A2E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isToday
            ? Colors.transparent
            : Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: isToday
              ? tokens.glowColor.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isToday ? '🌸 Today' : '📅',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 8),
              Text(
                _formatDate(entry.date),
                style: GoogleFonts.outfit(
                  color: isToday
                      ? tokens.glowColor
                      : Colors.white.withValues(alpha: 0.54),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (isToday) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: tokens.glowColor.withValues(alpha: 0.2),
                  ),
                  child: Text(
                    'NEW',
                    style: GoogleFonts.outfit(
                      color: tokens.glowColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            entry.content,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 14,
              height: 1.7,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart' show PremiumEmptyState;
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/config/app_themes.dart';

class CheckinStreakPage extends StatefulWidget {
  const CheckinStreakPage({super.key});
  @override
  State<CheckinStreakPage> createState() => _CheckinStreakPageState();
}

class _CheckinStreakPageState extends State<CheckinStreakPage> {
  /// Firestore cannot hold an unbounded history in one document.
  static const int _maxHistoryEntries = 400;

  bool _loading = true;
  bool _signedIn = true;
  bool _checkedInToday = false;
  int _currentStreak = 0;
  int _longestStreak = 0;
  int _totalCheckins = 0;
  List<DateTime> _checkinHistory = [];
  bool _checking = false;

  String get _commentaryMood {
    if (_checkedInToday || _currentStreak >= 7) {
      return 'achievement';
    }
    if (_currentStreak > 0) {
      return 'motivated';
    }
    return 'neutral';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  User? get _user {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'CheckIn auth unavailable: $e');
      return null;
    }
  }

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static List<DateTime> _parseHistory(Object? raw) {
    if (raw is! List) return const <DateTime>[];
    final parsed = <DateTime>[];
    for (final entry in raw) {
      if (entry is String) {
        final date = DateTime.tryParse(entry);
        if (date != null) parsed.add(_dayOf(date));
      } else if (entry is Timestamp) {
        parsed.add(_dayOf(entry.toDate()));
      }
    }
    return parsed;
  }

  Future<void> _load() async {
    final user = _user;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _signedIn = false;
        _loading = false;
      });
      return;
    }

    var history = const <DateTime>[];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('checkins')
          .doc(user.uid)
          .get();
      if (snap.exists) {
        history = _parseHistory(snap.data()?['history']);
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', 'CheckIn load error: $e');
    }

    final today = _dayOf(DateTime.now());
    final derived = StreakService.deriveFromDates(history, now: today);
    if (!mounted) return;
    setState(() {
      _checkinHistory = history;
      _checkedInToday = history.any((d) => _sameDay(d, today));
      _currentStreak = derived.current;
      _longestStreak = derived.longest;
      _totalCheckins = derived.total;
      _loading = false;
    });
  }

  Future<void> _checkIn() async {
    final user = _user;
    if (user == null) {
      _snack('Sign in to check in.');
      return;
    }
    if (_checking) return;
    setState(() => _checking = true);
    final previousStreak = _currentStreak;
    try {
      final today = _dayOf(DateTime.now());
      final history = <DateTime>[..._checkinHistory, today]
        ..sort((a, b) => a.compareTo(b));
      final trimmed = history.length > _maxHistoryEntries
          ? history.sublist(history.length - _maxHistoryEntries)
          : history;

      // The streak is always re-derived from the history, so a skipped day
      // resets it instead of letting the counter grow forever.
      final derived = StreakService.deriveFromDates(trimmed, now: today);

      await FirebaseFirestore.instance
          .collection('checkins')
          .doc(user.uid)
          .set({
            'history': trimmed.map((d) => d.toIso8601String()).toList(),
            'currentStreak': derived.current,
            'longestStreak': derived.longest,
            'lastCheckin': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      final bonus = derived.current >= 30
          ? 20
          : derived.current >= 7
          ? 10
          : 5;
      await AffectionService.instance.addPoints(bonus);

      if (!mounted) return;
      setState(() {
        _checkedInToday = true;
        _checkinHistory = trimmed;
        _currentStreak = derived.current;
        _longestStreak = derived.longest;
        _totalCheckins = derived.total;
      });

      final restarted = derived.current == 1 && previousStreak > 1;
      unawaited(
        showDialog(
          context: context,
          builder: (dialogContext) {
            final tokens = Theme.of(
              dialogContext,
            ).extension<AppDesignTokens>()!;
            return AlertDialog(
              backgroundColor: Theme.of(
                context,
              ).scaffoldBackgroundColor.withValues(alpha: 0.95),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    /* TODO(i18n) */ '🎉',
                    style: TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    /* TODO(i18n) */ 'Check-in Complete!',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    /* TODO(i18n) */ '${derived.current} day streak! +$bonus XP 💕',
                    style: GoogleFonts.outfit(
                      color: tokens.glowColor,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (restarted) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Fresh slate — every streak starts on day one ✨',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    /* TODO(i18n) */ '"Good morning ${WaifuProfiles.currentPetName}~ I\'ve been waiting for you!" 🌸',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.54),
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tokens.glowColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      /* TODO(i18n) */ 'Thanks! 💕',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    } catch (e) {
      _snack(
        'Check-in failed: ${e.toString().length > 80 ? e.toString().substring(0, 80) : e}',
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _snack(String msg) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: tokens.glowColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return FeaturePageV2(
      title: 'DAILY CHECK-IN',
      onBack: () => Navigator.pop(context),
      content: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.glowColor))
          : !_signedIn
          ? const PremiumEmptyState(
              icon: Icons.person_outline_rounded,
              title: 'Sign in to check in',
              subtitle:
                  'Your streak history lives in your account, so it follows '
                  'you between devices.',
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: tokens.glowColor,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    // Fire icon + streak
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.orangeAccent.withValues(alpha: 0.1),
                            border: Border.all(
                              color: Colors.orangeAccent.withValues(alpha: 0.4),
                              width: 2,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              /* TODO(i18n) */ '🔥',
                              style: TextStyle(fontSize: 44),
                            ),
                            Text(
                              /* TODO(i18n) */ '$_currentStreak',
                              style: GoogleFonts.outfit(
                                color: Colors.orangeAccent,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      /* TODO(i18n) */ 'Day Streak',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.54),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Stats row
                    AnimatedEntry(
                      index: 1,
                      child: Row(
                        children: [
                          Expanded(
                            child: _stat(
                              'Best Streak',
                              '$_longestStreak days',
                              Colors.amberAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _stat(
                              'Total Check-ins',
                              '$_totalCheckins',
                              Colors.cyanAccent,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _stat(
                              'XP Bonus',
                              _currentStreak >= 30
                                  ? '20/day'
                                  : _currentStreak >= 7
                                  ? '10/day'
                                  : '5/day',
                              Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    AnimatedEntry(
                      index: 2,
                      child: WaifuCommentary(mood: _commentaryMood),
                    ),
                    const SizedBox(height: 28),

                    // Streak milestones
                    AnimatedEntry(index: 3, child: _milestonesWidget()),
                    const SizedBox(height: 28),

                    // Check-in button
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _checkedInToday || _checking
                            ? null
                            : _checkIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _checkedInToday
                              ? Colors.white12
                              : tokens.glowColor,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white.withValues(
                            alpha: 0.38,
                          ),
                          disabledBackgroundColor: Colors.white12,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: _checking
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              )
                            : Text(
                                _checkedInToday
                                    ? '✅ Already Checked In Today!'
                                    : '💖 Check In Now!',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),

                    if (_checkedInToday) ...[
                      const SizedBox(height: 12),
                      Text(
                        /* TODO(i18n) */ '"Come back tomorrow, ${WaifuProfiles.currentPetName}~ I\'ll be waiting! 🌸"',
                        style: GoogleFonts.outfit(
                          color: tokens.glowColor.withValues(alpha: 0.7),
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _stat(String label, String val, Color color) => GlassCard(
    margin: EdgeInsets.zero,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          val,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.38),
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  Widget _milestonesWidget() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final milestones = [3, 7, 14, 30, 60, 100];
    return GlassCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            /* TODO(i18n) */ 'STREAK MILESTONES',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 11,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: milestones.map((m) {
              final reached = _currentStreak >= m;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached
                          ? tokens.glowColor.withValues(alpha: 0.3)
                          : Colors.white12,
                      border: Border.all(
                        color: reached
                            ? tokens.glowColor
                            : Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Center(
                      child: reached
                          ? const Icon(
                              Icons.local_fire_department,
                              color: Colors.orangeAccent,
                              size: 20,
                            )
                          : Text(
                              /* TODO(i18n) */ '$m',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    /* TODO(i18n) */ '$m d',
                    style: GoogleFonts.outfit(
                      color: reached
                          ? tokens.glowColor
                          : Colors.white.withValues(alpha: 0.24),
                      fontSize: 9,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

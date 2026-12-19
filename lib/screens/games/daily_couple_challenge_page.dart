import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/config/app_themes.dart';

class DailyCoupleChallengePage extends StatefulWidget {
  const DailyCoupleChallengePage({super.key});
  @override
  State<DailyCoupleChallengePage> createState() =>
      _DailyCoupleChallengePageState();
}

class _DailyCoupleChallengePageState extends State<DailyCoupleChallengePage>
    with SingleTickerProviderStateMixin {
  static const List<Map<String, String>> _challenges = [
    {
      'title': 'Draw each other',
      'desc': 'Sketch a portrait of your companion in 5 minutes.',
    },
    {
      'title': 'Photo challenge',
      'desc': 'Take a photo of something that reminds you of her.',
    },
    {'title': 'Love song', 'desc': 'Hum a song that fits your mood today.'},
    {'title': 'Love haiku', 'desc': 'Write a 5-7-5 haiku about you two.'},
    {
      'title': 'Gratitude list',
      'desc': 'Write five things you appreciate about her.',
    },
    {
      'title': 'Nature walk',
      'desc': 'Go for a 10 minute walk and take a photo.',
    },
    {'title': 'Secret message', 'desc': 'Write a short love note and save it.'},
    {
      'title': 'Role swap',
      'desc': 'Pretend to be your companion for 10 minutes.',
    },
    {'title': 'Workout together', 'desc': 'Do 20 push-ups and log it.'},
    {'title': 'Meditate', 'desc': 'Sit in silence for 5 minutes.'},
  ];

  late Map<String, String> _todayChallenge;
  bool _completed = false;
  int _streak = 0;
  late AnimationController _bounceCtrl;

  /// Local mirror of the streak so the screen still works while signed out.
  static const String _lastCompletedKey = 'couple_challenge_last_completed_v1';
  static const String _streakKey = 'couple_challenge_streak_v1';

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('daily_couple'));
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    final idx = DateTime.now().dayOfYear % _challenges.length;
    _todayChallenge = _challenges[idx];
    unawaited(_loadStatus());
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  /// `null` when Firebase is unavailable or nobody is signed in.
  String? get _uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'CoupleChallenge auth unavailable: $e');
      return null;
    }
  }

  static String get _todayIso =>
      DateTime.now().toIso8601String().substring(0, 10);

  Future<void> _loadStatus() async {
    final prefs = PrefsCache.instance;
    final lastDate = prefs.getString(_lastCompletedKey);
    var completed = lastDate == _todayIso;
    var streak = prefs.getInt(_streakKey) ?? 0;

    final uid = _uid;
    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('coupleChallenge')
            .doc('status')
            .get();
        if (snap.exists) {
          final cloudDate = snap['lastCompleted'] as String?;
          final cloudStreak = (snap['streak'] as int?) ?? 0;
          if (cloudStreak > streak) streak = cloudStreak;
          if (cloudDate == _todayIso) completed = true;
        }
      } catch (e, st) {
        if (kDebugMode) AppLogger.error('Auto', '', e, st);
      }
    }

    if (!mounted) return;
    setState(() {
      _completed = completed;
      _streak = streak;
    });
  }

  Future<void> _markComplete() async {
    if (_completed) return;
    unawaited(HapticFeedback.heavyImpact());
    _bounceCtrl.forward(from: 0);
    final prefs = PrefsCache.instance;
    final yesterday = DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);
    final newStreak = prefs.getString(_lastCompletedKey) == yesterday
        ? _streak + 1
        : 1;

    await prefs.setString(_lastCompletedKey, _todayIso);
    await prefs.setInt(_streakKey, newStreak);

    final uid = _uid;
    var synced = false;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('coupleChallenge')
            .doc('status')
            .set({
              'lastCompleted': _todayIso,
              'streak': newStreak,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        synced = true;
      } catch (e, st) {
        if (kDebugMode) AppLogger.error('Auto', '', e, st);
      }
    }

    if (!mounted) return;
    setState(() {
      _completed = true;
      _streak = newStreak;
    });
    if (mounted) {
      showSuccessSnackbar(
        context,
        synced
            ? 'Daily couple challenge completed.'
            : 'Daily couple challenge completed — sign in to keep it on all '
                  'your devices.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDarkOf(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF120C1D),
              V2Theme.surfaceDarkOf(context),
              Color(0xFF1B1430),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white.withValues(alpha: 0.54),
                        size: 20,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    Text(
                      'Daily Couple Challenge',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$_streak d',
                        style: GoogleFonts.outfit(
                          color: Colors.orange,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GlassCard(
                  margin: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        "Today's challenge",
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.54),
                          fontSize: 12,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _todayChallenge['title']!,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _todayChallenge['desc']!,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: StatCard(
                        title: 'Streak',
                        value: '$_streak days',
                        icon: Icons.local_fire_department_rounded,
                        color: Colors.orangeAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: StatCard(
                        title: 'Status',
                        value: _completed ? 'Done' : 'Open',
                        icon: _completed
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        color: _completed
                            ? Colors.greenAccent
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: WaifuCommentary(mood: 'motivated'),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: AnimatedBuilder(
                  animation: _bounceCtrl,
                  builder: (_, child) {
                    final scale = _completed
                        ? 1.0 + 0.05 * (1.0 - _bounceCtrl.value)
                        : 1.0;
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: GlassCard(
                    margin: EdgeInsets.zero,
                    glow: _completed,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 54,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _todayChallenge['title']!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _todayChallenge['desc']!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        if (_completed) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Completed today',
                              style: GoogleFonts.outfit(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (!_completed)
                GestureDetector(
                  onTap: _markComplete,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: context.appTokens.heroGradient.colors,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.4),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Text(
                        'I did it',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Text(
                    'Come back tomorrow for a new challenge.',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

extension _DateExt on DateTime {
  int get dayOfYear {
    final start = DateTime(year, 1, 1);
    return difference(start).inDays;
  }
}

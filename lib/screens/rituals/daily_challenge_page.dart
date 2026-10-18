import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';

import 'package:anime_waifu/config/app_themes.dart';

/// Daily Challenge from Zero Two — a playful task each morning with affection reward.
class DailyChallengePage extends StatefulWidget {
  const DailyChallengePage({super.key});

  @override
  State<DailyChallengePage> createState() => _DailyChallengePageState();
}

class _DailyChallengePageState extends State<DailyChallengePage>
    with SingleTickerProviderStateMixin {
  static const _challenges = [
    _Challenge(
      '📸 Selfie Challenge',
      'Take a photo and say "Zero Two would approve~"',
      10,
      'Photo',
    ),
    _Challenge(
      '💌 Write a Note',
      'Write one kind thing about yourself today',
      8,
      'Journal',
    ),
    _Challenge(
      '🎵 Music Mood',
      'Listen to 3 songs and pick your favorite for Zero Two',
      6,
      'Music',
    ),
    _Challenge(
      '🌸 Grateful Moment',
      'Name 3 things you\'re grateful for right now',
      7,
      'Mindful',
    ),
    _Challenge(
      '💪 10 Push-Ups',
      'Zero Two dares you to do 10 push-ups right now!',
      12,
      'Fitness',
    ),
    _Challenge(
      '🎨 Doodle Time',
      'Draw something — anything. Even a stick figure counts!',
      8,
      'Art',
    ),
    _Challenge(
      '💬 Open Up',
      'Tell Zero Two something you\'ve never told anyone',
      15,
      'Sharing',
    ),
    _Challenge(
      '🌙 Evening Reflection',
      'Write what made you smile today',
      8,
      'Mindful',
    ),
    _Challenge(
      '🎯 Goal Setter',
      'Set one small goal for tomorrow morning',
      7,
      'Planning',
    ),
    _Challenge(
      '💝 Compliment Someone',
      'Give a genuine compliment to someone today',
      10,
      'Social',
    ),
    _Challenge(
      '🍳 Home Cook',
      'Cook or prepare something — even instant ramen counts!',
      9,
      'Food',
    ),
    _Challenge(
      '📚 Read Something',
      'Read at least one page of anything today',
      6,
      'Learning',
    ),
    _Challenge(
      '🌿 Go Outside',
      'Step outside for at least 5 minutes of fresh air',
      8,
      'Health',
    ),
    _Challenge(
      '🎭 Voice Message',
      'Send Zero Two a voice message describing your day',
      10,
      'Chat',
    ),
    _Challenge(
      '💫 Surprise Zero Two',
      'Use "draw me" to create a surprise image for her!',
      12,
      'Creative',
    ),
  ];

  _Challenge? _todayChallenge;
  bool _completed = false;
  bool _completing = false;
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('daily_challenge'));
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    unawaited(_loadChallenge());
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  String get _challengeIndexKey =>
      'challenge_${DateTime.now().year}_${DateTime.now().dayOfYear}';

  String get _completionKey => '${_challengeIndexKey}_done';

  Future<void> _loadChallenge() async {
    final prefs = PrefsCache.instance;
    final key = _challengeIndexKey;
    final savedIndex = prefs.getInt(key);
    final isDone = prefs.getBool(_completionKey) ?? false;

    final idx = savedIndex ?? (DateTime.now().dayOfYear % _challenges.length);
    if (savedIndex == null) await prefs.setInt(key, idx);
    if (!mounted) return;
    setState(() {
      _todayChallenge = _challenges[idx];
      _completed = isDone;
    });
  }

  Future<void> _completeChallenge() async {
    final challenge = _todayChallenge;
    if (challenge == null || _completing) return;
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final prefs = PrefsCache.instance;
    final now = DateTime.now();

    setState(() => _completing = true);
    int granted = 0;
    try {
      await prefs.setBool(_completionKey, true);
      if (!DailyChallengeLedger.alreadyGranted(prefs, now)) {
        // Recorded before the grant, so a retry can never pay it out twice.
        await DailyChallengeLedger.markGranted(prefs, now);
        final before = AffectionService.instance.points;
        await AffectionService.instance.addPoints(challenge.xpReward);
        granted = AffectionService.instance.points - before;
      }
      if (!mounted) return;
      setState(() => _completed = true);

      final balance = AffectionService.instance.points;
      unawaited(
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🎉', style: TextStyle(fontSize: 60)),
                const SizedBox(height: 12),
                Text(
                  'Challenge Complete!',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  granted > 0
                      ? 'Zero Two is cheering for you~\n+$granted affection earned! 💕'
                      : "Today's affection for this challenge was already "
                            'claimed, so nothing was added. Come back tomorrow~ 💕',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Affection balance: $balance',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.glowColor,
                ),
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(
                  'Yay! 💕',
                  style: GoogleFonts.outfit(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final challenge = _todayChallenge;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white.withValues(alpha: 0.54),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Daily Challenge',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: challenge == null
            ? Center(child: CircularProgressIndicator(color: tokens.glowColor))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Zero Two speaking
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: tokens.glowColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: tokens.glowColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('💕', style: TextStyle(fontSize: 28)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Today\'s mission, Darling~ Complete it and I\'ll give you something special…',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Challenge card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        colors: _completed
                            ? [
                                Colors.green.shade900,
                                Theme.of(context).scaffoldBackgroundColor,
                              ]
                            : [
                                Theme.of(context).scaffoldBackgroundColor,
                                Theme.of(context).scaffoldBackgroundColor,
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                challenge.category,
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '+${challenge.xpReward} XP 💖',
                              style: GoogleFonts.outfit(
                                color: tokens.glowColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          challenge.title,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          challenge.description,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (_completed)
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Colors.greenAccent,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Completed! Zero Two is so happy~ 💕',
                                style: GoogleFonts.outfit(
                                  color: Colors.greenAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        else
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: tokens.glowColor,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _completing
                                  ? null
                                  : _completeChallenge,
                              child: Text(
                                _completing ? 'Saving…' : 'Mark as Complete ✓',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'New challenge every day at midnight~ ✨',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.30),
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Challenge {
  final String title;
  final String description;
  final int xpReward;
  final String category;
  const _Challenge(this.title, this.description, this.xpReward, this.category);
}

/// Persisted last-granted day for the daily challenge reward.
///
/// The affection bonus is granted at most once per day, so a rebuild, a retry
/// or a double tap can never pay it out twice.
class DailyChallengeLedger {
  DailyChallengeLedger._();

  static const String lastGrantedKey = 'daily_challenge_granted_v1';

  static bool alreadyGranted(SharedPreferences prefs, DateTime now) =>
      prefs.getString(lastGrantedKey) == StreakService.isoDate(now);

  static Future<bool> markGranted(SharedPreferences prefs, DateTime now) =>
      prefs.setString(lastGrantedKey, StreakService.isoDate(now));
}

extension _DateExt on DateTime {
  int get dayOfYear {
    return DateTime(year, month, day).difference(DateTime(year, 1, 1)).inDays +
        1;
  }
}

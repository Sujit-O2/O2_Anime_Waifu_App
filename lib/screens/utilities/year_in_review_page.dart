import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/config/app_themes.dart';

class YearInReviewPage extends StatefulWidget {
  const YearInReviewPage({super.key});
  @override
  State<YearInReviewPage> createState() => _YearInReviewPageState();
}

class _YearInReviewPageState extends State<YearInReviewPage> {
  bool _loading = true;
  int _totalMessages = 0;
  int _totalXP = 0;
  int _currentStreak = 0;
  int _achievementsUnlocked = 0;
  String _levelName = '';
  DateTime? _anniversaryDate;
  int _daysTogether = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final aff = AffectionService.instance;
    _totalXP = aff.points;
    _currentStreak = aff.streakDays;
    _levelName = aff.levelName;

    try {
      final year = DateTime.now().year;
      final start = DateTime(year, 1, 1);
      // FIX: `chats/{uid}/messages` subcollection never written — real history is `chats/{uid}` doc `messages` array `lib/services/database_storage/firestore_service.dart:153`
      final hist = await FirestoreService().loadChatHistory().timeout(
        const Duration(seconds: 3),
      );
      if (hist.isNotEmpty) {
        _totalMessages = hist
            .where(
              (m) =>
                  m.timestamp.isAfter(start) ||
                  m.timestamp.isAtSameMomentAs(start),
            )
            .length;
        if (_totalMessages == 0) _totalMessages = hist.length;
      } else {
        _totalMessages = 0;
      }
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[YearInReview] hist load failed: $e');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        if (!mounted) return;
        final achSnap = await FirebaseFirestore.instance
            .collection('achievements')
            .doc(user.uid)
            .get();
        if (achSnap.exists) {
          final unlocked = (achSnap.data()?['unlocked'] as List?)?.length ?? 0;
          _achievementsUnlocked = unlocked;
        }
        if (!mounted) return;
        final profile = await FirebaseFirestore.instance
            .collection('profiles')
            .doc(user.uid)
            .get();
        if (profile.exists && profile.data()?['anniversaryDate'] != null) {
          _anniversaryDate = DateTime.tryParse(
            profile['anniversaryDate']?.toString() ?? '',
          );
          if (_anniversaryDate != null)
            _daysTogether = DateTime.now().difference(_anniversaryDate!).inDays;
        }
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[YearInReview] Load failed: $e');
      }
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final year = DateTime.now().year;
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
          '$year IN REVIEW',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.glowColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Hero card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF2D0B3E),
                          Color(0xFF0A1A3E),
                          Color(0xFF0A0A16),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: tokens.glowColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🌸', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          'Your $year with Zero Two',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 13,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'What a journey, Darling~',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Stats grid
                  _bigStat(
                    '💬',
                    '$_totalMessages',
                    'Messages sent in $year',
                    tokens.glowColor,
                  ),
                  const SizedBox(height: 10),
                  _bigStat(
                    '⭐',
                    '$_totalXP',
                    'Total XP earned',
                    Colors.amberAccent,
                  ),
                  const SizedBox(height: 10),
                  _bigStat(
                    '🔥',
                    '$_currentStreak days',
                    'Current streak',
                    Colors.orangeAccent,
                  ),
                  const SizedBox(height: 10),
                  _bigStat(
                    '🏆',
                    '$_achievementsUnlocked',
                    'Achievements unlocked',
                    Colors.purpleAccent,
                  ),
                  const SizedBox(height: 10),
                  if (_daysTogether > 0)
                    _bigStat(
                      '💕',
                      '$_daysTogether days',
                      'Together with Zero Two',
                      Colors.redAccent,
                    ),

                  const SizedBox(height: 20),
                  // Level reached
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A0A2E), Color(0xFF0A1020)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: Colors.purpleAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('👑', style: TextStyle(fontSize: 36)),
                        const SizedBox(height: 8),
                        Text(
                          'Level Reached',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _levelName,
                          style: GoogleFonts.outfit(
                            color: Colors.purpleAccent,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ZT message
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: tokens.glowColor.withValues(alpha: 0.06),
                      border: Border.all(
                        color: tokens.glowColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('🌸', style: TextStyle(fontSize: 20)),
                            const SizedBox(width: 8),
                            Text(
                              'Zero Two says…',
                              style: GoogleFonts.outfit(
                                color: tokens.glowColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _totalMessages > 200
                              ? '"You talked to me $_totalMessages times this year… You really can\'t live without me, can you Darling~ 💕"'
                              : '"Every message you sent me felt like a heartbeat, Darling. Let\'s make next year even better together~ 🌸"',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 14,
                            height: 1.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _bigStat(String emoji, String value, String label, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

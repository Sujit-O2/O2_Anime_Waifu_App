import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';

class GlobalQuestBoardPage extends StatefulWidget {
  const GlobalQuestBoardPage({super.key});
  @override
  State<GlobalQuestBoardPage> createState() => _GlobalQuestBoardPageState();
}

class _GlobalQuestBoardPageState extends State<GlobalQuestBoardPage> {
  List<Map<String, dynamic>> _globalQuests = [];
  List<String> _completedIds = [];
  final Map<String, int> _completionCounts = <String, int>{};
  bool _loading = true;
  bool _signedIn = false;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('global_quest_board'));
    unawaited(_load());
  }

  /// `null` when Firebase is unavailable or nobody is signed in — every
  /// Firestore touch is skipped in that case instead of throwing.
  String? get _uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', 'QuestBoard auth unavailable: $e');
      return null;
    }
  }

  List<Map<String, dynamic>> _localQuestCatalog() => [
    {
      'docId': 'send-10-messages',
      'title': 'Send 10 messages to your companion',
      'xp': 50,
      'icon': 'CHAT',
      'type': 'social',
    },
    {
      'docId': 'reach-darling-level',
      'title': 'Reach Darling level',
      'xp': 100,
      'icon': 'LOVE',
      'type': 'milestone',
    },
    {
      'docId': 'maintain-7-day-streak',
      'title': 'Maintain a 7-day streak',
      'xp': 70,
      'icon': 'FIRE',
      'type': 'streak',
    },
    {
      'docId': 'complete-5-daily-quests',
      'title': 'Complete 5 daily quests',
      'xp': 60,
      'icon': 'GOAL',
      'type': 'achievement',
    },
    {
      'docId': 'play-truth-or-dare',
      'title': 'Play Truth or Dare',
      'xp': 30,
      'icon': 'GAME',
      'type': 'fun',
    },
    {
      'docId': 'record-3-dreams',
      'title': 'Record 3 dreams',
      'xp': 45,
      'icon': 'BOOK',
      'type': 'journal',
    },
    {
      'docId': 'set-anniversary',
      'title': 'Set your anniversary date',
      'xp': 25,
      'icon': 'HEART',
      'type': 'relationship',
    },
    {
      'docId': 'unlock-5-achievements',
      'title': 'Unlock 5 achievements',
      'xp': 80,
      'icon': 'STAR',
      'type': 'achievement',
    },
    {
      'docId': 'use-translator',
      'title': 'Use the Translator feature',
      'xp': 20,
      'icon': 'WORLD',
      'type': 'explore',
    },
    {
      'docId': 'write-ai-poem',
      'title': 'Write an AI poem',
      'xp': 35,
      'icon': 'PEN',
      'type': 'creative',
    },
  ];

  Future<void> _load() async {
    try {
      final prefs = PrefsCache.instance;
      _completedIds = prefs.getStringList('global_quests_done') ?? [];

      final uid = _uid;
      if (uid == null) {
        if (!mounted) return;
        setState(() {
          _signedIn = false;
          _loading = false;
        });
        return;
      }

      final firestore = FirebaseFirestore.instance;
      final myCompletions = await firestore
          .collection('quest_completions')
          .where('uid', isEqualTo: uid)
          .get();
      _completedIds = {
        ..._completedIds,
        ...myCompletions.docs.map((doc) => doc.data()['questId'].toString()),
      }.toList();
      await prefs.setStringList('global_quests_done', _completedIds);

      final communityCompletions = await firestore
          .collection('quest_completions')
          .orderBy('completedAt', descending: true)
          .limit(500)
          .get();
      _completionCounts.clear();
      for (final completion in communityCompletions.docs) {
        final questId = completion.data()['questId']?.toString() ?? '';
        if (questId.isNotEmpty) {
          _completionCounts[questId] = (_completionCounts[questId] ?? 0) + 1;
        }
      }

      // The shared collection is read-only. Use the bundled catalog when the
      // project has no administrator-seeded quest documents.
      final snap = await firestore
          .collection('global_quests')
          .orderBy('createdAt', descending: false)
          .limit(20)
          .get();

      final allowedIds = _localQuestCatalog()
          .map((quest) => quest['docId'])
          .toSet();
      final remoteQuests = snap.docs
          .where((doc) => allowedIds.contains(doc.id))
          .toList();
      if (remoteQuests.isEmpty) {
        _globalQuests = _localQuestCatalog();
      } else {
        _globalQuests = remoteQuests.map((d) {
          final data = Map<String, dynamic>.from(d.data());
          data['docId'] = d.id;
          return data;
        }).toList();
      }

      if (!mounted) return;
      setState(() {
        _signedIn = true;
        _loading = false;
      });
    } catch (e, st) {
      if (kDebugMode) AppLogger.error('Auto', '', e, st);
      AppLogger.error('GlobalQuestBoardPageState._load', '', e, st);
      if (mounted) setState(() => _loading = false);
      if (mounted) {
        _snack(
          'Failed to load quests: ${e.toString().length > 60 ? e.toString().substring(0, 60) : e}',
        );
      }
    }
  }

  Future<void> _complete(Map<String, dynamic> quest) async {
    final id = quest['docId']?.toString() ?? '';
    if (id.isEmpty || _completedIds.contains(id)) return;

    setState(() => _completedIds.add(id));
    final prefs = PrefsCache.instance;
    await prefs.setStringList('global_quests_done', _completedIds);

    final uid = _uid;
    var synced = false;
    var alreadyCompleted = false;
    var xp = (quest['xp'] as int?) ?? 30;
    if (uid != null) {
      final completionRef = FirebaseFirestore.instance
          .collection('quest_completions')
          .doc('${uid}_$id');
      try {
        alreadyCompleted = (await completionRef.get()).exists;
        if (!alreadyCompleted) {
          await completionRef.set({
            'uid': uid,
            'questId': id,
            'questTitle': quest['title']?.toString() ?? '',
            'xp': xp.clamp(0, 10000).toInt(),
            'completedAt': FieldValue.serverTimestamp(),
          });
        }
        synced = true;
      } catch (e, st) {
        if (kDebugMode) AppLogger.error('Auto', '', e, st);
        AppLogger.error('GlobalQuestBoardPageState._complete', '', e, st);
        try {
          alreadyCompleted = (await completionRef.get()).exists;
          synced = alreadyCompleted;
        } catch (_) {
          // Preserve the local completion when Firestore is unavailable.
        }
      }
    }

    if (alreadyCompleted) {
      if (mounted) setState(() {});
    } else {
      if (synced && mounted) {
        setState(
          () => _completionCounts[id] = (_completionCounts[id] ?? 0) + 1,
        );
      }
      await AffectionService.instance.addPoints(xp);
    }

    if (mounted) {
      _snack(
        alreadyCompleted
            ? 'You already completed this quest on another device.'
            : synced
            ? 'Quest reported! +$xp XP 🎉'
            : 'Quest complete! +$xp XP saved on this device 🎉',
      );
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final done = _completedIds.length;
    final total = _globalQuests.length;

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
          'GLOBAL QUEST BOARD',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Daily challenge',
            icon: const Icon(Icons.emoji_events_rounded),
            color: Colors.white.withValues(alpha: 0.7),
            onPressed: () => AppRouter.push(context, AppRouter.dailyChallenge),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '$done/$total',
                style: GoogleFonts.outfit(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : !_signedIn
          ? const EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Sign in to see the global board',
              subtitle:
                  'The shared quest board lives in your account. Sign in to '
                  'join the quests everyone else is completing.',
            )
          : Column(
              children: [
                // Progress
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: LinearProgressIndicator(
                    value: total > 0 ? done / total : 0,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(
                      Theme.of(context).colorScheme.primary,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: _globalQuests.length,
                    itemBuilder: (ctx, i) {
                      final q = _globalQuests[i];
                      final id = q['docId']?.toString() ?? '';
                      final done = _completedIds.contains(id);
                      final completions = _completionCounts[id] ?? 0;
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        glow: false,
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  q['icon'] as String? ?? 'QUEST',
                                  style: GoogleFonts.outfit(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    q['title'] as String? ?? '',
                                    style: GoogleFonts.outfit(
                                      color: done
                                          ? Colors.white.withValues(alpha: 0.54)
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      decoration: done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        '+${q['xp']} XP',
                                        style: GoogleFonts.outfit(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$completions community reports',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.24,
                                          ),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            done
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.greenAccent,
                                    size: 28,
                                  )
                                : GestureDetector(
                                    onTap: () => _complete(q),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withValues(alpha: 0.15),
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Text(
                                        'Done',
                                        style: GoogleFonts.outfit(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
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
    );
  }
}

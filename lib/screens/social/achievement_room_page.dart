import 'dart:async' show unawaited;
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/games_gamification/achievements_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Read-only "vault" view over [AchievementsService] (MAINT-001/MAINT-006).
///
/// This page used to be a second, competing achievement system: 20 badges
/// computed from fragile prefs keys (`msg_count`, `heart_reactions`,
/// `songs_played`, `tarot_draws`, `night_chats`) that several other screens
/// also guessed at, never written to `achievements/{uid}` and never synced, so
/// it permanently disagreed with the catalogue everywhere else. It has been
/// reduced to a different *presentation* of the single source of truth so the
/// route can stay wired while `app_router.dart` is still owned elsewhere; the
/// router entry can be deleted without losing any functionality.
class AchievementRoomPage extends StatefulWidget {
  const AchievementRoomPage({super.key});

  @override
  State<AchievementRoomPage> createState() => _AchievementRoomPageState();
}

class _AchievementRoomPageState extends State<AchievementRoomPage> {
  bool _loading = true;

  static const List<String> _categories = <String>[
    'Chat',
    'Bond',
    'Quests',
    'Memories',
    'Special',
  ];

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('achievement_room'));
    _load();
  }

  Future<void> _load() async {
    await AchievementsService.instance.load();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// Single grouping rule over the canonical catalogue so the same badge can
  /// never appear in two buckets.
  static String _categoryOf(AchievementDef def) {
    switch (def.id) {
      case 'first_message':
      case 'chat_100':
        return 'Chat';
      case 'first_100_pts':
      case '500_pts':
      case '1000_pts':
      case '7_day_streak':
      case '30_day_streak':
        return 'Bond';
      case 'first_custom_quest':
      case 'all_daily_quests':
        return 'Quests';
      case 'first_memory_saved':
      case 'first_secret_note':
      case 'mood_7_entries':
        return 'Memories';
      default:
        return 'Special';
    }
  }

  static List<AchievementDef> _in(String category) => AchievementsService.all
      .where((d) => _categoryOf(d) == category)
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    const all = AchievementsService.all;
    final unlocked = AchievementsService.instance.unlocked;
    final unlockedCount = unlocked.length;
    final totalCount = all.length;
    final completion =
        totalCount == 0 ? 0.0 : unlockedCount / totalCount;
    final pct = (completion * 100).round();

    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: WaifuBackground(
        opacity: 0.08,
        tint: const Color(0xFF0B0914),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: V2Theme.primaryColor),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: V2Theme.primaryColor,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ACHIEVEMENT ROOM',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                    Text(
                                      'Milestones, rarity, and progression',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.60,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: GlassCard(
                            margin: EdgeInsets.zero,
                            glow: true,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Vault progress',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '$unlockedCount / $totalCount unlocked',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '$pct% completion and '
                                        '${AffectionService.instance.points} bond points collected across the app.',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.60,
                                          ),
                                          fontSize: 12,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                ProgressRing(
                                  progress: completion,
                                  foreground: V2Theme.primaryColor,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.workspace_premium_rounded,
                                        color: V2Theme.primaryColor,
                                        size: 28,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '$pct%',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'Complete',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.54,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  title: 'Unlocked',
                                  value: '$unlockedCount',
                                  icon: Icons.lock_open_rounded,
                                  color: V2Theme.primaryColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: StatCard(
                                  title: 'Locked',
                                  value: '${totalCount - unlockedCount}',
                                  icon: Icons.lock_outline_rounded,
                                  color: V2Theme.secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final category in _categories) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: _catColor(
                                      category,
                                    ).withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _catIcon(category),
                                    color: _catColor(category),
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  category,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_in(category).where(unlocked.contains).length}/${_in(category).length}',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.38),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate(
                              _in(category)
                                  .map((d) => _buildCard(d, unlocked.contains(d.id)))
                                  .toList(),
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildCard(AchievementDef def, bool unlocked) {
    final color = unlocked ? V2Theme.primaryColor : Colors.white;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: unlocked
            ? color.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: unlocked
              ? color.withValues(alpha: 0.42)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: unlocked
                  ? color.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.06),
            ),
            child: Text(
              unlocked ? def.emoji : '🔒',
              style: TextStyle(fontSize: unlocked ? 26 : 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  def.title,
                  style: GoogleFonts.outfit(
                    color: unlocked
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.54),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  def.description,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  unlocked ? 'Unlocked' : 'Locked',
                  style: GoogleFonts.outfit(
                    color: unlocked
                        ? color
                        : Colors.white.withValues(alpha: 0.38),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            unlocked
                ? Icons.check_circle_rounded
                : Icons.lock_rounded,
            color: unlocked
                ? V2Theme.primaryColor
                : Colors.white.withValues(alpha: 0.24),
            size: 20,
          ),
        ],
      ),
    );
  }

  IconData _catIcon(String category) {
    switch (category) {
      case 'Chat':
        return Icons.chat_bubble_outline_rounded;
      case 'Bond':
        return Icons.favorite_border_rounded;
      case 'Quests':
        return Icons.checklist_rounded;
      case 'Memories':
        return Icons.auto_stories_rounded;
      default:
        return Icons.workspace_premium_outlined;
    }
  }

  Color _catColor(String category) {
    switch (category) {
      case 'Chat':
        return V2Theme.secondaryColor;
      case 'Bond':
        return V2Theme.primaryColor;
      case 'Quests':
        return Colors.amberAccent;
      case 'Memories':
        return Colors.lightGreenAccent;
      default:
        return Colors.purpleAccent;
    }
  }
}

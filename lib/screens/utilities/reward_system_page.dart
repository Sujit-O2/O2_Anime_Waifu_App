import 'dart:async' show unawaited;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/services/games_gamification/streak_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class RewardSystemPage extends StatefulWidget {
  const RewardSystemPage({super.key});

  @override
  State<RewardSystemPage> createState() => _RewardSystemPageState();
}

class _RewardSystemPageState extends State<RewardSystemPage>
    with TickerProviderStateMixin {
  late AnimationController _headerController;
  late Animation<double> _headerAnimation;
  List<Reward> _rewards = [];
  final Set<String> _claimedToday = {};
  bool _isLoading = true;
  String? _claimingId;

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('reward_system'));
    _headerController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _headerAnimation = CurvedAnimation(
      parent: _headerController,
      curve: Curves.easeOutCubic,
    );
    _headerController.forward();
    unawaited(_loadClaims());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rewards.isEmpty) {
      final tokens = Theme.of(context).extension<AppDesignTokens>()!;
      _rewards = _generateRewards(tokens.glowColor);
    }
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
  }

  Future<void> _loadClaims() async {
    final claimed = RewardClaimLedger.claimedToday(
      PrefsCache.instance,
      DateTime.now(),
    );
    if (!mounted) return;
    setState(() {
      _claimedToday.addAll(claimed);
      _isLoading = false;
    });
  }

  /// Every entry here grants affection through [AffectionService] — nothing the
  /// app cannot actually deliver (themes, premium toggles, voice packs, friend
  /// slots, 2x EXP timers) is offered here.
  List<Reward> _generateRewards(Color accent) {
    const boosts = <Reward>[
      Reward(
        id: 'warmup',
        title: 'Warm-Up Boost',
        description: 'Adds 25 affection to your balance',
        points: 25,
        icon: Icons.favorite,
      ),
      Reward(
        id: 'good_morning',
        title: 'Good Morning Boost',
        description: 'Adds 50 affection to your balance',
        points: 50,
        icon: Icons.wb_sunny_outlined,
      ),
      Reward(
        id: 'sweet_spot',
        title: 'Sweet Spot',
        description: 'Adds 100 affection to your balance',
        points: 100,
        icon: Icons.favorite_border,
      ),
      Reward(
        id: 'devotion',
        title: 'Devotion Surge',
        description: 'Adds 250 affection to your balance',
        points: 250,
        icon: Icons.local_fire_department,
      ),
    ];
    return [for (final boost in boosts) boost.withColor(accent)];
  }

  Future<void> _claimReward(Reward reward) async {
    if (_claimingId != null || _claimedToday.contains(reward.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: V2Theme.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Claim Reward?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Adds ${reward.points} affection to your balance. Once per day.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: V2Theme.primaryColor,
            ),
            child: const Text('Claim'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final prefs = PrefsCache.instance;
    final now = DateTime.now();
    if (RewardClaimLedger.isClaimed(prefs, reward.id, now)) {
      await _loadClaims();
      return;
    }

    if (!mounted) return;
    setState(() => _claimingId = reward.id);
    // Recorded before the grant, so a retry can never pay it out twice.
    await RewardClaimLedger.markClaimed(prefs, reward.id, now);
    final before = AffectionService.instance.points;
    await AffectionService.instance.addPoints(reward.points);
    final granted = AffectionService.instance.points - before;

    if (!mounted) return;
    setState(() {
      _claimingId = null;
      _claimedToday.add(reward.id);
    });
    HapticGate.run(HapticFeedback.mediumImpact);
    final balance = AffectionService.instance.points;
    showSuccessSnackbar(
      context,
      granted > 0
          ? '+$granted affection claimed · balance $balance 🎉'
          : 'Already claimed today · balance $balance',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: CustomScrollView(
        slivers: [
          _buildHeader(),
          _buildPointsCard(),
          _buildWaifuCommentary(),
          _buildRewardsList(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: V2Theme.surfaceDark,
      flexibleSpace: FlexibleSpaceBar(
        title: FadeTransition(
          opacity: _headerAnimation,
          child: const Text(
            'Daily Boosts',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                V2Theme.primaryColor.withValues(alpha: 0.3),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  /// The balance is the real affection economy: `AffectionService` is the only
  /// writer, so there is no second currency to drift out of sync with it.
  Widget _buildPointsCard() {
    return SliverToBoxAdapter(
      child: AnimatedEntry(
        index: 0,
        child: GlassCard(
          glow: true,
          margin: const EdgeInsets.all(16),
          child: AnimatedBuilder(
            animation: AffectionService.instance,
            builder: (context, _) {
              final service = AffectionService.instance;
              return Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      gradient: V2Theme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.stars,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${service.points}',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Affection · ${service.levelName}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '${service.streakDays}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Day streak',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWaifuCommentary() {
    return SliverToBoxAdapter(
      child: AnimatedEntry(
        index: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: WaifuCommentary(
            mood: _claimedToday.isEmpty ? 'neutral' : 'achievement',
          ),
        ),
      ),
    );
  }

  Widget _buildRewardsList() {
    if (_isLoading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: V2Theme.primaryColor),
        ),
      );
    }

    if (_rewards.isEmpty) {
      return const SliverFillRemaining(
        child: EmptyState(
          icon: Icons.card_giftcard,
          title: 'No Boosts Yet',
          subtitle: 'Check back later for new affection boosts!',
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final reward = _rewards[index];
          return AnimatedEntry(
            index: index + 2,
            child: _buildRewardCard(reward, _claimedToday.contains(reward.id)),
          );
        }, childCount: _rewards.length),
      ),
    );
  }

  Widget _buildRewardCard(Reward reward, bool isClaimed) {
    final isBusy = _claimingId == reward.id;
    return GlassCard(
      onTap: isClaimed || isBusy ? null : () => _claimReward(reward),
      child: Opacity(
        opacity: isClaimed ? 0.5 : 1.0,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: reward.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(reward.icon, color: reward.color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reward.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: isClaimed
                    ? null
                    : const LinearGradient(
                        colors: [V2Theme.primaryColor, V2Theme.secondaryColor],
                      ),
                color: isClaimed ? Colors.grey.withValues(alpha: 0.3) : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isClaimed ? '✓ Claimed' : '+${reward.points}',
                style: TextStyle(
                  color: isClaimed
                      ? Colors.white.withValues(alpha: 0.54)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Records which boosts were already claimed, per reward and per day, so a
/// rebuild or a double tap cannot grant the same boost twice.
class RewardClaimLedger {
  RewardClaimLedger._();

  static const String claimsKey = 'reward_system_claims_v1';

  static Map<String, String> readClaims(SharedPreferences prefs) {
    final raw = prefs.getString(claimsKey);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final value = jsonDecode(raw);
      if (value is! Map) return <String, String>{};
      return value.map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } on FormatException {
      return <String, String>{};
    }
  }

  static Set<String> claimedToday(SharedPreferences prefs, DateTime now) {
    final today = StreakService.isoDate(now);
    return readClaims(prefs).entries
        .where((entry) => entry.value == today)
        .map((entry) => entry.key)
        .toSet();
  }

  static bool isClaimed(
    SharedPreferences prefs,
    String rewardId,
    DateTime now,
  ) => claimedToday(prefs, now).contains(rewardId);

  /// Drops every other day's claim so the ledger cannot grow without bound.
  static Future<bool> markClaimed(
    SharedPreferences prefs,
    String rewardId,
    DateTime now,
  ) {
    final today = StreakService.isoDate(now);
    final claims = <String, String>{
      for (final entry in readClaims(prefs).entries)
        if (entry.value == today) entry.key: entry.value,
    };
    claims[rewardId] = today;
    return prefs.setString(claimsKey, jsonEncode(claims));
  }
}

class Reward {
  final String id;
  final String title;
  final String description;
  final int points;
  final IconData icon;
  final Color color;

  const Reward({
    required this.id,
    required this.title,
    required this.description,
    required this.points,
    required this.icon,
    this.color = Colors.white,
  });

  Reward withColor(Color value) => Reward(
    id: id,
    title: title,
    description: description,
    points: points,
    icon: icon,
    color: value,
  );
}

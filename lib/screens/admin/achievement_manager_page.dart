import 'package:anime_waifu/widgets/list_skeleton.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/games_gamification/achievements_service.dart';

class AchievementManagerPage extends StatefulWidget {
  const AchievementManagerPage({super.key});

  @override
  State<AchievementManagerPage> createState() => _AchievementManagerPageState();
}

class _AchievementManagerPageState extends State<AchievementManagerPage> {
  final AchievementsService _svc = AchievementsService.instance;
  List<AchievementDef> _allAchievements = [];
  List<String> _unlocked = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _svc.load();
    if (!mounted) return;
    setState(() {
      _allAchievements = AchievementsService.all;
      _unlocked = _svc.unlocked;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _unlocked.length;
    final total = _allAchievements.length;
    final pct = total > 0 ? (unlocked / total * 100).toStringAsFixed(0) : '0';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Achievement Manager',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const ListSkeleton()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildProgressCard(unlocked, total, pct),
                const SizedBox(height: 20),
                if (_allAchievements.isEmpty)
                  _buildEmptyState()
                else
                  ..._allAchievements.map((a) => _buildAchievementCard(a)),
              ],
            ),
    );
  }

  Widget _buildProgressCard(int unlocked, int total, String pct) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppPalette.cFFEAB308.withValues(alpha: 0.1),
            Colors.transparent,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppPalette.cFFEAB308.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              _stat(Icons.emoji_events_rounded, '$unlocked', 'Unlocked'),
              _stat(Icons.lock_rounded, '${total - unlocked}', 'Locked'),
              _stat(Icons.percent_rounded, '$pct%', 'Complete'),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total > 0 ? unlocked / total : 0,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppPalette.cFFEAB308,
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppPalette.cFFEAB308.withValues(alpha: 0.7),
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.orbitron(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 10,
            color: Colors.white.withValues(alpha: 0.38),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 48,
              color: Colors.white.withValues(alpha: 0.24),
            ),
            const SizedBox(height: 8),
            Text(
              'No achievements configured',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementCard(AchievementDef a) {
    final isUnlocked = _unlocked.contains(a.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isUnlocked ? 0.06 : 0.02),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnlocked
              ? AppPalette.cFFEAB308.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Text(a.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isUnlocked
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.54),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a.description,
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.38),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            isUnlocked ? Icons.check_circle_rounded : Icons.lock_rounded,
            color: isUnlocked
                ? AppPalette.cFF22C55E
                : Colors.white.withValues(alpha: 0.24),
            size: 20,
          ),
        ],
      ),
    );
  }
}

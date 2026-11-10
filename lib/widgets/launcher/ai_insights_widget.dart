import 'package:flutter/material.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'premium_glass_card.dart';
import 'launcher_widget_spacing.dart';

class AIInsightsWidget extends StatefulWidget {
  const AIInsightsWidget({super.key});

  @override
  State<AIInsightsWidget> createState() => _AIInsightsWidgetState();
}

class _AIInsightsWidgetState extends State<AIInsightsWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _progressController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppPalette.cFF10B981, AppPalette.cFF059669],
      ),
      accentColor: GlassAccents.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassCardHeader(
            title: 'AI INSIGHTS',
            icon: Icons.psychology_rounded,
            accentColor: GlassAccents.green,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
          _buildInsightsGrid(),
        ],
      ),
    );
  }

  Widget _buildInsightsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: LauncherWidgetSpacing.small,
      crossAxisSpacing: LauncherWidgetSpacing.small,
      childAspectRatio: 1.3,
      children: [
        _buildInsightTile(
          icon: Icons.schedule_rounded,
          value: '4.2h',
          label: 'Focus Time',
          color: LauncherColors.green,
        ),
        _buildInsightTile(
          icon: Icons.trending_up_rounded,
          value: '+23%',
          label: 'Productivity',
          color: LauncherColors.accent,
        ),
        _buildInsightTile(
          icon: Icons.notifications_rounded,
          value: '12',
          label: 'Smart Filtered',
          color: LauncherColors.secondary,
        ),
        _buildInsightTile(
          icon: Icons.chat_rounded,
          value: '89',
          label: 'Messages',
          color: LauncherColors.cyan,
        ),
      ],
    );
  }

  Widget _buildInsightTile({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(LauncherWidgetSpacing.medium),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusLarge),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: LauncherWidgetSpacing.iconLarge),
          const SizedBox(height: LauncherWidgetSpacing.small),
          Text(
            value,
            style: GoogleFonts.orbitron(
              fontSize: LauncherWidgetSpacing.fontTitle,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: LauncherWidgetSpacing.fontTiny,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

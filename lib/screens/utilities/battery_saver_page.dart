import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class BatterySaverPage extends StatefulWidget {
  const BatterySaverPage({super.key});
  @override
  State<BatterySaverPage> createState() => _BatterySaverPageState();
}

class _BatterySaverPageState extends State<BatterySaverPage> {
  bool _reducedAnimations = false;
  bool _darkWallpaper = true;
  bool _autoBrightness = true;
  bool _backgroundSync = false;
  bool _particleEffects = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _reducedAnimations = prefs.getBool('saver_reduced_anim') ?? false;
      _darkWallpaper = prefs.getBool('saver_dark_wall') ?? true;
      _autoBrightness = prefs.getBool('saver_auto_bright') ?? true;
      _backgroundSync = prefs.getBool('saver_bg_sync') ?? false;
      _particleEffects = prefs.getBool('saver_particles') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('saver_reduced_anim', _reducedAnimations);
    await prefs.setBool('saver_dark_wall', _darkWallpaper);
    await prefs.setBool('saver_auto_bright', _autoBrightness);
    await prefs.setBool('saver_bg_sync', _backgroundSync);
    await prefs.setBool('saver_particles', _particleEffects);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(tokens, theme),
              _buildBatteryEstimate(tokens, theme),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSettingTile('Reduce Animations', 'Disable motion effects to save battery', Icons.animation, _reducedAnimations, (v) {
                      setState(() => _reducedAnimations = v);
                      _saveSettings();
                    }, tokens, theme),
                    _buildSettingTile('Dark Wallpaper', 'Use solid dark background', Icons.wallpaper, _darkWallpaper, (v) {
                      setState(() => _darkWallpaper = v);
                      _saveSettings();
                    }, tokens, theme),
                    _buildSettingTile('Auto Brightness', 'Adjust screen to ambient light', Icons.brightness_auto, _autoBrightness, (v) {
                      setState(() => _autoBrightness = v);
                      _saveSettings();
                    }, tokens, theme),
                    _buildSettingTile('Background Sync', 'Disable background data usage', Icons.sync, _backgroundSync, (v) {
                      setState(() => _backgroundSync = v);
                      _saveSettings();
                    }, tokens, theme),
                    _buildSettingTile('Particle Effects', 'Disable particle animations', Icons.scatter_plot, _particleEffects, (v) {
                      setState(() => _particleEffects = v);
                      _saveSettings();
                    }, tokens, theme),
                    const SizedBox(height: 16),
                    _buildTipsCard(tokens, theme),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_new, color: tokens.onSurface, size: 20),
          ),
          const SizedBox(width: 8),
          Icon(Icons.battery_saver, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text('Battery Saver', style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildBatteryEstimate(AppDesignTokens tokens, ThemeData theme) {
    final activeCount = [_reducedAnimations, _darkWallpaper, !_backgroundSync, !_particleEffects].where((b) => b).length;
    final savings = activeCount * 8;

    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      glow: true,
      child: Row(
        children: [
          SizedBox(
            width: 60, height: 60,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: activeCount / 5,
                  strokeWidth: 6,
                  backgroundColor: tokens.panelMuted,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                ),
                Icon(Icons.battery_std, color: const Color(0xFF4CAF50), size: 28),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('~$savings% battery saved', style: GoogleFonts.outfit(color: const Color(0xFF4CAF50), fontWeight: FontWeight.w800, fontSize: 18)),
              Text('$activeCount/5 optimizations active', style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(String title, String subtitle, IconData icon, bool value, Function(bool) onChanged, AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: theme.colorScheme.primary.withValues(alpha: 0.15)),
            child: Icon(icon, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w600, fontSize: 14)),
                Text(subtitle, style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged, activeColor: const Color(0xFF4CAF50)),
        ],
      ),
    );
  }

  Widget _buildTipsCard(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('💡 Tips', style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 8),
          Text('• Reduce animations for biggest savings', style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 12, height: 1.5)),
          Text('• Dark wallpaper helps on OLED screens', style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 12, height: 1.5)),
          Text('• Disable background sync when offline', style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 12, height: 1.5)),
          Text('• Lower screen brightness manually', style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 12, height: 1.5)),
        ],
      ),
    );
  }
}

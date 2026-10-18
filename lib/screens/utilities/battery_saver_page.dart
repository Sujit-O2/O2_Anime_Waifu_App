import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class BatterySaverPage extends StatefulWidget {
  const BatterySaverPage({super.key});
  @override
  State<BatterySaverPage> createState() => _BatterySaverPageState();
}

class _BatterySaverPageState extends State<BatterySaverPage>
    with TickerProviderStateMixin {
  bool _reducedAnimations = false;
  bool _darkWallpaper = true;
  bool _autoBrightness = true;
  bool _backgroundSync = false;
  bool _particleEffects = true;

  late AnimationController _glowPulseCtrl;
  late AnimationController _scanLineCtrl;
  late AnimationController _ringCtrl;

  @override
  void initState() {
    super.initState();
    _glowPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scanLineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _loadSettings();
  }

  @override
  void dispose() {
    _glowPulseCtrl.dispose();
    _scanLineCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = PrefsCache.instance;
    setState(() {
      _reducedAnimations = prefs.getBool('saver_reduced_anim') ?? false;
      _darkWallpaper = prefs.getBool('saver_dark_wall') ?? true;
      _autoBrightness = prefs.getBool('saver_auto_bright') ?? true;
      _backgroundSync = prefs.getBool('saver_bg_sync') ?? false;
      _particleEffects = prefs.getBool('saver_particles') ?? true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = PrefsCache.instance;
    await prefs.setBool('saver_reduced_anim', _reducedAnimations);
    await prefs.setBool('saver_dark_wall', _darkWallpaper);
    await prefs.setBool('saver_auto_bright', _autoBrightness);
    await prefs.setBool('saver_bg_sync', _backgroundSync);
    await prefs.setBool('saver_particles', _particleEffects);
  }

  int get _activeCount => [
    _reducedAnimations,
    _darkWallpaper,
    !_backgroundSync,
    !_particleEffects,
  ].where((b) => b).length;
  int get _savings => _activeCount * 8;
  bool get _isLowBattery => _savings < 16;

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
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildHeader(tokens, theme),
              _buildBatteryEstimate(tokens, theme),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSettingTile(
                      'Reduce Animations',
                      'Disable motion effects to save battery',
                      Icons.animation,
                      _reducedAnimations,
                      (v) {
                        setState(() => _reducedAnimations = v);
                        _saveSettings();
                      },
                      tokens,
                      theme,
                    ),
                    _buildSettingTile(
                      'Dark Wallpaper',
                      'Use solid dark background',
                      Icons.wallpaper,
                      _darkWallpaper,
                      (v) {
                        setState(() => _darkWallpaper = v);
                        _saveSettings();
                      },
                      tokens,
                      theme,
                    ),
                    _buildSettingTile(
                      'Auto Brightness',
                      'Adjust screen to ambient light',
                      Icons.brightness_auto,
                      _autoBrightness,
                      (v) {
                        setState(() => _autoBrightness = v);
                        _saveSettings();
                      },
                      tokens,
                      theme,
                    ),
                    _buildSettingTile(
                      'Background Sync',
                      'Disable background data usage',
                      Icons.sync,
                      _backgroundSync,
                      (v) {
                        setState(() => _backgroundSync = v);
                        _saveSettings();
                      },
                      tokens,
                      theme,
                    ),
                    _buildSettingTile(
                      'Particle Effects',
                      'Disable particle animations',
                      Icons.scatter_plot,
                      _particleEffects,
                      (v) {
                        setState(() => _particleEffects = v);
                        _saveSettings();
                      },
                      tokens,
                      theme,
                    ),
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
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.battery_saver, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Battery Saver',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatteryEstimate(AppDesignTokens tokens, ThemeData theme) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final color = _isLowBattery ? tokens.glowColor : const Color(0xFF4CAF50);

    return GlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      glow: true,
      glowColor: color,
      child: Row(
        children: [
          _buildCircularBatteryIndicator(color, tokens),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '~$_savings% battery saved',
                  style: GoogleFonts.outfit(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text(
                  '$_activeCount/5 optimizations active',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularBatteryIndicator(Color color, AppDesignTokens tokens) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return AnimatedBuilder(
      animation: Listenable.merge([_glowPulseCtrl, _ringCtrl]),
      builder: (_, _) {
        final pulseValue = _glowPulseCtrl.value;
        final glowAlpha = _isLowBattery ? 0.2 + pulseValue * 0.3 : 0.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            if (_isLowBattery)
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: glowAlpha),
                      blurRadius: 20 + pulseValue * 10,
                      spreadRadius: pulseValue * 5,
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: _ringCtrl.value * 2 * pi,
                    child: CustomPaint(
                      size: const Size(72, 72),
                      painter: _ScanningArcPainter(
                        progress: _activeCount / 5,
                        color: color,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: _activeCount / 5,
                          strokeWidth: 5,
                          backgroundColor: tokens.panelMuted,
                          valueColor: AlwaysStoppedAnimation(color),
                          strokeCap: StrokeCap.round,
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.battery_std, color: color, size: 18),
                            Text(
                              '$_savings%',
                              style: GoogleFonts.outfit(
                                color: color,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSettingTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    Function(bool) onChanged,
    AppDesignTokens tokens,
    ThemeData theme,
  ) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: tokens.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsCard(AppDesignTokens tokens, ThemeData theme) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💡 Tips',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Reduce animations for biggest savings',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          Text(
            '• Dark wallpaper helps on OLED screens',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          Text(
            '• Disable background sync when offline',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          Text(
            '• Lower screen brightness manually',
            style: GoogleFonts.outfit(
              color: tokens.textSoft,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanningArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ScanningArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(center, radius, bgPaint);

    final sweepAngle = 2 * pi * progress;
    final arcPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScanningArcPainter old) =>
      old.progress != progress;
}

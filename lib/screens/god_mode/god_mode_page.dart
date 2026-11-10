// ignore_for_file: prefer_const_constructors, prefer_const_declarations, prefer_const_literals_to_create_immutables, unnecessary_string_interpolations, use_build_context_synchronously
import 'dart:async';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/god_mode/god_engine.dart';
import 'package:anime_waifu/services/network/internet_doctor_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class GodModePage extends StatefulWidget {
  const GodModePage({super.key});
  @override
  State<GodModePage> createState() => _GodModePageState();
}

class _GodModePageState extends State<GodModePage>
    with TickerProviderStateMixin {
  GodReport? _report;
  bool _loading = true;
  bool _godOn = false;
  StreamSubscription<GodReport>? _reportSubscription;
  late AnimationController _pulseCtrl;
  late AnimationController _rotateCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _reportSubscription = GodEngine.instance.onReport.listen((r) {
      if (mounted) setState(() => _report = r);
    });
    GodEngine.instance.init();
    _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final r = await GodEngine.instance.diagnoseAll(silent: true);
    if (mounted)
      setState(() {
        _report = r;
        _loading = false;
        _godOn = GodEngine.instance.isGodActive;
      });
  }

  Future<void> _toggleGod() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    if (_godOn) {
      await GodEngine.instance.deactivateGodMode();
    } else {
      await GodEngine.instance.activateGodMode();
    }
    if (mounted) setState(() => _godOn = GodEngine.instance.isGodActive);
    await _refresh();
  }

  @override
  void dispose() {
    unawaited(_reportSubscription?.cancel());
    _reportSubscription = null;
    _pulseCtrl.dispose();
    _rotateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const accent = AppPalette.cFFFFD700;
    final score = _report?.godScore ?? 0;
    final scoreColor = score >= 80
        ? Colors.greenAccent
        : score >= 50
        ? Colors.orangeAccent
        : Colors.redAccent;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // God aurora
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.2,
                  colors: [accent.withValues(alpha: 0.10), Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: MediaQuery.paddingOf(context).top + 12),
                // Header god pill
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.09),
                          Colors.white.withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.22),
                        width: 0.9,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.12),
                          blurRadius: 18,
                          spreadRadius: -8,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (_, _) {
                            final p = _pulseCtrl.value;
                            return Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.22 + p * 0.08),
                                    accent.withValues(alpha: 0.08),
                                  ],
                                ),
                                border: Border.all(
                                  color: accent.withValues(
                                    alpha: 0.35 + p * 0.15,
                                  ),
                                  width: 0.9,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(
                                      alpha: 0.28 + p * 0.12,
                                    ),
                                    blurRadius: 14 + p * 6,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.bolt_rounded,
                                color: accent,
                                size: 20,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (b) => LinearGradient(
                                  colors: [accent, LauncherColors.accentSoft],
                                ).createShader(b),
                                child: Text(
                                  'GOD MODE',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ),
                              Text(
                                _godOn
                                    ? 'Omniscient • All 6 engines'
                                    : 'Tap to become god, ${WaifuProfiles.currentPetName}',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _godOn,
                          onChanged: (_) => _toggleGod(),
                          activeColor: accent,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // God score hero
                        PremiumGlassCard(
                          accentColor: scoreColor,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    color: scoreColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'GOD SCORE',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (_loading)
                                    const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white54,
                                      ),
                                    )
                                  else
                                    Text(
                                      '${score.toStringAsFixed(0)}/100',
                                      style: GoogleFonts.orbitron(
                                        color: scoreColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 110,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _rotateCtrl,
                                      builder: (_, _) => Transform.rotate(
                                        angle: _rotateCtrl.value * 2 * 3.14159,
                                        child: Container(
                                          width: 92,
                                          height: 92,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: scoreColor.withValues(
                                                alpha: 0.14,
                                              ),
                                              width: 1,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 88,
                                      height: 88,
                                      child: CircularProgressIndicator(
                                        value: (score / 100).clamp(0, 1),
                                        strokeWidth: 6,
                                        backgroundColor: Colors.white
                                            .withValues(alpha: 0.06),
                                        valueColor: AlwaysStoppedAnimation(
                                          scoreColor,
                                        ),
                                        strokeCap: StrokeCap.round,
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${score.toStringAsFixed(0)}',
                                          style: GoogleFonts.orbitron(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          _godOn ? 'GOD' : 'MORTAL',
                                          style: GoogleFonts.outfit(
                                            color: scoreColor,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_report != null)
                                Text(
                                  _report!.aiSummary,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 12,
                                    height: 1.4,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // 6 engines grid
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.35,
                          children: [
                            _engineTile(
                              'Why',
                              _report?.why?.summary ?? 'No drain',
                              _report?.why?.hasDrain ?? false
                                  ? Colors.orangeAccent
                                  : Colors.greenAccent,
                              Icons.psychology_rounded,
                            ),
                            _engineTile(
                              'Life Search',
                              '${_report?.lifeHits.length ?? 0} hits',
                              Colors.cyanAccent,
                              Icons.travel_explore_rounded,
                            ),
                            _engineTile(
                              'Time Machine',
                              _report?.timeDiff == null
                                  ? 'No changes'
                                  : '+${_report!.timeDiff!['added'] ?? 0}',
                              Colors.purpleAccent,
                              Icons.history_rounded,
                            ),
                            _engineTile(
                              'DLP',
                              '${_report?.dlpFindings.length ?? 0} leaks',
                              (_report?.dlpFindings.isNotEmpty ?? false)
                                  ? Colors.redAccent
                                  : Colors.greenAccent,
                              Icons.shield_rounded,
                            ),
                            _engineTile(
                              'Internet',
                              _report?.internet?.overall.name ?? '—',
                              _report?.internet?.overall ==
                                      DiagnosisStatus.online
                                  ? Colors.greenAccent
                                  : Colors.orangeAccent,
                              Icons.wifi_tethering_rounded,
                            ),
                            _engineTile(
                              'Battery',
                              _report?.batteryWhatIf?.summary ?? '—',
                              Colors.amberAccent,
                              Icons.battery_charging_full_rounded,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // God actions
                        PremiumGlassCard(
                          accentColor: accent,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'GOD ACTIONS',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _godAction(
                                'Prepare My Day',
                                '${WaifuProfiles.current.name} prepares all files/notes/calendar',
                                Icons.rocket_launch_rounded,
                                accent,
                                () async {
                                  final r = await GodEngine.instance
                                      .handleGodCommand('prepare my day');
                                  if (mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          r,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white,
                                          ),
                                        ),
                                        backgroundColor: LauncherColors.surface,
                                      ),
                                    );
                                },
                              ),
                              const SizedBox(height: 8),
                              _godAction(
                                'Diagnose All',
                                'Run 6 engines in parallel',
                                Icons.healing_rounded,
                                accent,
                                _refresh,
                              ),
                              const SizedBox(height: 8),
                              _godAction(
                                'Scan Leaks Now',
                                'DLP deep scan',
                                Icons.shield_rounded,
                                Colors.redAccent,
                                () async {
                                  await GodEngine.instance.handleGodCommand(
                                    'leak',
                                  );
                                  await _refresh();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _engineTile(String title, String value, Color c, IconData icon) =>
      PremiumGlassCard(
        accentColor: c,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: c, size: 16),
                ),
                const Spacer(),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 6),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );

  Widget _godAction(
    String t,
    String s,
    IconData i,
    Color c,
    VoidCallback onTap,
  ) => GestureDetector(
    onTap: () {
      HapticGate.run(HapticFeedback.mediumImpact);
      onTap();
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.withValues(alpha: 0.12), c.withValues(alpha: 0.04)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(i, color: c, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  s,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: Colors.white.withValues(alpha: 0.3),
            size: 14,
          ),
        ],
      ),
    ),
  );
}

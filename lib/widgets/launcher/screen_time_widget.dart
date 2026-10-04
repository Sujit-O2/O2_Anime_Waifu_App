import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/app_icon.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ScreenTimeTrackerWidget extends StatefulWidget {
  const ScreenTimeTrackerWidget({super.key});

  @override
  State<ScreenTimeTrackerWidget> createState() =>
      _ScreenTimeTrackerWidgetState();
}

class _ScreenTimeTrackerWidgetState extends State<ScreenTimeTrackerWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;

  static const List<Color> _appColors = [
    LauncherColors.red,
    Color(0xFFE11D48),
    LauncherColors.gold,
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    LauncherColors.secondary,
    Color(0xFFEC4899),
    LauncherColors.cyan,
    Color(0xFF14B8A6),
    Color(0xFFF97316),
    Color(0xFFA855F7),
    Color(0xFF22C55E),
  ];

  UsageStatsData _data = UsageStatsData.empty();
  bool _loading = true;
  bool _expanded = false;
  bool _bridgeFailed = false;
  Map<String, int> _goals = {};

  @override
  void initState() {
    super.initState();
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.addObserver(this);
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _loadGoals();
    _loadData();
  }

  Future<void> _loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('screen_time_goals') ?? '{}';
    final decoded = Map<String, dynamic>.from(
      const JsonDecoder().convert(raw) as Map,
    );
    setState(() {
      _goals = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    });
  }

  Future<void> _saveGoals() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'screen_time_goals', const JsonEncoder().convert(_goals));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadData();
  }

  Future<void> _loadData() async {
    try {
      final data = await // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.getUsageStats();
      if (!mounted) return;
      if (data.hasPermission || data.todayMs > 0 || data.apps.isNotEmpty) {
        setState(() {
          _data = data;
          _loading = false;
          _bridgeFailed = false;
        });
        _controller.forward(from: 0);
      } else {
        setState(() {
          _bridgeFailed = false;
          _loading = false;
          _data = data;
        });
      }
    } catch (_, st) {
      if (mounted) {
        setState(() {
          _loading = false;
          _bridgeFailed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    // TODO(Architecture): Migrate WidgetsBinding.instance to DI
WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  List<String> get _dayLabels {
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now();
    return List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return names[d.weekday - 1];
    });
  }

  String _fmtDuration(int ms) {
    final totalMin = ms ~/ 60000;
    if (totalMin < 1) return '<1m';
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  void _showGoalPicker(String packageName, String appName, int currentMs) {
    final currentGoal = _goals[packageName] ?? 60;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GoalPickerSheet(
        appName: appName,
        currentMs: currentMs,
        currentGoalMin: currentGoal,
        onSave: (minutes) {
          setState(() {
            _goals[packageName] = minutes;
          });
          _saveGoals();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.pink,
      child: _loading
          ? _buildLoading()
          : _bridgeFailed
              ? _buildBridgeError()
              : !_data.hasPermission
                  ? _buildPermissionPrompt()
                  : _buildContent(),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        const GlassCardHeader(
          title: 'SCREEN TIME',
          icon: Icons.screen_lock_portrait_rounded,
          accentColor: Color(0xFFEC4899),
        ),
        const Spacer(),
        Text(
          '${_data.weeklyHours.toStringAsFixed(1)}h / wk',
          style: GoogleFonts.orbitron(
            color: const Color(0xFFEC4899).withValues(alpha: 0.70),
            fontSize: LauncherWidgetSpacing.fontSmall,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBridgeError() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: LauncherWidgetSpacing.large),
        Center(
          child: Icon(Icons.cloud_off_rounded,
              color: Colors.white.withValues(alpha: 0.35),
              size: LauncherWidgetSpacing.iconContainerLarge),
        ),
        const SizedBox(height: LauncherWidgetSpacing.small),
        Center(
          child: Text(
            'Usage stats unavailable',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.50),
              fontSize: LauncherWidgetSpacing.fontMedium,
            ),
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.tiny),
        Center(
          child: GestureDetector(
            onTap: () {
              setState(() => _loading = true);
              _loadData();
            },
            child: Text(
              'Tap to retry',
              style: GoogleFonts.outfit(
                color: const Color(0xFFEC4899).withValues(alpha: 0.70),
                fontSize: LauncherWidgetSpacing.fontSmall,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.tiny),
      ],
    );
  }

  Widget _buildLoading() {
    return SizedBox(
      height: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const Spacer(),
          Center(
            child: SizedBox(
              width: LauncherWidgetSpacing.iconContainerMedium,
              height: LauncherWidgetSpacing.iconContainerMedium,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(
                  const Color(0xFFEC4899).withValues(alpha: 0.60),
                ),
              ),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildPermissionPrompt() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: LauncherWidgetSpacing.large),
        Center(
          child: Icon(
            Icons.bar_chart_rounded,
            color: const Color(0xFFEC4899).withValues(alpha: 0.50),
            size: LauncherWidgetSpacing.iconContainerLarge,
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.medium),
        Text(
          'See your real screen time',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.80),
            fontSize: LauncherWidgetSpacing.fontSubtitle,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.tiny),
        Text(
          'Grant Usage Access to track daily usage and your most-used apps.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.40),
            fontSize: LauncherWidgetSpacing.fontMedium,
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.medium),
        Center(
          child: GestureDetector(
            onTap: () {
              HapticGate.run(HapticFeedback.lightImpact);
              // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.openUsageAccessSettings();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEC4899), LauncherColors.secondary],
                ),
                borderRadius:
                    BorderRadius.circular(LauncherWidgetSpacing.radiusLarge),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEC4899).withValues(alpha: 0.30),
                    blurRadius: 12,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Text(
                'Grant Access',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: LauncherWidgetSpacing.fontBody,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.tiny),
      ],
    );
  }

  Widget _buildContent() {
    final apps = _data.apps;
    final visibleApps = _expanded ? apps : apps.take(4).toList();
    final maxDaily = _data.dailyMs.fold<int>(0, math.max);
    final labels = _dayLabels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        const SizedBox(height: LauncherWidgetSpacing.medium),

        // ── Today's total ─────────────────────────────────────────────────
        Center(
          child: Text(
            '${_fmtDuration(_data.todayMs)} today',
            style: GoogleFonts.orbitron(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: LauncherWidgetSpacing.fontLarge,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: LauncherWidgetSpacing.medium),

        // ── Weekly bar chart ──────────────────────────────────────────────
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_controller.value);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final isToday = i == 6;
                final ratio =
                    maxDaily > 0 ? _data.dailyMs[i] / maxDaily : 0.0;
                final height = ratio * 50 * t;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 14,
                      height: height.clamp(0.0, 50),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: isToday
                              ? [
                                  const Color(0xFFEC4899),
                                  LauncherColors.secondary,
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.15),
                                  Colors.white.withValues(alpha: 0.06),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: isToday
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFEC4899)
                                      .withValues(alpha: 0.30),
                                  blurRadius: 6,
                                  spreadRadius: -2,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(height: LauncherWidgetSpacing.tiny),
                    Text(
                      labels[i],
                      style: GoogleFonts.outfit(
                        color: isToday
                            ? const Color(0xFFEC4899).withValues(alpha: 0.80)
                            : Colors.white.withValues(alpha: 0.30),
                        fontSize: LauncherWidgetSpacing.fontTiny,
                        fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }),
            );
          },
        ),
        const SizedBox(height: LauncherWidgetSpacing.medium),

        // ── App list ─────────────────────────────────────────────────────
        if (apps.isEmpty)
          Center(
            child: Text(
              'No app usage recorded today yet',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.35),
                fontSize: LauncherWidgetSpacing.fontMedium,
              ),
            ),
          )
        else ...[
          ...visibleApps.asMap().entries.map((entry) {
            final idx = entry.key;
            final app = entry.value;
            final color = _appColors[idx % _appColors.length];
            final fraction =
                _data.todayMs > 0 ? app.ms / _data.todayMs : 0.0;
            final goalMin = _goals[app.packageName];
            final exceeded =
                goalMin != null && app.ms > goalMin * 60000;
            final nearLimit =
                goalMin != null && app.ms > goalMin * 60000 * 0.8;

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () =>
                  _showGoalPicker(app.packageName, app.name, app.ms),
              child: Padding(
                padding: const EdgeInsets.only(
                    bottom: LauncherWidgetSpacing.itemSpacing - 1),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      child: Text(
                        '${idx + 1}',
                        style: GoogleFonts.orbitron(
                          color: color.withValues(alpha: 0.70),
                          fontSize: LauncherWidgetSpacing.fontTiny,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AppIcon(
                      name: app.name,
                      packageName: app.packageName,
                      size: LauncherWidgetSpacing.iconMedium,
                      borderRadius: 5,
                    ),
                    const SizedBox(width: LauncherWidgetSpacing.small),
                    Expanded(
                      child: Text(
                        app.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.70),
                          fontSize: LauncherWidgetSpacing.fontMedium,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (goalMin != null) ...[
                      const SizedBox(
                          width: LauncherWidgetSpacing.tiny),
                      Icon(
                        exceeded
                            ? Icons.warning_amber_rounded
                            : nearLimit
                                ? Icons.timer_rounded
                                : Icons.flag_rounded,
                        size: LauncherWidgetSpacing.fontMedium,
                        color: exceeded
                            ? LauncherColors.red
                            : nearLimit
                                ? LauncherColors.gold
                                : Colors.white38,
                      ),
                    ],
                    const SizedBox(
                        width: LauncherWidgetSpacing.small - 2),
                    Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: fraction.clamp(0.02, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                exceeded
                                    ? LauncherColors.red
                                    : color,
                                exceeded
                                    ? LauncherColors.red
                                        .withValues(alpha: 0.50)
                                    : color.withValues(alpha: 0.50),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LauncherWidgetSpacing.small),
                    SizedBox(
                      width: 46,
                      child: Text(
                        _fmtDuration(app.ms),
                        textAlign: TextAlign.right,
                        style: GoogleFonts.orbitron(
                          color: exceeded
                              ? LauncherColors.red.withValues(alpha: 0.90)
                              : color.withValues(alpha: 0.80),
                          fontSize: LauncherWidgetSpacing.fontTiny,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          if (apps.length > 4)
            Center(
              child: GestureDetector(
                onTap: () {
                  HapticGate.run(HapticFeedback.lightImpact);
                  setState(() => _expanded = !_expanded);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.only(top: LauncherWidgetSpacing.tiny),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _expanded
                            ? 'Show less'
                            : 'Show all ${apps.length} apps',
                        style: GoogleFonts.outfit(
                          color: const Color(0xFFEC4899)
                              .withValues(alpha: 0.70),
                          fontSize: LauncherWidgetSpacing.fontSmall,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: const Color(0xFFEC4899)
                            .withValues(alpha: 0.70),
                        size: LauncherWidgetSpacing.iconMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          Padding(
            padding:
                const EdgeInsets.only(top: LauncherWidgetSpacing.small),
            child: Text(
              'Tap any app to set a daily time limit',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.25),
                fontSize: LauncherWidgetSpacing.fontTiny,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Goal Picker Sheet ──────────────────────────────────────────────────────

class _GoalPickerSheet extends StatefulWidget {
  final String appName;
  final int currentMs;
  final int currentGoalMin;
  final ValueChanged<int> onSave;

  const _GoalPickerSheet({
    required this.appName,
    required this.currentMs,
    required this.currentGoalMin,
    required this.onSave,
  });

  @override
  State<_GoalPickerSheet> createState() => _GoalPickerSheetState();
}

class _GoalPickerSheetState extends State<_GoalPickerSheet> {
  late double _value;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _value = widget.currentGoalMin.toDouble();
    _controller =
        TextEditingController(text: widget.currentGoalMin.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = _value ~/ 60;
    final m = (_value % 60).toInt();
    final label = h > 0 ? '${h}h ${m}m' : '${m}m';

    return Container(
      margin: const EdgeInsets.all(LauncherWidgetSpacing.large),
      padding: const EdgeInsets.all(LauncherWidgetSpacing.xlarge),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LauncherColors.surface.withValues(alpha: 0.98),
            const Color(0xFF0D0A14).withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFEC4899).withValues(alpha: 0.15),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Daily limit for ${widget.appName}',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: LauncherWidgetSpacing.fontSubtitle,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.tiny),
          Text(
            'Currently: ${widget.currentMs > 0 ? '${widget.currentMs ~/ 60000}m used today' : 'No usage yet'}',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.40),
              fontSize: LauncherWidgetSpacing.fontMedium,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.xlarge),
          Text(
            label,
            style: GoogleFonts.orbitron(
              color: const Color(0xFFEC4899),
              fontSize: LauncherWidgetSpacing.fontLarge * 2.25,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: LauncherWidgetSpacing.large),
          Slider(
            value: _value,
            min: 5,
            max: 480,
            divisions: 95,
            activeColor: const Color(0xFFEC4899),
            inactiveColor: Colors.white.withValues(alpha: 0.10),
            onChanged: (v) {
              setState(() {
                _value = v.roundToDouble();
                _controller.text = _value.toInt().toString();
              });
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('5m',
                  style: GoogleFonts.outfit(
                      fontSize: LauncherWidgetSpacing.fontSmall,
                      color: Colors.white38)),
              Text('8h',
                  style: GoogleFonts.outfit(
                      fontSize: LauncherWidgetSpacing.fontSmall,
                      color: Colors.white38)),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.large),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: LauncherWidgetSpacing.medium),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                          LauncherWidgetSpacing.radiusLarge),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10)),
                    ),
                    child: Center(
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.50),
                          fontSize: LauncherWidgetSpacing.fontSubtitle,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.medium),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    widget.onSave(_value.toInt());
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: LauncherWidgetSpacing.medium),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFEC4899),
                          LauncherColors.secondary
                        ],
                      ),
                      borderRadius: BorderRadius.circular(
                          LauncherWidgetSpacing.radiusLarge),
                    ),
                    child: Center(
                      child: Text(
                        'Set limit',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: LauncherWidgetSpacing.fontSubtitle,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

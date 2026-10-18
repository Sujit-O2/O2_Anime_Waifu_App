// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/battery/battery_simulator_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

// X1: readable helpers extracted from nested ternaries (pure, testable).
String simAccuracyKind(bool isAccurate) => isAccurate ? 'model' : 'heuristic';
String simHistoryNote(bool isAccurate) =>
    isAccurate ? 'accurate' : 'needs 3d history';
double simResultProgress(double deltaHours, int horizonH) =>
    (deltaHours.abs() / horizonH).clamp(0.0, 1.0);
double simBarFill(double avgDrain, double saving, double h) =>
    (100 - (avgDrain - saving) * h).clamp(0.0, 100.0);

class SimulatorPage extends StatefulWidget {
  const SimulatorPage({super.key});
  @override
  State<SimulatorPage> createState() => _SimulatorPageState();
}

class _SimulatorPageState extends State<SimulatorPage> {
  bool _bt = true;
  bool _gps = true;
  double _brightness = 0.7;
  WhatIfResult? _result;
  BatterySimStatus? _status;
  bool _loading = true;

  // X6: debounce slider spam.
  Timer? _sliderDebounce;
  double _pendingBrightness = 0.7;
  // X8: cache MediaQuery top padding (no per-build tree recalculation).
  double? _topPad;
  // X9: snapshot of actual device status for "Reset to Current".
  bool? _initialBt;
  bool? _initialGps;
  double? _initialBrightness;
  // X11: user-selectable horizon (was hardcoded 24h).
  int _horizonH = 24;
  // X5: locale-aware decimal formatting.
  late final NumberFormat _pctFmt = NumberFormat.decimalPatternDigits(
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _topPad ??= MediaQuery.paddingOf(context).top;
  }

  @override
  void dispose() {
    _sliderDebounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await BatterySimulatorService.instance.getStatus();
    if (mounted) {
      setState(() {
        _status = s;
        _loading = false;
        // X9/X10: capture device baseline once; null status stays null-safe.
        _initialBt ??= _bt;
        _initialGps ??= _gps;
        _initialBrightness ??= _brightness;
      });
    }
  }

  // X2: heavy regression already runs in an isolate inside
  // BatterySimulatorService (_regressionIsolate); the screen only does
  // O(horizon) bar math here — never model fitting on the UI thread.
  Future<void> _simulate() async {
    // X23 (shared gate): HapticGate honors the persisted haptic preference.
    HapticGate.run(HapticFeedback.mediumImpact);
    setState(() => _loading = true);
    final r = await BatterySimulatorService.instance.simulateWhatIf(
      feature: SimFeature.bluetooth,
      fromValue: _bt ? 1 : 0,
      toValue: 0,
    );
    if (mounted)
      setState(() {
        _result = r;
        _loading = false;
      });
  }

  void _resetToCurrent() {
    HapticGate.run(HapticFeedback.selectionClick);
    setState(() {
      if (_initialBt != null) _bt = _initialBt!;
      if (_initialGps != null) _gps = _initialGps!;
      if (_initialBrightness != null) {
        _brightness = _initialBrightness!;
        _pendingBrightness = _brightness;
      }
      _result = null;
    });
  }

  void _onBrightnessChanged(double v) {
    // X6: debounce — update label cheaply, commit state after settle.
    _pendingBrightness = v;
    _sliderDebounce?.cancel();
    _sliderDebounce = Timer(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _brightness = _pendingBrightness);
    });
  }

  @override
  Widget build(BuildContext context) {
    // X12: semantic color tokens instead of raw border colors.
    const accent = LauncherColors.gold;
    const okAccent = LauncherColors.green;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            SizedBox(
              height: (_topPad ?? MediaQuery.paddingOf(context).top) + 12,
            ),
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
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: LauncherColors.glassStrong(accent),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    // X13: tooltips explain each icon.
                    Tooltip(
                      message: 'Battery simulation status',
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: LauncherColors.glass(accent),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: LauncherColors.glassStrong(accent),
                            width: 0.8,
                          ),
                        ),
                        child: Icon(
                          Icons.battery_charging_full_rounded,
                          color: accent,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // X7: Flexible/Wrap for narrow devices.
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BATTERY SIMULATOR',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          Text(
                            'What-if • +45 min?',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Close simulator',
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.close_rounded,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PremiumGlassCard(
                      accentColor: accent,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Tooltip(
                                message: 'Simulated savings preview',
                                child: Icon(
                                  Icons.lightbulb_rounded,
                                  color: accent,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'WHAT-IF',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              // X10: null-safe sample count.
                              if (_status != null)
                                Text(
                                  '${_status!.snapshotCount} samples',
                                  style: GoogleFonts.orbitron(
                                    color: accent.withValues(alpha: 0.7),
                                    fontSize: 10,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _toggleRow(
                            'Bluetooth',
                            _bt,
                            (v) => setState(() => _bt = v),
                            accent,
                          ),
                          const SizedBox(height: 8),
                          _toggleRow(
                            'GPS',
                            _gps,
                            (v) => setState(() => _gps = v),
                            accent,
                          ),
                          const SizedBox(height: 8),
                          // X7: Wrap so label + value never overflow on small screens.
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              Tooltip(
                                message: 'Simulated screen brightness',
                                child: Icon(
                                  Icons.brightness_6_rounded,
                                  color: Colors.white.withValues(alpha: 0.5),
                                  size: 16,
                                ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(minWidth: 80),
                                child: Text(
                                  'Brightness',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Text(
                                '${(_brightness * 100).toInt()}%',
                                style: GoogleFonts.outfit(
                                  color: accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: _brightness,
                            min: 0.2,
                            max: 1.0,
                            activeColor: accent,
                            inactiveColor: Colors.white12,
                            onChanged: _onBrightnessChanged,
                          ),
                          // X11: selectable horizon.
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              Text(
                                'Horizon',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                              DropdownButton<int>(
                                value: _horizonH,
                                dropdownColor: const Color(0xFF1A1025),
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                                items: const [6, 12, 24, 48]
                                    .map(
                                      (h) => DropdownMenuItem(
                                        value: h,
                                        child: Text('${h}h'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _horizonH = v);
                                },
                              ),
                              // X9: reset sliders to actual device status.
                              TextButton.icon(
                                onPressed: (_initialBt == null)
                                    ? null
                                    : _resetToCurrent,
                                icon: const Icon(
                                  Icons.restart_alt_rounded,
                                  size: 14,
                                ),
                                label: Text(
                                  'Reset to Current',
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _simulate,
                              icon: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                              ),
                              label: Text(
                                'Simulate BT OFF',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // X4+X14: animated + dismissible result card.
                    if (_result != null)
                      Dismissible(
                        key: ValueKey('sim-result-${_result.hashCode}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => setState(() => _result = null),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Colors.redAccent.withValues(alpha: 0.15),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                          ),
                        ),
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: PremiumGlassCard(
                              key: ValueKey(_result.hashCode),
                              accentColor: okAccent,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _result!.summary,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // X1+X5: readable helpers + locale-aware decimals.
                                  Text(
                                    'Saving ${_pctFmt.format(_result!.savingPerHour)}%/h • ${simAccuracyKind(_result!.isAccurate)} • ${simHistoryNote(_result!.isAccurate)}',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: simResultProgress(
                                        _result!.deltaHours,
                                        _horizonH,
                                      ),
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                      valueColor: const AlwaysStoppedAnimation(
                                        LauncherColors.green,
                                      ),
                                      minHeight: 6,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    height: 36,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.04,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.06,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: List.generate(_horizonH, (i) {
                                        final h = i / _horizonH;
                                        final remWithSave = simBarFill(
                                          _result!.avgDrainPerHour,
                                          _result!.savingPerHour,
                                          h,
                                        );
                                        return Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 1,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: Colors.white
                                                          .withValues(
                                                            alpha: 0.06,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            1,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Container(
                                                  height:
                                                      2 +
                                                      (remWithSave / 100) * 10,
                                                  decoration: BoxDecoration(
                                                    color: LauncherColors.green
                                                        .withValues(alpha: 0.7),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          1,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$_horizonH-h horizon • green = with saving • swipe to dismiss',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.35,
                                      ),
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_loading && _result == null)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(color: accent),
                        ),
                      ),
                    // X10: graceful null-status fallback (no crash, clear message).
                    if (!_loading && _status == null)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Row(
                          children: [
                            Tooltip(
                              message: 'No battery data',
                              child: Icon(
                                Icons.battery_unknown_rounded,
                                color: Colors.white.withValues(alpha: 0.5),
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'No battery data yet — grant permissions and reopen this screen.',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!_loading && _status != null && !_status!.isAccurate)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orangeAccent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.orangeAccent.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Tooltip(
                              message: 'Heuristic estimate',
                              child: Icon(
                                Icons.info_outline_rounded,
                                color: Colors.orangeAccent,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Needs 3 days history for accurate model — showing heuristic',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 11,
                                ),
                              ),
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
    );
  }

  Widget _toggleRow(
    String label,
    bool v,
    ValueChanged<bool> onChanged,
    Color accent,
  ) => Row(
    children: [
      // X7: Flexible prevents overflow; X3: localized semantic Switch labels.
      Flexible(
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 13,
          ),
        ),
      ),
      Semantics(
        label: label,
        toggled: v,
        child: Switch(value: v, onChanged: onChanged, activeColor: accent),
      ),
    ],
  );
}

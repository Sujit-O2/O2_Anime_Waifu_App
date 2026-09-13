// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/battery/battery_simulator_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';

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

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final s = await BatterySimulatorService.instance.getStatus();
    if (mounted) setState(() { _status = s; _loading = false; });
  }

  Future<void> _simulate() async {
    HapticFeedback.mediumImpact();
    setState(() => _loading = true);
    final r = await BatterySimulatorService.instance.simulateWhatIf(feature: SimFeature.bluetooth, fromValue: _bt ? 1 : 0, toValue: 0);
    if (mounted) setState(() { _result = r; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFFC107);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 12),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.04)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: accent.withValues(alpha: 0.14), width: 0.9)), child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12), border: Border.all(color: accent.withValues(alpha: 0.18), width: 0.8)), child: Icon(Icons.battery_charging_full_rounded, color: accent, size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('BATTERY SIMULATOR', style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              Text('What-if • +45 min?', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.55), fontSize: 11)),
            ])),
            IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: Colors.white.withValues(alpha: 0.7))),
          ]))),
          Expanded(child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              PremiumGlassCard(
                accentColor: accent,
                child: Column( children: [
                  Row(children: [
                    Icon(Icons.lightbulb_rounded, color: accent, size: 16),
                    const SizedBox(width: 8),
                    Text('WHAT-IF', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.55), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
                    const Spacer(),
                    if (_status != null) Text('${_status!.snapshotCount} samples', style: GoogleFonts.orbitron(color: accent.withValues(alpha: 0.7), fontSize: 10)),
                  ]),
                  const SizedBox(height: 12),
                  _toggleRow('Bluetooth', _bt, (v) => setState(() => _bt = v), accent),
                  const SizedBox(height: 8),
                  _toggleRow('GPS', _gps, (v) => setState(() => _gps = v), accent),
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(Icons.brightness_6_rounded, color: Colors.white.withValues(alpha: 0.5), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Brightness', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7), fontSize: 12))),
                    Text('${(_brightness*100).toInt()}%', style: GoogleFonts.outfit(color: accent, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                  Slider(value: _brightness, min: 0.2, max: 1.0, activeColor: accent, inactiveColor: Colors.white12, onChanged: (v) => setState(() => _brightness = v)),
                  const SizedBox(height: 8),
                  SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: _simulate, icon: const Icon(Icons.auto_awesome_rounded, size: 16), label: Text('Simulate BT OFF', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)), style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
                ]),
              ),
              const SizedBox(height: 12),
              if (_result != null) PremiumGlassCard(
                accentColor: Colors.greenAccent,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_result!.summary, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('Saving ${(_result!.savingPerHour).toStringAsFixed(2)}%/h • ${_result!.isAccurate ? 'model' : 'heuristic'} • ${(_result!.isHeuristic ? 'needs 3d history' : 'accurate')}', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
                  const SizedBox(height: 8),
                  ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: (_result!.deltaHours.abs() / 3).clamp(0, 1), backgroundColor: Colors.white.withValues(alpha: 0.08), valueColor: const AlwaysStoppedAnimation(Colors.greenAccent), minHeight: 6)),
                  const SizedBox(height: 10),
                  Container(height: 36, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),                   child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: List.generate(24, (i) {
                    final h = i / 24;
                    final drain = _result!.avgDrainPerHour * (1 - h * 0.12);
                    final save = _result!.savingPerHour;
                    final remWithSave = (100 - (drain - save) * h).clamp(0, 100);
                    return Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Expanded(child: Container(decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(1)))),
                      const SizedBox(height: 2),
                      Container(height: 2 + (remWithSave / 100) * 10, decoration: BoxDecoration(color: Colors.greenAccent.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(1))),
                    ])));
                  }))),
                  const SizedBox(height: 4),
                  Text('24h horizon • green = with saving', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.35), fontSize: 9)),
                ]),
              ),
              if (_loading && _result == null) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator(color: accent))),
              if (!_loading && _status != null && !_status!.isAccurate)
                Container(margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.orangeAccent.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.18))), child: Row(children: [Icon(Icons.info_outline_rounded, color: Colors.orangeAccent, size: 16), const SizedBox(width: 8), Expanded(child: Text('Needs 3 days history for accurate model — showing heuristic', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7), fontSize: 11)))])),
            ]),
          )),
        ]),
      ),
    );
  }

  Widget _toggleRow(String label, bool v, ValueChanged<bool> onChanged, Color accent) => Row(children: [
    Expanded(child: Text(label, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.8), fontSize: 13))),
    Switch(value: v, onChanged: onChanged, activeColor: accent),
  ]);
}

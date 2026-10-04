// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/network/internet_doctor_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class InternetDoctorPage extends StatefulWidget {
  const InternetDoctorPage({super.key});
  @override
  State<InternetDoctorPage> createState() => _InternetDoctorPageState();
}

class _InternetDoctorPageState extends State<InternetDoctorPage> {
  InternetDiagnosis? _diag;
  bool _loading = false;
  final List<InternetDiagnosis> _history = [];

  Future<void> _diagnose() async {
    HapticFeedback.mediumImpact();
    setState(() => _loading = true);
    final d = await InternetDoctorService.instance.diagnose();
    if (mounted) setState(() { _diag = d; _history.insert(0, d); _loading = false; });
  }

  @override
  void initState() { super.initState(); _diagnose(); }

  @override
  Widget build(BuildContext context) {
    const accent = LauncherColors.cyan;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 12),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.04)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: accent.withValues(alpha: 0.14), width: 0.9)), child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12), border: Border.all(color: accent.withValues(alpha: 0.18), width: 0.8)), child: Icon(Icons.wifi_tethering_rounded, color: accent, size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('INTERNET DOCTOR', style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              Text('Phone → Internet path', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.55), fontSize: 11)),
            ])),
            IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: Colors.white.withValues(alpha: 0.7))),
          ]))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: _loading ? null : _diagnose, icon: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.healing_rounded, size: 16), label: Text(_loading ? 'Diagnosing…' : 'Diagnose Now', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)), style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))))),
          const SizedBox(height: 12),
          Expanded(child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_diag != null) PremiumGlassCard(
                accentColor: _diag!.overall == DiagnosisStatus.online ? Colors.greenAccent : _diag!.overall == DiagnosisStatus.degraded ? Colors.orangeAccent : Colors.redAccent,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(_diag!.overall == DiagnosisStatus.online ? Icons.check_circle_rounded : Icons.warning_rounded, color: _diag!.overall == DiagnosisStatus.online ? Colors.greenAccent : Colors.orangeAccent, size: 16),
                    const SizedBox(width: 8),
                    Text(_diag!.overall.name.toUpperCase(), style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    Text('${_diag!.totalDuration.inMilliseconds}ms', style: GoogleFonts.orbitron(color: Colors.white.withValues(alpha: 0.5), fontSize: 10)),
                  ]),
                  const SizedBox(height: 8),
                  Text(_diag!.summary, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, height: 1.4)),
                ]),
              ),
              if (_diag != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
                    child: Row(
                      children: List.generate(_diag!.hops.length * 2 - 1, (i) {
                        if (i.isEven) {
                          final h = _diag!.hops[i ~/ 2];
                          final c = h.status == HopStatus.ok ? Colors.greenAccent : h.status == HopStatus.warning ? Colors.orangeAccent : h.status == HopStatus.failed ? Colors.redAccent : Colors.white24;
                          return Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 6)])),
                            const SizedBox(height: 4),
                            Text(h.label.substring(0, 3), style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.6), fontSize: 8), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ]);
                        } else {
                          final left = _diag!.hops[i ~/ 2];
                          final right = _diag!.hops[(i ~/ 2) + 1];
                          final lc = left.status == HopStatus.failed || right.status == HopStatus.failed ? Colors.redAccent.withValues(alpha: 0.5) : Colors.greenAccent.withValues(alpha: 0.3);
                          return Expanded(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(color: lc, borderRadius: BorderRadius.circular(1))));
                        }
                      }),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (_diag != null) ..._diag!.hops.map((h) {
                final c = h.status == HopStatus.ok ? Colors.greenAccent : h.status == HopStatus.warning ? Colors.orangeAccent : h.status == HopStatus.failed ? Colors.redAccent : Colors.white24;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: 0.18))),
                  child: Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 6)])),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.label, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(h.details ?? h.error ?? '', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 10), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ])),
                    if (h.latencyMs != null) Text('${h.latencyMs}ms', style: GoogleFonts.orbitron(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                );
              }),
            ]),
          )),
        ]),
      ),
    );
  }
}

import 'package:anime_waifu/widgets/list_skeleton.dart';
// ignore_for_file: prefer_const_constructors, prefer_const_declarations
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/security/personal_dlp_service.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';

class PersonalDlpPage extends StatefulWidget {
  const PersonalDlpPage({super.key});
  @override
  State<PersonalDlpPage> createState() => _PersonalDlpPageState();
}

class _PersonalDlpPageState extends State<PersonalDlpPage> {
  List<dynamic> _findings = [];
  bool _loading = true;
  bool _optIn = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    await PersonalDlpService.instance.init();
    final opt = PersonalDlpService.instance.isOptIn;
    final f = await PersonalDlpService.instance.getFindings(limit: 100);
    if (mounted) setState(() { _optIn = opt; _findings = f; _loading = false; });
  }

  Future<void> _toggleOpt(bool v) async {
    HapticFeedback.mediumImpact();
    await PersonalDlpService.instance.setOptIn(v);
    await _load();
  }

  Future<void> _scanNow() async {
    HapticFeedback.mediumImpact();
    setState(() => _loading = true);
    await PersonalDlpService.instance.scanNow();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    const accent = LauncherColors.red;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Column(children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 12),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.04)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: accent.withValues(alpha: 0.14), width: 0.9)), child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12), border: Border.all(color: accent.withValues(alpha: 0.18), width: 0.8)), child: Icon(Icons.shield_rounded, color: accent, size: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PERSONAL DLP', style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
              Text('Leak detector', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.55), fontSize: 11)),
            ])),
            Switch(value: _optIn, onChanged: _toggleOpt, activeColor: accent),
          ]))),
          Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: Row(children: [
            Expanded(child: PremiumGlassCard(accentColor: accent, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PROTECTION', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2)),
              const SizedBox(height: 6),
              Text(_optIn ? 'Active — scanning screenshots' : 'Disabled — enable to protect', style: GoogleFonts.outfit(color: _optIn ? Colors.greenAccent : Colors.white.withValues(alpha: 0.6), fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('Never logs raw secrets — only type + hash', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.35), fontSize: 10)),
            ]))),
            const SizedBox(width: 10),
            GestureDetector(onTap: _scanNow, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [LauncherColors.red, LauncherColors.secondary]), borderRadius: BorderRadius.circular(14)), child: Icon(Icons.search_rounded, color: Colors.white, size: 20))),
          ])),
          if (_findings.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
                child: Row(children: [
                  Icon(Icons.analytics_rounded, color: accent.withValues(alpha: 0.7), size: 12),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${_findings.length} total • critical:${_findings.where((e) { try { return (e as dynamic).severity == 'critical'; } catch (_) { return (e as Map)['severity'] == 'critical'; } }).length} high:${_findings.where((e) { try { return (e as dynamic).severity == 'high'; } catch (_) { return false; } }).length}', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.6), fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          Expanded(child: _loading ? const ListSkeleton() : _findings.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.verified_user_rounded, color: Colors.greenAccent.withValues(alpha: 0.6), size: 48),
            const SizedBox(height: 12),
            Text('No leaks found', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.7), fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('You\'re safe, ${WaifuProfiles.currentPetName} ♡', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
          ])) : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), physics: const BouncingScrollPhysics(), itemCount: _findings.length, itemBuilder: (_, i) {
            final f = _findings[i] as dynamic;
            final type = (f as dynamic).type?.toString() ?? f['type']?.toString() ?? 'unknown';
            final sev = (f as dynamic).severity?.toString() ?? f['severity']?.toString() ?? 'medium';
            final sevColor = sev == 'critical' ? Colors.redAccent : sev == 'high' ? Colors.orangeAccent : Colors.amberAccent;
            return PremiumGlassCard(
              accentColor: sevColor,
              child: Row(children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(color: sevColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: Icon(Icons.warning_rounded, color: sevColor, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(type, style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${f is Map ? f['source'] : (f as dynamic).source} • $sev', style: GoogleFonts.outfit(color: sevColor.withValues(alpha: 0.7), fontSize: 10)),
                ])),
                IconButton(onPressed: () async { final id = (f as dynamic).id ?? f['id']; if (id != null) { await PersonalDlpService.instance.deleteFinding(id is int ? id : int.tryParse(id.toString()) ?? 0); _load(); } }, icon: Icon(Icons.delete_outline_rounded, color: Colors.white.withValues(alpha: 0.4), size: 18)),
              ]),
            );
          })),
        ]),
      ),
    );
  }
}

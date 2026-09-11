import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/companion_presets.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/screens/utilities/companion_builder_page.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'dart:convert';

class CompanionSelectionPage extends StatefulWidget {
  final bool isStandalone;
  final VoidCallback? onComplete;
  const CompanionSelectionPage({super.key, this.isStandalone = true, this.onComplete});

  @override
  State<CompanionSelectionPage> createState() => _CompanionSelectionPageState();
}

class _CompanionSelectionPageState extends State<CompanionSelectionPage> {
  String _selectedId = 'zero_two';
  List<CustomPersona> _customPersonas = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSelected();
  }

  void _loadSelected() {
    final prefs = PrefsCache.instance;
    final id = prefs.getString(PrefsKeys.selectedPersona) ?? 'zero_two';
    setState(() => _selectedId = id);
    _loadCustomPersonas();
  }

  void _loadCustomPersonas() {
    final prefs = PrefsCache.instance;
    final saved = prefs.getString(PrefsKeys.customPersonasList);
    if (saved != null) {
      try {
        final List<dynamic> decoded = json.decode(saved);
        setState(() {
          _customPersonas = decoded.map((e) => CustomPersona.fromMap(e)).toList();
        });
      } catch (_) {}
    }
  }

  void _save() async {
    setState(() => _saving = true);
    await PrefsCache.instance.setString(PrefsKeys.selectedPersona, _selectedId);
    
    if (mounted) {
      try {
        context.read<ChatProvider>().selectedPersona = _selectedId;
      } catch (_) {} // Handle if provider not in tree
      
      if (widget.isStandalone) {
        Navigator.pop(context, _selectedId);
      } else if (widget.onComplete != null) {
        widget.onComplete!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    
    final content = SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isStandalone) ...[
              const SizedBox(height: 20),
              BackButton(color: Colors.white, onPressed: () => Navigator.pop(context)),
              const SizedBox(height: 12),
            ] else const SizedBox(height: 40),
            
            Text('Choose Your AI', style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Select an archetype or build your own.', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 24),
            
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  ...CompanionPresets.presets.map((p) => _buildCard(p.id, p.name, p.description, p.imageAsset, accent)),
                  if (_customPersonas.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Custom Companions', style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._customPersonas.map((c) => _buildCard(c.id, c.name, 'Gender: ${c.gender} • Relationship: ${c.relationship}', 'assets/img/z2s.jpg', accent)),
                  ],
                  const SizedBox(height: 16),
                  _buildCustomCard(accent),
                  const SizedBox(height: 40),
                ],
              ),
            ),
            
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                onPressed: _saving ? null : _save,
                child: _saving ? const CircularProgressIndicator(color: Colors.white) : Text(widget.isStandalone ? 'Save Companion' : 'Complete Setup', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    if (!widget.isStandalone) return content;

    return Scaffold(
      body: WaifuBackground(
        opacity: 0.15,
        child: Stack(
          children: [
            Container(color: Colors.black.withValues(alpha: 0.6), width: double.infinity, height: double.infinity),
            content,
          ],
        ),
      ),
    );
  }

  Widget _buildCard(String id, String name, String desc, String imgAsset, Color accent) {
    final sel = _selectedId == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedId = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sel ? accent.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: sel ? accent : Colors.white.withValues(alpha: 0.1)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(imgAsset, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(width: 64, height: 64, color: Colors.grey.withValues(alpha: 0.3), child: const Icon(Icons.person, color: Colors.white54))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(desc, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (sel) Icon(Icons.check_circle, color: accent),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomCard(Color accent) {
    return GestureDetector(
      onTap: () async {
        final newId = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const CompanionBuilderPage()));
        if (newId != null) {
          _loadCustomPersonas();
          setState(() => _selectedId = newId);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle), child: const Icon(Icons.add, color: Colors.white, size: 28)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Create Custom AI', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Build your own persona from scratch.', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

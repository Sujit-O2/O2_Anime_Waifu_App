import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/companion_presets.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/screens/utilities/companion_builder_page.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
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
    final raw = prefs.getString(PrefsKeys.selectedPersona) ?? 'zero_two';
    setState(() => _selectedId = WaifuProfiles.normalize(raw));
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
      } catch (e, st) { AppLogger.warn('CompanionSelection', 'Caught: $e', e, st); }
    }
  }

  Future<void> _deleteCustomPersona(CustomPersona persona) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: /* TODO(i18n) */ Text('Delete ${persona.name}?',
            style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: Text(
          // TODO(i18n): extract string
          'This will permanently delete this custom companion and its chat history. You cannot undo this.',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: /* TODO(i18n) */ Text('Cancel', style: GoogleFonts.outfit(color: Colors.white.withValues(alpha: 0.5))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: /* TODO(i18n) */ Text('Delete', style: GoogleFonts.outfit()),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    // Remove from SharedPreferences
    final prefs = PrefsCache.instance;
    final saved = prefs.getString(PrefsKeys.customPersonasList);
    if (saved != null) {
      try {
        final List<dynamic> decoded = json.decode(saved);
        final updated = decoded.where((e) => (e as Map<String, dynamic>)['id'] != persona.id).toList();
        await prefs.setString(PrefsKeys.customPersonasList, json.encode(updated));
      } catch (e, st) { AppLogger.warn('CompanionSelection', 'Caught: $e', e, st); }
    }

    // Remove from Firestore
    try {
      await FirestoreService().deleteCustomPersona(persona.id);
    } catch (e, st) { AppLogger.warn('CompanionSelection', 'Caught: $e', e, st); }

    // If the deleted persona was selected, switch to default
    if (_selectedId == persona.id) {
      setState(() => _selectedId = 'zero_two');
    }

    _loadCustomPersonas();

    if (mounted) {
      ScaffoldMessenger.of(context).show/* TODO(i18n) */ SnackBar(
        /* TODO(i18n) */ SnackBar(content: Text('${persona.name} deleted')),
      );
    }
  }

  void _save() async {
    setState(() => _saving = true);
    // Full re-skin: theme + outfit + avatar + backgrounds + prompt + history.
    // Selecting Rem → arctic-blue theme + all Rem pics. Selecting Zero Two
    // → crimson theme + all Zero Two pics. Etc.
    final normalized = WaifuProfiles.normalize(_selectedId);
    try {
      await WaifuProfileApplier.apply(context, normalized);
    } catch (e, st) {
      AppLogger.warning('Ignored exception', error: e, stackTrace: st);
      // Fallback for contexts without providers (e.g. onboarding):
      // persist at least the id + theme + outfit headlessly.
      await WaifuProfileApplier.applyHeadless(normalized);
      try {
        await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(
            PrefsKeys.selectedPersona, normalized);
      } catch (e, st) { AppLogger.warn('CompanionSelection', 'Caught: $e', e, st); }
    }

    if (mounted) {
      try {
        context.read<ChatProvider>().selectedPersona =
            WaifuProfiles.getById(normalized).personaKey;
      } catch (e, st) { AppLogger.warn('CompanionSelection', 'Caught: $e', e, st); } // Handle if provider not in tree
      
      if (widget.isStandalone) {
        Navigator.pop(context, _selectedId);
      } else if (widget.onComplete != null) {
        widget.onComplete!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAccent = WaifuProfiles.getById(_selectedId).accentColor;
    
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
            
            /* TODO(i18n) */ Text('Choose Your AI', style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            /* TODO(i18n) */ Text('Select an archetype or build your own.', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 24),
            
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  ...CompanionPresets.presets.map((p) => _buildCard(p.id, p.name, p.description, p.imageAsset)),
                  if (_customPersonas.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    /* TODO(i18n) */ Text('Custom Companions', style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._customPersonas.map((c) => _buildCard(c.id, c.name, 'Gender: ${c.gender} \u2022 Relationship: ${c.relationship}', c.avatarPath ?? WaifuProfiles.zeroTwo.avatar, isCustom: true)),
                  ],
                  const SizedBox(height: 16),
                  _buildCustomCard(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
            
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: profileAccent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                onPressed: _saving ? null : _save,
                child: _saving ? const CircularProgressIndicator(color: Colors.white) : Text(widget.isStandalone ? 'Save Companion' : 'Complete Setup', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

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

  Widget _buildCard(String id, String name, String desc, String imgAsset, {bool isCustom = false}) {
    final sel = _selectedId == id;
    final cardAccent = WaifuProfiles.getById(id).accentColor;
    
    Widget imageWidget;
    if (isCustom && !imgAsset.startsWith('assets/')) {
      imageWidget = Image.file(
        File(imgAsset),
        width: 64, height: 64, fit: BoxFit.cover,
        errorBuilder: (c,e,s) => Container(width: 64, height: 64, color: Colors.grey.withValues(alpha: 0.3), child: const Icon(Icons.person, color: Colors.white54)),
      );
    } else {
      imageWidget = Image.asset(
        imgAsset, cacheWidth: 300,
        width: 64, height: 64, fit: BoxFit.cover,
        errorBuilder: (c,e,s) => Container(width: 64, height: 64, color: Colors.grey.withValues(alpha: 0.3), child: const Icon(Icons.person, color: Colors.white54)),
      );
    }

    return GestureDetector(
      onTap: () => setState(() => _selectedId = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sel ? cardAccent.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: sel ? cardAccent : Colors.white.withValues(alpha: 0.1)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageWidget,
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
            if (isCustom)
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.redAccent.withValues(alpha: 0.7), size: 20),
                tooltip: 'Delete',
                onPressed: () {
                  final persona = _customPersonas.firstWhere((c) => c.id == id, orElse: () => _customPersonas.first);
                  _deleteCustomPersona(persona);
                },
              ),
            if (sel) Icon(Icons.check_circle, color: cardAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomCard() {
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
                  /* TODO(i18n) */ Text('Create Custom AI', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  // TODO(i18n): extract string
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

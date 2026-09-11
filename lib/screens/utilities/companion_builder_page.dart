import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/core/constants.dart';

class CompanionBuilderPage extends StatefulWidget {
  const CompanionBuilderPage({super.key});

  @override
  State<CompanionBuilderPage> createState() => _CompanionBuilderPageState();
}

class _CompanionBuilderPageState extends State<CompanionBuilderPage> {
  final _nameCtrl = TextEditingController();
  final _backstoryCtrl = TextEditingController();
  String _gender = 'Female';
  String _relationship = 'Best Friend';
  final List<String> _traits = [];

  final _relationships = ['Wife', 'Husband', 'Girlfriend', 'Boyfriend', 'Best Friend', 'Mentor', 'Sibling', 'Rival'];
  final _availableTraits = ['Shy', 'Flirty', 'Strict', 'Protective', 'Playful', 'Sarcastic', 'Caring', 'Yandere', 'Tsundere', 'Deadpan', 'Energetic', 'Stoic'];

  void _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final persona = CustomPersona(
      id: id,
      name: _nameCtrl.text.trim(),
      gender: _gender,
      relationship: _relationship,
      traits: _traits,
      backstory: _backstoryCtrl.text.trim(),
    );

    // Save to Prefs
    final prefs = PrefsCache.instance;
    final saved = prefs.getString(PrefsKeys.customPersonasList);
    List<dynamic> list = [];
    if (saved != null) {
      try {
        list = json.decode(saved);
      } catch (_) {}
    }
    list.add(persona.toMap());
    final encoded = json.encode(list);
    await prefs.setString(PrefsKeys.customPersonasList, encoded);
    
    // Sync to Firestore
    try {
      await FirestoreService().saveSetting('customPersonasList', encoded);
    } catch (_) {}

    if (mounted) {
      Navigator.pop(context, id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text('Build Custom AI', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                hintText: 'e.g. Alex',
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            
            Text('Gender', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['Female', 'Male', 'Non-binary', 'AI'].map((g) {
                final sel = _gender == g;
                return ChoiceChip(
                  label: Text(g),
                  selected: sel,
                  onSelected: (v) => setState(() => _gender = g),
                  selectedColor: accent.withValues(alpha: 0.3),
                  labelStyle: GoogleFonts.outfit(color: sel ? accent : Colors.white),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            Text('Relationship to You', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _relationships.map((r) {
                final sel = _relationship == r;
                return ChoiceChip(
                  label: Text(r),
                  selected: sel,
                  onSelected: (v) => setState(() => _relationship = r),
                  selectedColor: accent.withValues(alpha: 0.3),
                  labelStyle: GoogleFonts.outfit(color: sel ? accent : Colors.white),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            Text('Core Personality Traits', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableTraits.map((t) {
                final sel = _traits.contains(t);
                return FilterChip(
                  label: Text(t),
                  selected: sel,
                  onSelected: (v) {
                    setState(() {
                      if (v) _traits.add(t);
                      else _traits.remove(t);
                    });
                  },
                  selectedColor: accent.withValues(alpha: 0.3),
                  labelStyle: GoogleFonts.outfit(color: sel ? accent : Colors.white),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            Text('Backstory & Context (Optional)', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _backstoryCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tell me more about how they should behave or any background context...',
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 40),
            
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _save,
                child: Text('Create AI', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

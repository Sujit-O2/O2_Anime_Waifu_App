import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/models/companion_presets.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/screens/utilities/companion_builder_page.dart';
import 'package:anime_waifu/screens/utilities/onboarding_copy.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'dart:convert';

class CompanionSelectionPage extends StatefulWidget {
  final bool isStandalone;
  final VoidCallback? onComplete;
  const CompanionSelectionPage({
    super.key,
    this.isStandalone = true,
    this.onComplete,
  });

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
    _loadCustomPersonas();
    setState(() {
      _selectedId = _customPersonas.any((persona) => persona.id == raw)
          ? raw
          : WaifuProfiles.normalize(raw);
    });
  }

  void _loadCustomPersonas() {
    final prefs = PrefsCache.instance;
    final saved = prefs.getString(PrefsKeys.customPersonasList);
    if (saved != null) {
      try {
        final List<dynamic> decoded = json.decode(saved);
        setState(() {
          _customPersonas = decoded
              .map((e) => CustomPersona.fromMap(e))
              .toList();
        });
      } catch (e, st) {
        AppLogger.warn('CompanionSelection', 'Caught: $e', e, st);
      }
    }
  }

  Future<void> _deleteCustomPersona(CustomPersona persona) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(
          context,
        ).scaffoldBackgroundColor.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: /* TODO(i18n) */ Text(
          'Delete ${persona.name}?',
          style: GoogleFonts.outfit(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'This will permanently delete this custom companion and its chat history. You cannot undo this.',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: /* TODO(i18n) */ Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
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
        final updated = decoded
            .where((e) => (e as Map<String, dynamic>)['id'] != persona.id)
            .toList();
        await prefs.setString(
          PrefsKeys.customPersonasList,
          json.encode(updated),
        );
      } catch (e, st) {
        AppLogger.warn('CompanionSelection', 'Caught: $e', e, st);
      }
    }

    // Remove from Firestore
    try {
      await FirestoreService().deleteCustomPersona(persona.id);
    } catch (e, st) {
      AppLogger.warn('CompanionSelection', 'Caught: $e', e, st);
    }

    // If the deleted persona was selected, switch to default
    if (_selectedId == persona.id) {
      if (!mounted) return;
      setState(() => _selectedId = 'zero_two');
    }

    _loadCustomPersonas();

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${persona.name} deleted')));
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    // Full re-skin: theme + outfit + avatar + backgrounds + prompt + history.
    // Selecting Rem → arctic-blue theme + all Rem pics. Selecting Zero Two
    // → crimson theme + all Zero Two pics. Etc.
    final customPersona = _customPersonas
        .where((persona) => persona.id == _selectedId)
        .firstOrNull;
    final normalized = WaifuProfiles.normalize(_selectedId);
    try {
      if (customPersona != null) {
        await WaifuProfileApplier.applyAny(context, customPersona);
      } else {
        await WaifuProfileApplier.apply(context, normalized);
      }
    } catch (e, st) {
      AppLogger.warn('CompanionSelection', 'Ignored exception: $e', e, st);
      // Fallback for contexts without providers (e.g. onboarding):
      // persist at least the id + theme + outfit headlessly.
      if (customPersona == null) {
        await WaifuProfileApplier.applyHeadless(normalized);
      }
      try {
        await PrefsCache.instance.setString(
          PrefsKeys.selectedPersona,
          customPersona?.id ?? normalized,
        );
      } catch (e, st) {
        AppLogger.warn('CompanionSelection', 'Caught: $e', e, st);
      }
    }

    if (mounted) {
      try {
        context.read<ChatProvider>().selectedPersona =
            customPersona?.id ?? WaifuProfiles.getById(normalized).personaKey;
      } catch (e, st) {
        AppLogger.warn('CompanionSelection', 'Caught: $e', e, st);
      } // Handle if provider not in tree

      if (!widget.isStandalone) {
        final profileProvider = context.read<CompanionProfileProvider>();
        if (profileProvider.profiles.isEmpty) {
          await _ensureCompanionProfile(customPersona?.id ?? normalized);
        }
      }
      if (!mounted) return;
      if (widget.isStandalone) {
        Navigator.pop(context, _selectedId);
      } else if (widget.onComplete != null) {
        widget.onComplete!();
      }
    }
  }

  Future<void> _ensureCompanionProfile(String personaId) async {
    try {
      final profiles = context.read<CompanionProfileProvider>();
      if (profiles.profiles.isNotEmpty) return;
      final customPersona = _customPersonas
          .where((persona) => persona.id == personaId)
          .firstOrNull;
      final character = WaifuProfiles.getById(personaId);
      final gender = switch (customPersona?.gender.toLowerCase()) {
        'male' => CompanionGender.male,
        'nonbinary' || 'non-binary' => CompanionGender.nonBinary,
        _ => CompanionGender.female,
      };
      final theme = switch (character.id) {
        'rem' => CompanionTheme.arcticBlue,
        'celty' => CompanionTheme.toxicGreen,
        'mikasa' => CompanionTheme.infernoRed,
        _ => CompanionTheme.zeroTwoPink,
      };
      final created = await profiles.create(
        name: customPersona?.name ?? character.name,
        personaId: customPersona?.id ?? character.id,
        gender: gender,
        personality: customPersona == null
            ? CompanionPersonality.deredere
            : CompanionPersonality.custom,
        behavior: CompanionBehavior.friendly,
        theme: theme,
        affection: 65,
        playfulness: 55,
        jealousy: 20,
        trust: 50,
        dependency: 30,
      );
      if (mounted) {
        context.read<ChatProvider>().setActiveCompanionProfile(created.id);
      }
    } catch (e, st) {
      AppLogger.warn(
        'CompanionSelection',
        'Could not create default profile: $e',
        e,
        st,
      );
    }
  }

  /// Keeps the currently selected companion (the default when the user picked
  /// nothing) and finishes setup, so the first run can never stall here.
  Future<void> _skip() async {
    if (widget.isStandalone) {
      Navigator.pop(context, _selectedId);
      return;
    }
    await _ensureCompanionProfile(_selectedId);
    widget.onComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final profileAccent = WaifuProfiles.getById(_selectedId).accentColor;
    final copy = OnboardingCopy.of(context);

    final content = SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isStandalone) ...[
              const SizedBox(height: 20),
              BackButton(
                color: Colors.white,
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 12),
            ] else
              const SizedBox(height: 40),

            Text(
              copy.t('companion.title'),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              copy.t('companion.sub'),
              style: GoogleFonts.outfit(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  ...CompanionPresets.presets.map(
                    (p) =>
                        _buildCard(p.id, p.name, p.description, p.imageAsset),
                  ),
                  if (_customPersonas.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      copy.t('companion.customCompanions'),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._customPersonas.map(
                      (c) => _buildCard(
                        c.id,
                        c.name,
                        'Gender: ${c.gender} \u2022 Relationship: ${c.relationship}',
                        c.avatarPath ?? WaifuProfiles.zeroTwo.avatar,
                        isCustom: true,
                      ),
                    ),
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: profileAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        widget.isStandalone
                            ? copy.t('companion.save')
                            : copy.t('companion.complete'),
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            if (!widget.isStandalone) ...[
              const SizedBox(height: 4),
              // Honest skip: a companion is already selected, so finishing
              // early is a real choice and is labelled as one (P1/T3).
              TextButton(
                onPressed: _saving ? null : _skip,
                child: Text(
                  copy.t('companion.skip'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 13.5,
                  ),
                ),
              ),
              Text(
                copy.t('companion.skipHint'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 12,
                ),
              ),
            ],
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
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              width: double.infinity,
              height: double.infinity,
            ),
            content,
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
    String id,
    String name,
    String desc,
    String imgAsset, {
    bool isCustom = false,
  }) {
    final sel = _selectedId == id;
    final cardAccent = WaifuProfiles.getById(id).accentColor;

    Widget imageWidget;
    if (isCustom && !imgAsset.startsWith('assets/')) {
      imageWidget = Image.file(
        File(imgAsset),
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(
          width: 64,
          height: 64,
          color: Colors.grey.withValues(alpha: 0.3),
          child: const Icon(Icons.person, color: Colors.white54),
        ),
      );
    } else {
      imageWidget = Image.asset(
        imgAsset,
        cacheWidth: 300,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(
          width: 64,
          height: 64,
          color: Colors.grey.withValues(alpha: 0.3),
          child: const Icon(Icons.person, color: Colors.white54),
        ),
      );
    }

    return GestureDetector(
      onTap: () => setState(() => _selectedId = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sel
              ? cardAccent.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: sel ? cardAccent : Colors.white.withValues(alpha: 0.1),
          ),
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
                  Text(
                    name,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    style: GoogleFonts.outfit(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isCustom)
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent.withValues(alpha: 0.7),
                  size: 20,
                ),
                tooltip: 'Delete',
                onPressed: () {
                  final persona = _customPersonas.firstWhere(
                    (c) => c.id == id,
                    orElse: () => _customPersonas.first,
                  );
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
    final copy = OnboardingCopy.of(context);
    return GestureDetector(
      onTap: () async {
        final newId = await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const CompanionBuilderPage()),
        );
        if (newId != null) {
          _loadCustomPersonas();
          if (!mounted) return;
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
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('companion.customTitle'),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    copy.t('companion.customSub'),
                    style: GoogleFonts.outfit(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

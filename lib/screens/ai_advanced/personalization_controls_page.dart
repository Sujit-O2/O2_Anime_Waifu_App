import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/screens/ai_advanced/alter_ego_page.dart';
import 'package:anime_waifu/screens/ai_advanced/persona_mix_page.dart';
import 'package:anime_waifu/screens/ai_tools/ai_personality_modes_page.dart';
import 'package:anime_waifu/screens/utilities/memory_explorer_page.dart'
    show EditMemoryFactDialog;
import 'package:anime_waifu/screens/utilities/personality_settings_page.dart';
import 'package:anime_waifu/services/ai_personalization/alter_ego_service.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Everything that personalises the companion, in one inspectable place
/// (P33 / CHAR-009 / PROFILE-004 / MEM-*).
///
/// Design rule: this screen **reports and delegates**. It never stores a
/// parallel copy of a setting, and it never invents a control the app does not
/// already have — every row points at the real owner ([PersonalityEngine],
/// [AlterEgoService], [PersonaProvider], the custom-rules editor in Settings, or
/// `ai_personality_modes_page`) and offers a *per-control* reset, because a
/// single "clear everything" button hides which signal actually changed the
/// companion's behaviour.
///
/// Every row states in one line what the signal does and whether it is
/// currently feeding the system prompt, so the list doubles as the answer to
/// "why does my AI talk like that?".
class PersonalizationControlsPage extends StatefulWidget {
  const PersonalizationControlsPage({super.key});

  @override
  State<PersonalizationControlsPage> createState() =>
      _PersonalizationControlsPageState();
}

class _PersonalizationControlsPageState
    extends State<PersonalizationControlsPage> {
  /// Factory defaults, mirrored from the owning services so "Reset" is honest.
  static const Map<String, double> _traitDefaults = <String, double>{
    'affection': 60,
    'jealousy': 20,
    'trust': 50,
    'playfulness': 65,
    'dependency': 30,
  };

  bool _loading = true;
  String _modeId = '';
  String _modeInstruction = '';
  AlterEgoMode _alterEgoMode = AlterEgoMode.normal;
  bool _alterEgoAuto = true;
  Map<String, double> _blend = const {};
  String _customRules = '';
  String _personaName = '';
  String _userProfileSummary = '';
  Map<String, String> _facts = const {};
  String _error = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final persona = context.read<PersonaProvider>();
      await PersonalityEngine.instance.ready;
      await AlterEgoService.instance.ready;
      final facts = await MemoryService.getAllFacts();
      final profile = UserProfileService.instance;
      if (!mounted) return;
      setState(() {
        _modeId = PrefsCache.getString(PrefsKeys.aiPersonalityMode) ?? '';
        _modeInstruction =
            PrefsCache.getString(PrefsKeys.aiPersonalityPrompt) ?? '';
        _alterEgoMode = AlterEgoService.instance.currentMode;
        _alterEgoAuto = AlterEgoService.instance.isAutoMode;
        _blend = persona.personaBlend;
        _customRules = persona.customRules;
        _personaName = persona.personaDisplayName;
        _userProfileSummary = profile.buildSystemPromptBlock();
        _facts = facts;
        _loading = false;
        _error = '';
      });
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'load failed', e, st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Some stored personalisation could not be read on this device, so '
            'this list may be incomplete.';
      });
    }
  }

  void _say(String message) {
    if (!mounted) return;
    showSuccessSnackbar(context, message);
  }

  void _warn(String message) {
    if (!mounted) return;
    showErrorSnackbar(context, message);
  }

  // ── Per-control resets ─────────────────────────────────────────────────────

  /// Clears both personality-mode keys. An empty stored instruction is what
  /// makes [SystemPromptBuilder] drop the block entirely.
  Future<void> _resetPersonalityMode() async {
    try {
      await PrefsCache.instance.remove(PrefsKeys.aiPersonalityMode);
      await PrefsCache.instance.remove(PrefsKeys.aiPersonalityPrompt);
      if (!mounted) return;
      setState(() {
        _modeId = '';
        _modeInstruction = '';
      });
      _say(
        'Personality mode cleared. It no longer adds anything to the prompt.',
      );
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'mode reset failed', e, st);
      _warn('Could not clear the personality mode.');
    }
  }

  Future<void> _resetBlend() async {
    try {
      await context.read<PersonaProvider>().resetBlend();
      if (!mounted) return;
      setState(() => _blend = const {});
      _say('Persona blend cleared.');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'blend reset failed', e, st);
      _warn('Could not clear the persona blend.');
    }
  }

  Future<void> _resetCustomRules() async {
    try {
      await context.read<PersonaProvider>().setCustomRules('');
      if (!mounted) return;
      setState(() => _customRules = '');
      _say('Custom rules cleared.');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'rules reset failed', e, st);
      _warn('Could not clear your custom rules.');
    }
  }

  Future<void> _resetTraits() async {
    try {
      await PersonalityEngine.instance.setTrait(
        affection: _traitDefaults['affection'],
        jealousy: _traitDefaults['jealousy'],
        trust: _traitDefaults['trust'],
        playfulness: _traitDefaults['playfulness'],
        dependency: _traitDefaults['dependency'],
      );
      if (!mounted) return;
      _say('Personality traits back to their defaults.');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'traits reset failed', e, st);
      _warn('Could not reset the personality traits.');
    }
  }

  Future<void> _resetAlterEgo() async {
    try {
      await AlterEgoService.instance.setMode(AlterEgoMode.normal);
      await AlterEgoService.instance.setAutoMode(true);
      if (!mounted) return;
      setState(() {
        _alterEgoMode = AlterEgoService.instance.currentMode;
        _alterEgoAuto = AlterEgoService.instance.isAutoMode;
      });
      _say('Alter ego back to Normal with auto-detect on.');
    } catch (e, st) {
      AppLogger.error(
        'PersonalizationControls',
        'alter ego reset failed',
        e,
        st,
      );
      _warn('Could not reset the alter ego mode.');
    }
  }

  Future<void> _deleteFact(String key) async {
    try {
      await MemoryService.deleteFact(key);
      if (!mounted) return;
      setState(() => _facts = Map<String, String>.from(_facts)..remove(key));
      _say('Forgot "$key".');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'delete fact failed', e, st);
      _warn('Could not delete that memory.');
    }
  }

  /// Opens the same edit dialog the Memory Explorer uses, then writes the
  /// change through [MemoryService.updateFact] so only this fact's value
  /// moves (no semantic merge on an explicit edit).
  Future<void> _editFact(String key) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => EditMemoryFactDialog(
        factKey: key,
        initialValue: _facts[key] ?? '',
      ),
    );
    if (updated == null) return;
    try {
      await MemoryService.updateFact(key, updated);
      if (!mounted) return;
      setState(() => _facts = Map<String, String>.from(_facts)..[key] = updated);
      _say('Updated "$key".');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'update fact failed', e, st);
      _warn('Could not update that memory.');
    }
  }

  Future<void> _clearAllFacts() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Forget everything?'),
        content: Text(
          'This deletes all ${_facts.length} stored companion memories. The '
          'companion will not remember them afterwards. Your chats are not '
          'touched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep them'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Forget all'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await MemoryService.clearAll();
      if (!mounted) return;
      setState(() => _facts = const {});
      _say('All companion memories cleared.');
    } catch (e, st) {
      AppLogger.error('PersonalizationControls', 'clear facts failed', e, st);
      _warn('Could not clear the stored memories.');
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'WHAT PERSONALISES MY AI',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (_error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error,
                      style: GoogleFonts.outfit(
                        color: Colors.amberAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Each control below really does change what the AI is told. '
                    'Every one has its own reset — nothing here is a global '
                    '"forget everything" switch.',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),

                const _SectionLabel('SPEAKING STYLE'),
                _ControlRow(
                  title: 'AI personality mode',
                  why:
                      'Adds one style instruction to the system prompt so the '
                      'AI talks in a chosen tone.',
                  value: _modeInstruction.trim().isEmpty
                      ? 'Off — nothing is being added to the prompt'
                      : '${_modeId.isEmpty ? 'Custom' : _modeId}: '
                            '"${_modeInstruction.trim()}"',
                  feeding: _modeInstruction.trim().isNotEmpty,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AiPersonalityModesPage(),
                    ),
                  ),
                  onReset: _resetPersonalityMode,
                ),
                _ControlRow(
                  title: 'Alter ego mode',
                  why:
                      'Swaps in a temporary personality overlay (yandere, '
                      'sleepy, assistant…) and can follow her mood '
                      'automatically.',
                  value:
                      '${_alterEgoMode.label}'
                      '${_alterEgoAuto ? ' · auto-detect on' : ' · manual'}',
                  feeding: _alterEgoMode != AlterEgoMode.normal,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AlterEgoPage(),
                    ),
                  ),
                  onReset: _resetAlterEgo,
                ),

                const _SectionLabel('WHO SHE IS'),
                _ControlRow(
                  title: 'Companion',
                  why: 'Chooses the character, backstory and voice.',
                  value: _personaName,
                  feeding: true,
                  onOpen: null,
                  onReset: null,
                  resetLabel: 'Change in Settings',
                ),
                _ControlRow(
                  title: 'Persona blend',
                  why:
                      'Mixes archetype weights (tsundere, yandere, shy…) into '
                      'the character prompt.',
                  value: _blend.isEmpty
                      ? 'Off — no blend active'
                      : _blend.entries
                            .where((e) => e.value > 0)
                            .map((e) => '${e.key} ${(e.value * 100).round()}%')
                            .join(', '),
                  feeding: _blend.values.any((double w) => w > 0),
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PersonaMixPage(),
                    ),
                  ),
                  onReset: _resetBlend,
                ),

                const _SectionLabel('HOW SHE TREATS YOU'),
                _ControlRow(
                  title: 'Relationship traits',
                  why:
                      'Affection, jealousy, trust, playfulness and dependency. '
                      'These drift on their own between sessions and add tone '
                      'directives to the prompt.',
                  value:
                      'Affection '
                      '${PersonalityEngine.instance.affection.round()} · '
                      'Trust ${PersonalityEngine.instance.trust.round()} · '
                      'Playfulness '
                      '${PersonalityEngine.instance.playfulness.round()}',
                  feeding: true,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PersonalitySettingsPage(),
                    ),
                  ),
                  onReset: _resetTraits,
                ),

                const _SectionLabel('WHAT YOU TOLD HER'),
                _ControlRow(
                  title: 'Custom rules',
                  why:
                      'Free-text rules the AI must follow. They outrank the '
                      'style controls above.',
                  value: _customRules.trim().isEmpty
                      ? 'None set'
                      : '"${_customRules.trim()}"',
                  feeding: _customRules.trim().isNotEmpty,
                  onOpen: null,
                  onReset: _resetCustomRules,
                  resetLabel: 'Clear',
                  helper:
                      'Edit these in Settings → Custom Rules; only the clear '
                      'action lives here.',
                ),
                _ControlRow(
                  title: 'Profile details',
                  why:
                      'Name, gender, birthday and location are inserted as '
                      '"user context" in every prompt.',
                  value: _userProfileSummary.trim().isEmpty
                      ? 'Nothing stored'
                      : _userProfileSummary.trim(),
                  feeding: _userProfileSummary.trim().isNotEmpty,
                  onOpen: null,
                  onReset: null,
                  resetLabel: 'Edit in profile setup',
                ),
                _MemoryCard(
                  facts: _facts,
                  onDelete: _deleteFact,
                  onEdit: _editFact,
                  onClearAll: _clearAllFacts,
                ),

                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Stored on this device unless a feature says otherwise.',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.32),
                      fontSize: 10,
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom),
              ],
            ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          color: context.appTokens.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

/// One signal: what it is, what it currently holds, whether it is reaching the
/// prompt right now, an "open" shortcut to the real editor and a reset that
/// touches only this signal.
class _ControlRow extends StatelessWidget {
  const _ControlRow({
    required this.title,
    required this.why,
    required this.value,
    required this.feeding,
    this.onOpen,
    this.onReset,
    this.resetLabel,
    this.helper,
  });

  final String title;
  final String why;
  final String value;

  /// True when this signal is currently contributing to the system prompt.
  final bool feeding;

  final VoidCallback? onOpen;
  final Future<void> Function()? onReset;
  final String? resetLabel;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (feeding)
                  Tooltip(
                    message: 'This is being sent to the AI right now.',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Active',
                          style: GoogleFonts.outfit(
                            color: theme.colorScheme.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              why,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.60),
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                value,
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
            if (helper != null) ...[
              const SizedBox(height: 6),
              Text(
                helper!,
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.42),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],
            if (onOpen != null || onReset != null)
              Row(
                children: [
                  if (onOpen != null)
                    TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const Text('Edit'),
                    ),
                  const Spacer(),
                  if (onReset != null)
                    TextButton.icon(
                      onPressed: () => onReset!(),
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: Text(resetLabel ?? 'Reset to default'),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// MEM-*: the stored companion memories are listed so the user can actually
/// inspect them, delete one, or forget all of them.
class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    required this.facts,
    required this.onDelete,
    required this.onEdit,
    required this.onClearAll,
  });

  final Map<String, String> facts;
  final Future<void> Function(String key) onDelete;

  /// Same edit dialog the Memory Explorer rows use, so a fact can be touched
  /// up from the control screen too.
  final Future<void> Function(String key) onEdit;
  final Future<void> Function() onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = facts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Stored memories',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${entries.length}',
                  style: GoogleFonts.outfit(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Facts the companion has remembered about you. These are replayed '
              'into the system prompt as context.',
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.60),
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            if (entries.isEmpty)
              Text(
                'Nothing remembered yet.',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  fontSize: 12,
                ),
              )
            else
              ...entries.map(
                (MapEntry<String, String> fact) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fact.key,
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              fact.value,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 11,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit "${fact.key}"',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 18,
                        ),
                        onPressed: () => onEdit(fact.key),
                      ),
                      IconButton(
                        tooltip: 'Forget "${fact.key}"',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        onPressed: () => onDelete(fact.key),
                      ),
                    ],
                  ),
                ),
              ),
            if (entries.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onClearAll,
                  icon: const Icon(Icons.layers_clear_rounded, size: 16),
                  label: const Text('Forget all memories'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

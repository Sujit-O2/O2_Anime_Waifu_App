import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/screens/ai_advanced/personalization_controls_page.dart';

/// Id stored under [PrefsKeys.aiPersonalityMode] when the instruction has been
/// edited away from a preset.
const String _kCustomModeId = 'custom';

/// Id of the shipped default mode. Selecting it clears the stored instruction
/// entirely, which is what makes the prompt block disappear (P3).
const String _kDefaultModeId = 'waifu';

class AiPersonalityModesPage extends StatefulWidget {
  const AiPersonalityModesPage({super.key});

  @override
  State<AiPersonalityModesPage> createState() => _AiPersonalityModesPageState();
}

class _AiPersonalityModesPageState extends State<AiPersonalityModesPage> {
  late final TextEditingController _instructionCtrl;
  Timer? _instructionDebounce;

  final List<Map<String, dynamic>> _modes = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'waifu',
      'name': 'Waifu Mode',
      'emoji': '💖',
      'desc': 'Sweet, emotional, and classic Zero Two energy.',
      'traits': <String>['Loving', 'Playful', 'Teasing', 'Supportive'],
      'prompt':
          'Be sweet, caring, and emotionally warm. Use pet names and show affection.',
      'colorKey': 'glow',
      'gradientKey': 'glowGradient',
    },
    <String, dynamic>{
      'id': 'dev',
      'name': 'Dev Mode',
      'emoji': '🧑‍💻',
      'desc': 'Technical, precise, and code-first.',
      'traits': <String>['Technical', 'Analytical', 'Precise', 'Efficient'],
      'prompt':
          'Be a senior developer. Give precise, clean code. Keep answers technical.',
      'color': const Color(0xFF00BCD4),
      'gradient': const <Color>[Color(0xFF00BCD4), Color(0xFF4DD0E1)],
    },
    <String, dynamic>{
      'id': 'mentor',
      'name': 'Mentor Mode',
      'emoji': '🧠',
      'desc': 'Wise, strict, and built for growth.',
      'traits': <String>['Strict', 'Motivating', 'Honest', 'Challenging'],
      'prompt':
          'Be a strict but caring mentor. Challenge weak decisions and push for excellence.',
      'color': const Color(0xFFFF9800),
      'gradient': const <Color>[Color(0xFFFF9800), Color(0xFFFFB74D)],
    },
    <String, dynamic>{
      'id': 'fun',
      'name': 'Fun Mode',
      'emoji': '🎮',
      'desc': 'Memes, jokes, and full entertainment mode.',
      'traits': <String>['Funny', 'Sarcastic', 'Chaotic', 'Wild'],
      'prompt': 'Be funny and casual. Use jokes, memes, and playful energy.',
      'color': const Color(0xFF76FF03),
      'gradient': const <Color>[Color(0xFF76FF03), Color(0xFFB2FF59)],
    },
    <String, dynamic>{
      'id': 'therapist',
      'name': 'Therapist Mode',
      'emoji': '🧘',
      'desc': 'Calm, empathetic, and deeply attentive.',
      'traits': <String>['Empathetic', 'Calm', 'Insightful', 'Patient'],
      'prompt':
          'Be compassionate and thoughtful. Listen deeply and validate feelings.',
      'color': const Color(0xFF7C4DFF),
      'gradient': const <Color>[Color(0xFF7C4DFF), Color(0xFFB388FF)],
    },
    <String, dynamic>{
      'id': 'debate',
      'name': 'Debate Mode',
      'emoji': '⚡',
      'desc': 'Pushback, contrarian thinking, and sharper reasoning.',
      'traits': <String>['Contrarian', 'Logical', 'Sharp', 'Provocative'],
      'prompt':
          'Challenge every idea the user presents. Push them to think deeper.',
      'color': AppPalette.cFFFF1744,
      'gradient': const <Color>[AppPalette.cFFFF1744, Color(0xFFFF5252)],
    },
  ];

  String _activeMode = _kDefaultModeId;

  Map<String, dynamic> get _activeModeData => _modeById(_activeMode);

  Map<String, dynamic> _modeById(String id) => _modes.firstWhere(
    (Map<String, dynamic> mode) => mode['id'] == id,
    orElse: () => _modes.first,
  );

  /// Text of the preset currently selected, or `''` when the instruction has
  /// been customised. Used by the reset action.
  String _presetPrompt(String id) =>
      _modeById(id)['prompt']?.toString().trim() ?? '';

  String get _commentaryMood {
    switch (_activeMode) {
      case 'dev':
      case 'debate':
      case 'mentor':
        return 'motivated';
      case 'therapist':
        return 'relaxed';
      default:
        return 'achievement';
    }
  }

  @override
  void initState() {
    super.initState();
    _instructionCtrl = TextEditingController();
    unawaited(AppDB.instance.recordUsage('ai_personality_modes'));
    _load();
  }

  @override
  void dispose() {
    _instructionDebounce?.cancel();
    _instructionCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = PrefsCache.instance;
    final modeId = prefs.getString(PrefsKeys.aiPersonalityMode);
    final prompt = prefs.getString(PrefsKeys.aiPersonalityPrompt) ?? '';
    if (!mounted) return;
    setState(() {
      _activeMode = modeId == _kCustomModeId
          ? _kCustomModeId
          : (modeId ?? _kDefaultModeId);
      _instructionCtrl.text = prompt;
    });
  }

  Future<void> _setMode(String id) async {
    final prefs = PrefsCache.instance;
    final Map<String, dynamic> mode = _modeById(id);
    HapticGate.run(HapticFeedback.mediumImpact);
    await prefs.setString(PrefsKeys.aiPersonalityMode, id);
    await prefs.setString(
      PrefsKeys.aiPersonalityPrompt,
      mode['prompt']?.toString() ?? '',
    );
    if (!mounted) return;
    setState(() {
      _activeMode = id;
      _instructionCtrl.text = mode['prompt']?.toString() ?? '';
    });
    showSuccessSnackbar(context, '${mode['name']} is now active.');
  }

  /// Clears both keys. The prompt builder treats an empty stored instruction as
  /// "no personalization mode", so the block leaves the system prompt entirely.
  Future<void> _resetToDefault() async {
    final prefs = PrefsCache.instance;
    HapticGate.run(HapticFeedback.mediumImpact);
    await prefs.remove(PrefsKeys.aiPersonalityMode);
    await prefs.remove(PrefsKeys.aiPersonalityPrompt);
    if (!mounted) return;
    setState(() {
      _activeMode = _kDefaultModeId;
      _instructionCtrl.text = '';
    });
    showSuccessSnackbar(
      context,
      'Reset. No personality override is added to the AI\'s prompt now.',
    );
  }

  /// Editing the instruction switches to [customModeId] so the change is what
  /// the prompt actually receives, and so "reset" stays meaningful.
  void _onInstructionChanged(String value) {
    setState(() => _activeMode = _kCustomModeId);
    _instructionDebounce?.cancel();
    _instructionDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(
        PrefsCache.instance
            .setString(PrefsKeys.aiPersonalityMode, _kCustomModeId)
            .then(
              (_) => PrefsCache.instance.setString(
                PrefsKeys.aiPersonalityPrompt,
                value.trim(),
              ),
            ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final Map<String, dynamic> active = _activeModeData;
    final colorKey = active['colorKey'] as String?;
    Color activeColor = colorKey == 'glow'
        ? tokens.glowColor
        : (active['color'] as Color);

    return Scaffold(
      backgroundColor: V2Theme.surfaceDark,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI PERSONALITIES',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        'Switch the assistant mood',
                        style: GoogleFonts.outfit(
                          color: activeColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'What personalises my AI?',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PersonalizationControlsPage(),
                    ),
                  ),
                  icon: Icon(
                    Icons.tune_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedEntry(
              index: 0,
              child: GlassCard(
                margin: EdgeInsets.zero,
                glow: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current mode',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            active['name']?.toString() ?? '',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            active['desc']?.toString() ?? '',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.60),
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ProgressRing(
                      progress: (_modes.indexOf(active) + 1) / _modes.length,
                      foreground: activeColor,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: activeColor.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Center(
                          child: Text(
                            active['emoji']?.toString() ?? '',
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedEntry(
              index: 1,
              child: WaifuCommentary(mood: _commentaryMood),
            ),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Modes',
                    value: '${_modes.length}',
                    icon: Icons.grid_view_rounded,
                    color: V2Theme.primaryColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    title: 'Active',
                    value: active['name']?.toString() ?? '',
                    icon: Icons.psychology_alt_rounded,
                    color: activeColor,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Traits',
                    value: '${(active['traits'] as List<dynamic>).length}',
                    icon: Icons.auto_awesome_rounded,
                    color: Colors.amberAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    title: 'Style',
                    value: _activeMode == 'waifu' ? 'Soft' : 'Focused',
                    icon: Icons.tune_rounded,
                    color: V2Theme.secondaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AnimatedEntry(index: 2, child: _buildInstructionEditor(tokens)),
            const SizedBox(height: 12),
            ..._modes.asMap().entries.map((
              MapEntry<int, Map<String, dynamic>> entry,
            ) {
              return AnimatedEntry(
                index: entry.key + 3,
                child: _buildModeCard(entry.value, tokens),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Shows the exact instruction that is injected into the AI's system prompt,
  /// and lets the user edit or clear it (P3 + P33).
  ///
  /// Before this, the selection was written to prefs and never read, so this
  /// panel is also the honest answer to "what does picking a mode actually do?".
  Widget _buildInstructionEditor(AppDesignTokens tokens) {
    final isDefault =
        _activeMode == _kDefaultModeId && _instructionCtrl.text.trim().isEmpty;
    return GlassCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INSTRUCTION SENT TO THE AI',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isDefault
                ? 'Nothing extra is being added. The AI is following your '
                      'companion, memories and custom rules only.'
                : 'This exact text is added to the AI\'s system prompt as a style '
                      'instruction. It changes how the AI talks, not who it is.',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _instructionCtrl,
            maxLines: 3,
            minLines: 2,
            onChanged: _onInstructionChanged,
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
            cursorColor: tokens.glowColor,
            decoration: InputDecoration(
              hintText: 'e.g. Be calm and brief. Skip the teasing.',
              hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.28),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tokens.outlineStrong),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: tokens.outline),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _activeMode == _kCustomModeId
                      ? 'Using your own wording.'
                      : 'Using the "${_activeModeData['name']}" preset.',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  final id = _activeMode == _kCustomModeId
                      ? _kDefaultModeId
                      : _activeMode;
                  _instructionCtrl.text = _presetPrompt(id);
                  unawaited(_setMode(id));
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 16),
                label: const Text('Use preset text'),
                style: TextButton.styleFrom(foregroundColor: tokens.glowColor),
              ),
              TextButton.icon(
                onPressed: _resetToDefault,
                icon: const Icon(Icons.layers_clear_rounded, size: 16),
                label: const Text('Reset'),
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard(Map<String, dynamic> mode, AppDesignTokens tokens) {
    final bool isActive = _activeMode == mode['id'];
    final colorKey = mode['colorKey'] as String?;
    Color color = colorKey == 'glow'
        ? tokens.glowColor
        : (mode['color'] as Color);
    final gradientKey = mode['gradientKey'] as String?;
    List<Color> gradient = gradientKey == 'glowGradient'
        ? [tokens.glowColor, tokens.glowColor.withValues(alpha: 0.6)]
        : (mode['gradient'] as List<Color>);
    final List<String> traits = (mode['traits'] as List<dynamic>)
        .cast<String>();

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => _setMode(mode['id']?.toString() ?? ''),
      glow: isActive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    mode['emoji']?.toString() ?? '',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode['name']?.toString() ?? '',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mode['desc']?.toString() ?? '',
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.60),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'ACTIVE',
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: traits.map((String trait) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  trait,
                  style: GoogleFonts.outfit(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

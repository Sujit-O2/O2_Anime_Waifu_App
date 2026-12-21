import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:anime_waifu/config/persona_prompts.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

import 'package:anime_waifu/utils/app_logger.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// PersonaProvider
///
/// Manages persona selection and system prompt construction.
/// Extracts _selectedPersona, _customRules, _waifuPromptOverride, and the
/// massive _zeroTwoSystemPrompt getter from _ChatHomePageState.
/// ─────────────────────────────────────────────────────────────────────────────
class PersonaProvider extends ChangeNotifier {
  static const String _personaPrefKey = 'selected_persona_v1';
  static const String _sleepModePrefKey = 'sleep_mode_enabled_v1';
  static const String _customRulesPrefKey = 'custom_rules_v1';
  static const String _waifuPromptOverridePrefKey = 'waifu_prompt_override_v1';
  static const String _personaBlendPrefKey = 'persona_blend_v1';

  String _selectedPersona = PrefsCache.isInitialized
      ? (PrefsCache.instance.getString(_personaPrefKey) ?? 'Default')
      : 'Default';
  bool _sleepModeEnabled = false;
  String _customRules = '';
  String _waifuPromptOverride = '';

  final Map<String, double> _personaBlend = {
    'tsundere': 0.0,
    'yandere': 0.0,
    'shy': 0.0,
    'genki': 0.0,
    'kuudere': 0.0,
  };

  String get selectedPersona => _selectedPersona;
  bool get sleepModeEnabled => _sleepModeEnabled;
  String get customRules => _customRules;
  String get waifuPromptOverride => _waifuPromptOverride;

  /// Canonical waifu id for the current persona ('zero_two' | 'rem' | …).
  String get waifuId => WaifuProfiles.normalize(_selectedPersona);

  /// Full re-skin profile for the current persona.
  WaifuProfile get waifu => WaifuProfiles.getById(_selectedPersona);

  String get personaDisplayName {
    final w = WaifuProfiles.getById(_selectedPersona);
    // Preserve legacy 'Default' → 'Zero Two' mapping.
    if (_selectedPersona == 'Default') return 'Zero Two';
    return w.name;
  }

  Map<String, double> get personaBlend => Map.unmodifiable(_personaBlend);

  bool get isBlendActive => _personaBlend.values.any((w) => w > 0);

  bool get isSleepTime {
    if (!_sleepModeEnabled) return false;
    final now = DateTime.now();
    return now.hour >= 0 && now.hour < 7;
  }

  Future<void> initialize() async {
    final prefs = PrefsCache.instance;
    _selectedPersona = prefs.getString(_personaPrefKey) ?? 'Default';
    _sleepModeEnabled = prefs.getBool(_sleepModePrefKey) ?? false;
    _customRules = prefs.getString(_customRulesPrefKey) ?? '';
    _waifuPromptOverride = prefs.getString(_waifuPromptOverridePrefKey) ?? '';
    _loadBlend();
    notifyListeners();
  }

  void _loadBlend() {
    final prefs = PrefsCache.instance;
    final raw = prefs.getString(_personaBlendPrefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final key in _personaBlend.keys) {
          if (decoded.containsKey(key)) {
            _personaBlend[key] = (decoded[key] as num).toDouble().clamp(
              0.0,
              1.0,
            );
          }
        }
      } on FormatException catch (e, st) {
        AppLogger.warn(
          'PersonaProvider',
          'Failed to parse persona blend (bad format): $e\n$st',
        );
      } catch (e, st) {
        AppLogger.warn('PersonaProvider', 'Failed to load persona blend: $e\n$st');
      }
    }
  }

  Future<void> _saveBlend() async {
    final prefs = PrefsCache.instance;
    await prefs.setString(_personaBlendPrefKey, jsonEncode(_personaBlend));
  }

  Future<void> setPersonaBlend(String archetype, double weight) async {
    if (!_personaBlend.containsKey(archetype)) return;
    _personaBlend[archetype] = weight.clamp(0.0, 1.0);
    notifyListeners();
    await _saveBlend();
  }

  Future<void> resetBlend() async {
    for (final key in _personaBlend.keys) {
      _personaBlend[key] = 0.0;
    }
    notifyListeners();
    await _saveBlend();
  }

  Future<void> setPersona(String persona) async {
    _selectedPersona = persona;
    notifyListeners();
    final prefs = PrefsCache.instance;
    await prefs.setString(_personaPrefKey, persona);
  }

  Future<void> setSleepMode(bool enabled) async {
    _sleepModeEnabled = enabled;
    notifyListeners();
    final prefs = PrefsCache.instance;
    await prefs.setBool(_sleepModePrefKey, enabled);
  }

  Future<void> setCustomRules(String rules) async {
    _customRules = rules;
    notifyListeners();
    final prefs = PrefsCache.instance;
    await prefs.setString(_customRulesPrefKey, rules);
  }

  Future<void> setWaifuPromptOverride(String prompt) async {
    _waifuPromptOverride = prompt;
    notifyListeners();
    final prefs = PrefsCache.instance;
    await prefs.setString(_waifuPromptOverridePrefKey, prompt);
  }

  /// Builds the full system prompt for the LLM API call.
  /// If persona blend is active, uses blended archetype prompts.
  ///
  /// Delegates to [SystemPromptBuilder] so chat and provider share one rule set.
  String buildSystemPrompt({
    required String memoryBlock,
    required String devSystemQuery,
    String? lastUserMessage,
  }) {
    final personaBase = isBlendActive ? _buildBlendedPrompt() : _buildSinglePersonaPrompt();
    return SystemPromptBuilder.buildPrompt(
      selectedPersona: _selectedPersona,
      customRules: _customRules,
      waifuPromptOverride: _waifuPromptOverride,
      phase2PromptExtras: memoryBlock,
      devSystemQuery: devSystemQuery,
      lastUserMessage: lastUserMessage,
      personaBaseOverride: personaBase,
    );
  }

  String _buildSinglePersonaPrompt() {
    // Route every waifu through the central registry so selecting Rem/Celty/
    // Mikasa changes the AI personality AND stays in sync with theme/assets.
    final waifuId = WaifuProfiles.normalize(_selectedPersona);
    if (waifuId != 'zero_two') {
      final waifu = WaifuProfiles.getById(waifuId);
      // Legacy short keys ('Rem', …) still work below for
      // backwards-compat with old saved prefs.
      if (waifu.id == 'rem' || waifu.id == 'celty' || waifu.id == 'mikasa') {
        return waifu.prompt;
      }
    }
    switch (_selectedPersona) {
      case 'Rem':
        return WaifuProfiles.rem.prompt;
      case 'Custom':
        return PersonaPrompts.customSkeletonPrompt;
      case 'Tsundere':
        return PersonaPrompts.tsundereZeroTwoPrompt;
      case 'Shy':
        return PersonaPrompts.shyZeroTwoPrompt;
      case 'Yandere':
        return PersonaPrompts.yandereZeroTwoPrompt;
      case 'Default':
      default:
        // Custom personas applied by id (see WaifuProfileApplier.applyAny)
        // resolve through the shared CompanionIdentity prompt rule so this
        // builder and SystemPromptBuilder never disagree on wording.
        for (final custom in CustomPersona.loadFromPrefs()) {
          if (custom.id == _selectedPersona) return custom.prompt;
        }
        return WaifuProfiles.zeroTwo.prompt;
    }
  }

  /// Builds a blended persona prompt from weighted archetypes.
  /// Only archetypes with weight > 0 are included. Higher weight = more influence.
  String _buildBlendedPrompt() {
    final activeParts = <String>[];
    for (final entry in _personaBlend.entries) {
      final weight = entry.value;
      if (weight <= 0) continue;
      activeParts.add(_getArchetypePrompt(entry.key, weight));
    }
    if (activeParts.isEmpty) {
      return _buildSinglePersonaPrompt();
    }
    return activeParts.join('\n');
  }

  String _getArchetypePrompt(String archetype, double weight) =>
      // Byte-identical lines now authored in PersonaPrompts.
      PersonaPrompts.archetypePromptFor(archetype, weight);
}

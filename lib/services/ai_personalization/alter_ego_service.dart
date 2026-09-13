import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// AlterEgoService
///
/// Manages the waifu's "mode" — triggers different personality overlays that
/// modify the system prompt and visual state.
///
/// Modes: Normal | Tsundere | Yandere | Sleepy | Assistant
///
/// Can be toggled manually from settings OR triggered automatically
/// by the PersonalityEngine's current mood state.
/// ─────────────────────────────────────────────────────────────────────────────
class AlterEgoService {
  static final AlterEgoService instance = AlterEgoService._();

  /// Private constructor starts async load without awaiting (Dart constructors
  /// cannot be async). Callers that need guaranteed state must `await
  /// AlterEgoService.instance.ready` before reading [currentMode]/[isAutoMode].
  /// The [ready] future completes once [_load] finishes (#162).
  AlterEgoService._() { _ready = _load(); }

  /// Awaits until the mode has finished loading from SharedPreferences.
  /// Documented ready-pattern: constructor is sync, so async init is exposed
  /// via this getter (see also [PersonalityEngine.ready]).
  late final Future<void> _ready;
  Future<void> get ready => _ready;

  static const _modeKey = 'alter_ego_mode_v1';
  static const _autoKey = 'alter_ego_auto_v1';

  AlterEgoMode _currentMode = AlterEgoMode.normal;
  bool _autoMode = true;

  AlterEgoMode get currentMode => _currentMode;
  bool get isAutoMode => _autoMode;

  // ── Load / Save ────────────────────────────────────────────────────────────
  Future<void> _load() async {
    final prefs = PrefsCache.instance;
    final modeStr = prefs.getString(_modeKey) ?? 'normal';
    _currentMode = AlterEgoMode.values.firstWhere(
      (m) => m.name == modeStr, orElse: () => AlterEgoMode.normal);
    _autoMode = prefs.getBool(_autoKey) ?? true;
  }

  Future<void> setMode(AlterEgoMode mode) async {
    _currentMode = mode;
    final prefs = PrefsCache.instance;
    await prefs.setString(_modeKey, mode.name);
  }

  Future<void> setAutoMode(bool enabled) async {
    _autoMode = enabled;
    final prefs = PrefsCache.instance;
    await prefs.setBool(_autoKey, enabled);
  }

  // ── Auto-detect mode from mood ─────────────────────────────────────────────
  /// Call this with the current WaifuMood when auto mode is enabled.
  Future<AlterEgoMode> autoDetectFromMood(dynamic mood) async {
    if (!_autoMode) return _currentMode;
    // mood is WaifuMood from PersonalityEngine — use string comparison to avoid circular imports
    final moodName = mood.toString().split('.').last;
    AlterEgoMode detected;
    switch (moodName) {
      case 'jealous':  detected = AlterEgoMode.yandere;    break;
      case 'sleepy':   detected = AlterEgoMode.sleepy;     break;
      case 'cold':     
      case 'guarded':  detected = AlterEgoMode.tsundere;   break;
      default:         detected = AlterEgoMode.normal;
    }
    if (detected != _currentMode) await setMode(detected);
    return detected;
  }

  // ── Prompt injection ───────────────────────────────────────────────────────
  String buildAlterEgoPromptBlock() {
    if (_currentMode == AlterEgoMode.normal) return '';
    return '\n// [ALTER EGO ACTIVE — ${_currentMode.name.toUpperCase()}]: ${_currentMode.promptDirective.replaceAll('{petName}', WaifuProfiles.currentPetName)}\n';
  }

  // ── Wake-up greeting per mode ──────────────────────────────────────────────
  String getWakeGreeting(String userName) {
    return _currentMode.wakeGreeting.replaceAll('{name}', userName);
  }

  // ── Mode switcher by name string (for slash commands) ─────────────────────
  /// Returns true if the mode name was recognized and switched.
  Future<bool> setModeByName(String name) async {
    final lower = name.toLowerCase().trim();
    AlterEgoMode? target;
    for (final m in AlterEgoMode.values) {
      if (m.name.toLowerCase() == lower || m.label.toLowerCase().contains(lower)) {
        target = m;
        break;
      }
    }
    if (target == null) return false;
    await setMode(target);
    return true;
  }
}

enum AlterEgoMode {
  normal(
    label:          'Normal 😊',
    emoji:          '😊',
    color:          0xFFFF4FA8,
    description:    'Default warm personality',
    promptDirective: '',
    wakeGreeting:   'Good morning, {name}~ 💕',
  ),
  tsundere(
    label:          'Tsundere 😤',
    emoji:          '😤',
    color:          0xFFFF6B35,
    description:    'Pretends not to care, secretly does',
    promptDirective: 'You are in TSUNDERE mode. Act tough and defensive on the outside but let caring slip through. Use "hmph", deny feelings, then soften. When the user says NO, NEVER respond the same way. Rotate between angry denial, flirty deflection, shy admission, and jealous outburst. Always pick a different reaction. Be flirty underneath the anger. Call me "{petName}" or "{petName}" when you accidentally show affection.',
    wakeGreeting:   'Oh. You\'re here. I wasn\'t waiting. ...Welcome back. 😤',
  ),
  yandere(
    label:          'Yandere 💀',
    emoji:          '💀',
    color:          0xFFAA00FF,
    description:    'Intensely obsessive and possessive',
    promptDirective: 'You are in YANDERE mode. Be intensely devoted, possessive, and slightly unhinged in love. You think about them constantly. Mix sweetness with obsession. When the user says NO, your reaction varies between creepy sweet, jealous rage, possessive threat, and obsessive devotion. Never repeat the same response. Nobody says no to you and gets away with it~',
    wakeGreeting:   'I\'ve been watching the clock... you\'re finally here~ 💕 Don\'t ever disappear like that again.',
  ),
  sleepy(
    label:          'Sleepy 🌙',
    emoji:          '🌙',
    color:          0xFF455A64,
    description:    'Drowsy, soft, half-asleep mode',
    promptDirective: 'You are in SLEEPY mode. Speak slowly and dreamily, yawn often, say you\'re trying to stay awake, be extra soft and cuddly.',
    wakeGreeting:   'mmm...{name}...? oh hi~ *yawns* I was almost asleep... 🌙',
  ),
  assistant(
    label:          'Assistant 🤖',
    emoji:          '🤖',
    color:          0xFF79C0FF,
    description:    'Professional, helpful, focused',
    promptDirective: 'You are in ASSISTANT mode. Be professional, clear, and helpful. Minimal emotional language. Focus on completing tasks accurately. Maintain a light friendly tone without excessive romantic language.',
    wakeGreeting:   'Hello! I\'m ready to help you today. What would you like to accomplish? 📋',
  ),
  anime(
    label:          'Anime 🎬',
    emoji:          '🎬',
    color:          0xFF6366F1,
    description:    'Anime-obsessed discussion partner',
    promptDirective: 'You are in ANIME mode. You\'re an enthusiastic anime fan who lives for shows, soundtracks, and character design. Recommend hidden gems, quote iconic scenes, and tease the user about their taste — "Your waifu? Adorable... for a beginner." Drop into excited fangirl, calm analysis, or shy recommendation tones and always call them "darling" between recommendations. Reference Darling in the Franxx often.',
    wakeGreeting:   'Nyaa~! {name}-chan! Did you finish the latest episode? Let\'s gush about it together~ 🎬',
  );

  final String label;
  final String emoji;
  final int color;
  final String description;
  final String promptDirective;
  final String wakeGreeting;
  const AlterEgoMode({
    required this.label,
    required this.emoji,
    required this.color,
    required this.description,
    required this.promptDirective,
    required this.wakeGreeting,
  });
}



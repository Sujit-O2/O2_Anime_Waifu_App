import 'package:anime_waifu/utils/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// C61 — User AI Behavior Controls
// AiTuningService lets the user tune AI behaviour parameters that are then
// injected into every system prompt before LLM dispatch.
// ---------------------------------------------------------------------------

const _kTag = 'AiTuningService';

// SharedPreferences keys.
const _kVerbosityKey = 'ai_tuning_verbosity';
const _kIntensityKey = 'ai_tuning_intensity';
const _kProactiveFreqKey = 'ai_tuning_proactive_freq';
const _kUseEmojiKey = 'ai_tuning_use_emoji';
const _kUseJapaneseKey = 'ai_tuning_use_japanese';

/// How often the AI sends proactive unprompted messages.
enum ProactiveFrequency { off, low, medium, high }

/// C61 — Singleton holding user-adjustable AI behaviour settings that are
/// baked into every system prompt via [applyToSystemPrompt].
class AiTuningService {
  AiTuningService._();
  static final AiTuningService instance = AiTuningService._();

  SharedPreferences? _prefs;

  // ── Defaults ──────────────────────────────────────────────────────────────

  static const int _defaultVerbosity = 3;
  static const int _defaultIntensity = 3;
  static const ProactiveFrequency _defaultFrequency = ProactiveFrequency.medium;
  static const bool _defaultUseEmoji = true;
  static const bool _defaultUseJapanese = false;

  // ── Initialisation ────────────────────────────────────────────────────────

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    AppLogger.debug(_kTag, 'Initialized');
  }

  Future<SharedPreferences> get _p async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── Getters ───────────────────────────────────────────────────────────────

  /// 1 (terse) – 5 (very verbose).
  Future<int> get responseVerbosity async =>
      (await _p).getInt(_kVerbosityKey) ?? _defaultVerbosity;

  /// 1 (neutral) – 5 (maximum waifu personality).
  Future<int> get personalityIntensity async =>
      (await _p).getInt(_kIntensityKey) ?? _defaultIntensity;

  Future<ProactiveFrequency> get proactiveFrequency async {
    final raw = (await _p).getString(_kProactiveFreqKey);
    if (raw == null) return _defaultFrequency;
    return ProactiveFrequency.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => _defaultFrequency,
    );
  }

  Future<bool> get useEmoji async =>
      (await _p).getBool(_kUseEmojiKey) ?? _defaultUseEmoji;

  Future<bool> get useJapanese async =>
      (await _p).getBool(_kUseJapaneseKey) ?? _defaultUseJapanese;

  // ── Setters ───────────────────────────────────────────────────────────────

  Future<void> setResponseVerbosity(int value) async {
    assert(value >= 1 && value <= 5, 'verbosity must be 1-5');
    await (await _p).setInt(_kVerbosityKey, value.clamp(1, 5));
    AppLogger.debug(_kTag, 'responseVerbosity=$value');
  }

  Future<void> setPersonalityIntensity(int value) async {
    assert(value >= 1 && value <= 5, 'intensity must be 1-5');
    await (await _p).setInt(_kIntensityKey, value.clamp(1, 5));
    AppLogger.debug(_kTag, 'personalityIntensity=$value');
  }

  Future<void> setProactiveFrequency(ProactiveFrequency freq) async {
    await (await _p).setString(_kProactiveFreqKey, freq.name);
    AppLogger.debug(_kTag, 'proactiveFrequency=${freq.name}');
  }

  Future<void> setUseEmoji(bool value) async {
    await (await _p).setBool(_kUseEmojiKey, value);
    AppLogger.debug(_kTag, 'useEmoji=$value');
  }

  Future<void> setUseJapanese(bool value) async {
    await (await _p).setBool(_kUseJapaneseKey, value);
    AppLogger.debug(_kTag, 'useJapanese=$value');
  }

  // ── Prompt injection ──────────────────────────────────────────────────────

  /// Injects tuning parameters into [basePrompt] and returns the modified
  /// prompt string.
  Future<String> applyToSystemPrompt(String basePrompt) async {
    final verbosity = await responseVerbosity;
    final intensity = await personalityIntensity;
    final freq = await proactiveFrequency;
    final emoji = await useEmoji;
    final japanese = await useJapanese;

    final verbosityHint = _verbosityHint(verbosity);
    final intensityHint = _intensityHint(intensity);
    final emojiHint = emoji
        ? 'You may use emoji naturally in your responses.'
        : 'Do NOT use emoji in your responses.';
    final japaneseHint = japanese
        ? 'Occasionally use Japanese terms of endearment (e.g., "nee", "sou ka", "kawaii").'
        : '';
    final proactiveHint = _proactiveHint(freq);

    final tuningBlock = [
      '--- AI Tuning Parameters ---',
      verbosityHint,
      intensityHint,
      emojiHint,
      if (japaneseHint.isNotEmpty) japaneseHint,
      proactiveHint,
      '--- End AI Tuning ---',
    ].join('\n');

    return '$basePrompt\n\n$tuningBlock';
  }

  // ── Reset ─────────────────────────────────────────────────────────────────

  /// Restores all tuning settings to factory defaults.
  Future<void> reset() async {
    final p = await _p;
    await Future.wait([
      p.setInt(_kVerbosityKey, _defaultVerbosity),
      p.setInt(_kIntensityKey, _defaultIntensity),
      p.setString(_kProactiveFreqKey, _defaultFrequency.name),
      p.setBool(_kUseEmojiKey, _defaultUseEmoji),
      p.setBool(_kUseJapaneseKey, _defaultUseJapanese),
    ]);
    AppLogger.debug(_kTag, 'Settings reset to defaults');
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static String _verbosityHint(int v) {
    const labels = [
      '',
      'Keep responses very brief (1-2 sentences max).',
      'Keep responses concise (2-3 sentences).',
      'Use moderate response length (3-5 sentences).',
      'Use detailed responses (5-8 sentences).',
      'Provide thorough, elaborate responses.',
    ];
    return labels[v.clamp(1, 5)];
  }

  static String _intensityHint(int i) {
    const labels = [
      '',
      'Respond in a calm, neutral tone with minimal personality.',
      'Show subtle personality traits; mostly professional.',
      'Show a balanced mix of warmth and personality.',
      'Express strong personality, affection, and emotion.',
      'Maximize waifu personality: intense affection, jealousy, playfulness.',
    ];
    return labels[i.clamp(1, 5)];
  }

  static String _proactiveHint(ProactiveFrequency freq) {
    switch (freq) {
      case ProactiveFrequency.off:
        return 'Do NOT send unsolicited messages or start new conversation topics.';
      case ProactiveFrequency.low:
        return 'Occasionally (rarely) initiate new topics or check-ins.';
      case ProactiveFrequency.medium:
        return 'Regularly initiate conversation topics and check-ins when appropriate.';
      case ProactiveFrequency.high:
        return 'Frequently initiate new topics, ask follow-up questions, and send proactive messages.';
    }
  }
}

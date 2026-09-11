/// Application-wide constants
/// Centralizes all magic strings and configuration values
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SHARED PREFERENCES KEYS
// ═══════════════════════════════════════════════════════════════════════════

class PrefsKeys {
  // Wake Word & Voice
  static const String wakeWordEnabled = 'wake_word_enabled';
  static const String voiceModel = 'voice_model';
  static const String sttProvider = 'stt_provider';
  static const String sttLangOverride = 'dev_stt_lang_override';
  static const String sttTimeoutOverride = 'dev_stt_timeout_override';

  // Timers & Intervals
  static const String idleTimerEnabled = 'idle_timer_enabled';
  static const String idleDurationSeconds = 'idle_duration_seconds';
  static const String proactiveIntervalSeconds = 'proactive_interval_seconds';
  static const String proactiveRandomEnabled = 'proactive_random_enabled';
  static const String proactiveEnabled = 'proactive_enabled';

  // Assistant Mode
  static const String assistantModeEnabled = 'assistant_mode_enabled';

  // Persona & AI
  static const String selectedPersona = 'selected_persona_v1';
  static const String customPersonasList = 'custom_personas_list_v1';
  static const String sleepModeEnabled = 'sleep_mode_enabled_v1';
  static const String lastSummaryDate = 'last_summary_date_v1';

  // UI Settings
  static const String appThemeIndex = 'app_theme_index';
  static const String themeAccentColor = 'flutter.theme_accent_color';
  static const String customBgUrl = 'flutter.custom_bg_url';
  static const String showTimestamps = 'flutter.show_timestamps';
  static const String hapticFeedback = 'flutter.haptic_feedback';
  static const String wakePopupEnabled = 'flutter.wake_popup_enabled';
  static const String soundOnWake = 'flutter.sound_on_wake';
  static const String showChatHint = 'flutter.show_chat_hint';
  static const String wallpaperBrightness = 'flutter.wallpaper_brightness';
  static const String responseLengthMode = 'flutter.response_length_mode';
  static const String chatTextSize = 'flutter.chat_text_size';
  static const String autoScrollChat = 'flutter.auto_scroll_chat';
  static const String ttsSpeed = 'flutter.tts_speed';

  // Dual Voice
  static const String dualVoiceEnabled = 'dual_voice_enabled_v1';
  static const String dualVoiceSecondary = 'dual_voice_secondary_v1';
  static const String dualVoiceTurn = 'dual_voice_turn_v1';

  // Advanced Settings
  static const String liteModeEnabled = 'lite_mode_enabled_v1';
  static const String appLockEnabled = 'app_lock_enabled';
  static const String appLockPin = 'app_lock_pin';
  static const String appLockPinFallback = 'app_lock_pin_fallback';
  static const String advancedMemoryLimit = 'flutter.advanced_memory_limit';
  static const String advancedDebugLogs = 'flutter.advanced_debug_logs';
  static const String advancedStrictWake = 'flutter.advanced_strict_wake';

  // Custom Images
  static const String chatImageAsset = 'flutter.chat_image_asset';
  static const String chatImageFromSystem = 'flutter.chat_image_from_system';
  static const String chatImageCustomPath = 'flutter.chat_image_custom_path';
  static const String appIconImageAsset = 'flutter.app_icon_image_asset';
  static const String appIconFromCustom = 'flutter.app_icon_from_custom';
  static const String appIconCustomPath = 'flutter.app_icon_custom_path';

  // Developer Overrides
  static const String devApiKeyOverride = 'dev_api_key_override';
  static const String devModelOverride = 'dev_model_override';
  static const String devApiUrlOverride = 'dev_api_url_override';
  static const String devSystemQuery = 'dev_system_query';
  static const String devWakeKeyOverride = 'dev_wake_key_override';
  static const String devTtsApiKeyOverride = 'dev_tts_api_key_override';
  static const String devTtsModelOverride = 'dev_tts_model_override';
  static const String devTtsVoiceOverride = 'dev_tts_voice_override';
  static const String devBrevoApiKeyOverride = 'dev_brevo_api_key_override';

  // Memory & Consolidation
  static const String lastConsolidationMs = 'last_consolidation_ms';
  static const String pendingProactiveMessages = 'pending_proactive_messages';

  // Alarm
  static const String alarmTriggered = 'alarm_triggered';

  // City & location — user-configurable via Defaults
  static const String defaultCityPrefs = 'flutter.default_city';

  // AI Personality
  static const String aiPersonalityPrompt = 'ai_personality_prompt';
  static const String autoLearningPrefs = 'auto_learning_prefs';

  // Memory Architecture
  static const String memoryStackData = 'memory_stack_data';
  static const String knowledgeGraphData = 'knowledge_graph_data';

  // Health Dashboard
  static const String stepsGoal = 'health_steps_goal_v1';
  static const String hydrationGoalMl = 'health_hydration_goal_v1';
  static const String calorieGoalKcal = 'health_calorie_goal_v1';
}

// ═══════════════════════════════════════════════════════════════════════════
// API & NETWORK
// ═══════════════════════════════════════════════════════════════════════════

class ApiConfig {
  static const Duration chatTimeout = Duration(seconds: 25);
  static const Duration mailTimeout = Duration(seconds: 20);
  static const Duration sttTimeout = Duration(seconds: 10);
  static const Duration wakeVerificationTimeout = Duration(seconds: 6);

  // TODO(#31): Move API URLs to .env / remote config — getters read dotenv.env with hardcoded fallback.
  // Allows overriding per-environment via .env: GROQ_API_URL, GROQ_MODEL, BREVO_API_URL, etc.
  static String get defaultApiUrl => groqChatUrl;

  // #305: single source of truth for Groq endpoints so the host isn't
  // copy-pasted across 15+ files.
  static String get groqBaseUrl =>
      (dotenv.env['GROQ_API_URL'] ?? 'https://api.groq.com/openai/v1')
          .replaceFirst(RegExp(r'/chat/completions\$'), '');
  static String get groqChatUrl => '$groqBaseUrl/chat/completions';
  static String get groqSpeechUrl => '$groqBaseUrl/audio/speech';
  static String get groqTranscriptionUrl => '$groqBaseUrl/audio/transcriptions';

  static String get defaultModel =>
      dotenv.env['GROQ_MODEL'] ?? 'openai/gpt-oss-120b';
  static String get brevoApiUrl =>
      dotenv.env['BREVO_API_URL'] ?? 'https://api.brevo.com/v3/smtp/email';
  static String get openWeatherApiUrl =>
      dotenv.env['OPENWEATHER_API_URL'] ?? 'https://api.openweathermap.org/data/2.5/weather';
  static String get safebooruApiUrl =>
      dotenv.env['SAFEBOORU_API_URL'] ?? 'https://safebooru.org/index.php';

  // Fallback models for retry logic — 120b first as default beast
  static const List<String> fallbackModels = [
    'openai/gpt-oss-120b',
    'openai/gpt-oss-20b',
    'meta-llama/llama-4-maverick-17b-128e-instruct',
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.3-70b-versatile',
    'qwen/qwen3-32b',
    'moonshotai/kimi-k2-instruct',
  ];
}

// ═══════════════════════════════════════════════════════════════════════════
// APP LIMITS & THRESHOLDS
// ═══════════════════════════════════════════════════════════════════════════

class AppLimits {
  static const int maxConversationMessages = 50;
  static const int maxPayloadMessages = 20;
  static const int maxMemoryMessages = 15;
  static const int maxScheduledMsgCacheSize = 1000; // Clear after this

  // Achievement thresholds
  static const int achievement100Points = 100;
  static const int achievement500Points = 500;
  static const int achievement1000Points = 1000;
  static const int achievementPointTolerance = 5; // Allow ±5 points

  // Wake word
  static const Duration wakeDetectCooldown = Duration(seconds: 4);

// Proactive intervals (seconds)
  static const List<int> proactiveRandomIntervals = [
    2700, // 45m
    5400, // 1.5h
    10800, // 3h
    18000, // 5h
    28800, // 8h
  ];

  // Pagination
  static const int pageSize = 20;
}

// ═══════════════════════════════════════════════════════════════════════════
// SECURITY
// ═══════════════════════════════════════════════════════════════════════════

class SecurityConfig {
  // Vault key derived from app identity — stable across years.
  // Uses a fixed salt + app identity so the key never changes.
  // IMPORTANT: In production, this should be loaded from secure storage
  // (Android Keystore / iOS Keychain) or environment variables.
  static String get vaultEncryptionKey =>
      const String.fromEnvironment('VAULT_KEY', defaultValue: 'o2-waifu-stable-vault-sec-v2');

  // Audit events
  static const String auditPinSet = 'pin_set';
  static const String auditPinVerifyFailed = 'pin_verification_failed';
  static const String auditPinVerifyError = 'pin_verification_error';
  static const String auditNoteCreated = 'secret_note_created';
  static const String auditNoteDeleted = 'secret_note_deleted';
  static const String auditNotesCleared = 'secret_notes_cleared';
  static const String auditAccountDeleted = 'account_deleted';
}

// ═══════════════════════════════════════════════════════════════════════════
// DEFAULT VALUES
// ═══════════════════════════════════════════════════════════════════════════

class Defaults {
  // Configure these in .env — do not hardcode personal emails
  static const String defaultEmail = '';
  static const String defaultSenderEmail = '';
  // #29: defaultCity is now configurable via SharedPreferences/PrefsCache.
  // Read with fallback so existing code stays compatible. Use setDefaultCity() to persist.
  static const String _fallbackCity = 'Bhubaneswar';
  static String get defaultCity {
    // Also respect .env override if provided (DEFAULT_CITY)
    final envCity = dotenv.env['DEFAULT_CITY']?.trim();
    if (envCity != null && envCity.isNotEmpty) return envCity;
    try {
      final stored = PrefsCache.instance.getString(PrefsKeys.defaultCityPrefs);
      if (stored != null && stored.trim().isNotEmpty) return stored.trim();
    } catch (_) {
      // PrefsCache not yet initialized or no stored value — fall back
    }
    return _fallbackCity;
  }

  /// Persist user's preferred city for [defaultCity] getter.
  static Future<void> setDefaultCity(String city) async {
    try {
      await PrefsCache.instance.setString(PrefsKeys.defaultCityPrefs, city.trim());
    } catch (_) {}
  }

  static const String defaultPersona = 'Default';
  static const String defaultVoiceModel = 'english';
  static const String defaultSttProvider = 'groq';

  static const int defaultIdleDurationSeconds = 600; // 10 min
  static const int defaultProactiveIntervalSeconds = 1800; // 30 min
  static const double defaultTtsSpeed = 1.0;
  static const double defaultWallpaperBrightness = 0.5;
}

// ═══════════════════════════════════════════════════════════════════════════
// FIRESTORE COLLECTIONS
// ═══════════════════════════════════════════════════════════════════════════

class FirestoreCollections {
  static const String chats = 'chats';
  static const String profiles = 'profiles';
  static const String vault = 'vault';
  static const String memory = 'memory';
  static const String quests = 'quests';
  static const String mood = 'mood';
  static const String settings = 'settings';
  static const String alarm = 'alarm';
  static const String scores = 'scores';
  static const String achievements = 'achievements';
  static const String affection = 'affection';
  static const String analyticsEvents = 'analytics_events';
  static const String crashReports = 'crash_reports';
  static const String voiceCommandHistory = 'voice_command_history';
  static const String activityFeed = 'activity_feed';
  static const String offlineSessions = 'offline_sessions';
  static const String pendingOperations = 'pending_operations';
  static const String adminLogs = 'admin_logs';
}

// ═══════════════════════════════════════════════════════════════════════════
// REGEX PATTERNS
// ═══════════════════════════════════════════════════════════════════════════

class RegexPatterns {
  static const String emailRegex = r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$';
  static const String passwordRegex =
      r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*#?&]{8,}$';
  static const String usernameRegex = r'^[a-zA-Z0-9_]{3,20}$';
  static const String phoneRegex = r'^\+?[\d\s-]{10,}$';
  static const String urlRegex = r'^https?:\/\/[\w\-]+(\.[\w\-]+)+[/#?]?.*$';
}

// ═══════════════════════════════════════════════════════════════════════════
// ASSET PATHS
// ═══════════════════════════════════════════════════════════════════════════

/// Bundled asset paths.
///
/// #221: use these constants instead of repeating string literals — a typo in
/// a literal only shows up at runtime (as a silent `errorBuilder` fallback).
/// Every path here is registered under `assets/img/` in `pubspec.yaml`.
class AppAssets {
  const AppAssets._();

  /// Zero Two portrait — used for avatars and hero images.
  static const String waifuPortrait = 'assets/img/z2s.jpg';

  /// Alternate portrait.
  static const String waifuPortraitAlt = 'assets/img/z12.jpg';

  /// App logo / icon source.
  static const String appLogo = 'assets/img/logi.jpg';

  /// Default chat/scene backgrounds.
  static const String background = 'assets/img/bg.jpg';
  static const String backgroundAlt = 'assets/img/bg2.jpg';

  /// Notification large icon.
  static const String notificationIcon = 'assets/img/front.png';
}

/// Cached SharedPreferences singleton — avoids repeated disk reads.
/// Call [PrefsCache.instance] once, then reuse everywhere.
class PrefsCache {
  PrefsCache._();
  static SharedPreferences? _prefs;
  static SharedPreferences get instance {
    if (_prefs == null) {
      throw StateError('PrefsCache not initialized — call PrefsCache.ensureInitialized() first');
    }
    return _prefs!;
  }
  static Future<SharedPreferences> ensureInitialized() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }
  /// Reset the cached instance (used in tests).
  static void reset() {
    _prefs = null;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// APPEARANCE CONSTANTS
// ═══════════════════════════════════════════════════════════════════════════

class AppearanceConstants {
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double defaultRadius = 12.0;
  static const double smallRadius = 8.0;
  static const double largeRadius = 16.0;
  static const double paddingSmall = 8.0;
  static const double paddingLarge = 24.0;
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);
}

/// SharedPreferences keys — single source of truth for persisted settings.
///
/// Extracted from `constants.dart` (see C6) to prevent that file from
/// bloating. Re-exported via `constants.dart` so existing imports keep working.
library;

/// Keys for all persisted preferences.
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

  // Wake word audio pipeline (AE2 / AE3)
  /// VAD sensitivity multiplier for the on-device wake-word gate.
  ///
  /// Stored as a `double` in [0.1, 10.0]; default 1.0.
  /// Exposed in the Wake Word settings screen as a 0.0–1.0 UI slider that is
  /// linearly mapped to the [0.1, 10.0] internal range before persisting.
  static const String wakeVadSensitivity = 'wake_vad_sensitivity_v1';

  /// Whether the VAD silence gate is enabled (AE2).
  static const String wakeVadEnabled = 'wake_vad_enabled_v1';

  /// User-facing wake-word sensitivity slider value (AE3).
  ///
  /// Stored as a `double` in [0.0, 1.0]; default 0.7.
  /// Higher values make the detector more sensitive (lowers the confirmation
  /// threshold), lower values reduce false positives at the cost of needing a
  /// clearer utterance.
  ///
  /// The settings UI writes this key directly.  [WakeWordService] reads it via
  /// [PrefsCache] during [init] and maps it onto [_detectionThreshold].
  static const String wakeWordSensitivity = 'wake_word_sensitivity_v1';

  /// Whether the auto-calibration phase has run at least once (AE5).
  ///
  /// Set to `true` after the 2-second ambient noise measurement completes so
  /// the calibration is skipped on subsequent launches.
  static const String wakeCalibrationDone = 'wake_calibration_done_v1';

  /// Persisted ambient noise floor RMS measured during calibration (AE5).
  ///
  /// Stored as a `double`.  [WakeWordService] uses this as the base for
  /// [_energyFloor] so the engine adapts to the user's environment rather than
  /// relying on the hardcoded 0.004 default.
  static const String wakeNoiseFloorRms = 'wake_noise_floor_rms_v1';

  static const String outfitV1 = 'flutter.outfit_v1';
}

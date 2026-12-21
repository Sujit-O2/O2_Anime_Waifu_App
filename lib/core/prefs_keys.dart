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
  static const String ttsEnabled = 'tts_enabled';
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
  static const String moodAutoActionsEnabled = 'mood_auto_actions_enabled_v1';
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

  /// FEAT-VOX-004: whether battery-adaptive wake-word duty cycling is on.
  ///
  /// Defaults to `true`; when off the listener always uses the performance
  /// profile (every chunk, stock VAD windows).
  static const String wakePowerAdaptiveEnabled = 'wake_power_adaptive_v1';

  /// FEAT-VOX-004: JSON-encoded battery level samples backing the drain
  /// estimator (`%`/h).  Owned by `WakePowerManager`.
  static const String wakePowerDrainSamples = 'wake_power_drain_samples_v1';

  /// FEAT-AI-005: whether the on-device SLM fallback path is enabled.
  ///
  /// When `false`, every offline request goes straight to the keyword-based
  /// offline AI service and no model download is attempted.
  static const String offlineSlmEnabled = 'offline_slm_enabled_v1';

  static const String outfitV1 = 'flutter.outfit_v1';

  // Onboarding progress (P1/P6/P12)
  /// Index of the last onboarding carousel page the user actually reached.
  /// Lets a first run resume instead of restarting from page 0.
  static const String onboardingTourPage = 'onboarding_tour_page_v1';

  /// Index of the last completed profile-setup sub-step (0-4).
  /// Lets the 5-step wizard resume instead of restarting from step 0.
  static const String onboardingProfileStep = 'onboarding_profile_step_v1';

  /// Whether the pre-permission rationale screen has been shown.
  static const String permissionsRationaleDone =
      'permissions_rationale_done_v1';

  /// Lifestyle goals / focus areas selected during onboarding (JSON list).
  /// Empty means "not answered" — used to personalise daily goals.
  static const String lifestyleGoals = 'lifestyle_goals_v1';

  /// Preferred response tone picked during onboarding (see `ResponseTone`).
  static const String tonePreference = 'tone_preference_v1';

  /// AI personality mode selected on `ai_personality_modes_page`.
  /// The companion prompt override itself lives in [aiPersonalityPrompt].
  static const String aiPersonalityMode = 'ai_personality_mode';

  /// Whether the AI copilot suggestion engine is switched on.
  static const String aiCopilotEnabled = 'ai_copilot_enabled_v1';

  // Retention & streaks (P2/P8)
  /// Canonical day-streak book keeping, owned by `StreakService`.
  /// `streak_last` is an ISO date, the rest are ints.
  static const String streakLastActivityDate = 'streak_last_date_v2';
  static const String streakCurrentDays = 'streak_current_v2';
  static const String streakBestDays = 'streak_best_v2';
  static const String streakTotalDays = 'streak_total_days_v2';

  /// ISO dates (yyyy-MM-dd) of the last 7 days the user checked in.
  /// JSON-encoded `List<String>`.
  static const String streakWeekCheckins = 'streak_week_v2';

  /// Milestone index already celebrated, so the dialog only fires once.
  static const String lastCelebratedMilestone = 'last_celebrated_milestone_v1';
  static const String lastCelebratedLevel = 'last_celebrated_level_v1';

  // Daily ritual / goals (P7)
  /// JSON-encoded `List<bool>` completion state for the current day's goals.
  static const String dailyGoalsState = 'daily_goals_state_v1';

  /// ISO date the goal completion state above belongs to.
  static const String dailyGoalsDate = 'daily_goals_date_v1';

  /// JSON-encoded `Set<String>` of goal ids already paid out today, owned by
  /// `DailyGoalStore`. Written *before* the grant so a second tap cannot
  /// double-pay, and rolled back when a completion is undone so re-ticking
  /// pays out again (ROUTINE-004).
  static const String dailyGoalsAwarded = 'daily_goals_awarded_v1';

  /// ISO date the awarded-ledger above belongs to.
  static const String dailyGoalsAwardedDate = 'daily_goals_awarded_date_v1';

  /// JSON-encoded `List<String>` of per-goal ISO timestamps recording when each
  /// was *deliberately skipped* rather than merely incomplete (ROUTINE-005).
  static const String dailyGoalsSkipped = 'daily_goals_skipped_v1';

  /// JSON-encoded `List<String>` of routine ids the user dismissed from their
  /// suggestion list, so they stop coming back (ROUTINE-013).
  static const String dismissedRoutines = 'dismissed_routines_v1';

  // Interests (P30)
  /// Interests the user picked during onboarding (JSON-encoded `List<String>`).
  /// Empty/absent means "not answered" — used to bias the daily goal rotation.
  static const String userInterests = 'user_interests_v1';

  /// JSON-encoded user-authored seven-day daily ritual/wellness/leisure plan.
  static const String dailyJourney = 'daily_journey_v1';

  // Habit loops (P7)
  /// JSON-encoded `Map<String, int>` per-loop progress (count) for the owning
  /// day. The morning loop caps at 1 tap, the evening loop at 1 tap and the
  /// hydration loop at [int] glasses (cap 3/day).
  static const String habitLoopsState = 'habit_loops_state_v1';

  /// ISO date the [habitLoopsState] value above belongs to. A stale date means
  /// "no progress" — the counters are reset at day change, honestly.
  static const String habitLoopsDate = 'habit_loops_date_v1';

  /// JSON-encoded `Set<String>` of loop ids already paid out today, owned by
  /// `HabitLoopService`. Written *before* the grant (claim-before-grant), the
  /// same ordering rule the daily goals ledger uses, so a second tap can never
  /// double-pay and a crash can never pay again.
  static const String habitLoopsAwarded = 'habit_loops_awarded_v1';

  /// ISO date the [habitLoopsAwarded] ledger above belongs to.
  static const String habitLoopsAwardedDate = 'habit_loops_awarded_date_v1';

  /// JSON-encoded `Map<String, {current,best,lastDate}>` per-loop day-streaks.
  static const String habitLoopsStreaks = 'habit_loops_streaks_v1';

  // Gratitude moment (P31)
  /// JSON-encoded `{date, text}` — today's one-line gratitude note.
  static const String ritualGratitude = 'ritual_gratitude_v1';

  /// Whether the gratitude moment has already been paid today (5 points,
  /// once/day; edits never re-pay). Claim-before-grant like the goal ledger.
  static const String ritualGratitudeAwarded = 'ritual_gratitude_awarded_v1';

  /// ISO date the [ritualGratitudeAwarded] flag above belongs to.
  static const String ritualGratitudeAwardedDate =
      'ritual_gratitude_awarded_date_v1';

  // Games (GAME)
  /// Whether mini-game audio and background music may play at all. Game sounds
  /// previously had no persisted switch and defaulted to on, so a user who had
  /// muted the app still got music (GAME-014).
  static const String gameAudioEnabled = 'game_audio_enabled_v1';

  /// Whether to respect the OS "remove animations" accessibility setting in
  /// timed activities, replacing timed visual effects with static feedback
  /// (GAME-006).
  static const String gameReducedMotion = 'game_reduced_motion_v1';

  /// JSON-encoded `Map<String, int>` of reward grants already paid for a
  /// given activity run, keyed by `<gameId>:<sessionKey>`. `addPoints` is a
  /// plain increment with no dedup of its own, so any activity that can be
  /// replayed, retried, or re-entered must route its payout through this
  /// ledger first (GAME-002/GAME-010).
  static const String gameRewardLedger = 'game_reward_ledger_v1';

  /// ISO timestamp of the last activity/routine interaction, used to offer a
  /// genuinely no-pressure exit rather than implying work was lost (GAME-011).
  static const String gameLastSessionAt = 'game_last_session_at_v1';

  // Dual-Tier AI Guardrails (FEAT-AI-009)
  /// Whether Tier-2 friendly in-character redirections are enabled.
  /// When off, Tier-2 hits fall back to a Tier-1 hard block. Default on.
  static const String guardrailTier2Enabled = 'guardrail_tier2_enabled_v1';

  // Affective Mood State Engine (FEAT-AI-002)
  /// Persisted [CompanionMood] name of the companion mood engine.
  static const String companionMood = 'companion_mood_v1';

  /// Epoch-ms of the last mood transition.
  static const String companionMoodUpdatedAtMs = 'companion_mood_updated_at_v1';

  /// Interactions recorded today by the mood engine (resets on day change).
  static const String companionMoodInteractionsToday =
      'companion_mood_interactions_v1';

  /// ISO date (yyyy-MM-dd) the interaction counter above belongs to.
  static const String companionMoodInteractionsDate =
      'companion_mood_interactions_date_v1';

  // Zero-Telemetry Privacy Mode (FEAT-SEC-002)
  /// Whether Zero-Telemetry Local Privacy Mode is enabled. When true, the
  /// app disables Crashlytics collection and pauses Firestore/cloud sync.
  static const String zeroTelemetryMode = 'zero_telemetry_mode';

  // Lock Screen Companion Glance (FEAT-OS-004)
  /// Whether the lock-screen companion glance notification may be posted.
  static const String companionGlanceEnabled = 'companion_glance_enabled_v1';

  // Companion Quick Actions (avatar launcher)
  static const String companionQuickActionsEnabled =
      'companion_quick_actions_enabled_v1';
  static const String companionQuickActionEnabledIds =
      'companion_quick_action_enabled_ids_v1';
  static const String companionQuickActionOrder =
      'companion_quick_action_order_v1';
  static const String companionQuickActionPinned =
      'companion_quick_action_pinned_v1';
  static const String companionQuickActionLabels =
      'companion_quick_action_labels_v1';
  static const String companionQuickActionAnimations =
      'companion_quick_action_animations_v1';
  static const String companionQuickActionAnimationSpeed =
      'companion_quick_action_animation_speed_v1';
  static const String companionQuickActionHaptics =
      'companion_quick_action_haptics_v1';
  static const String companionQuickActionAutoClose =
      'companion_quick_action_auto_close_v1';
}

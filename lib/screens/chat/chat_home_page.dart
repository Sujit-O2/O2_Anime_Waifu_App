import 'package:anime_waifu/app.dart';
import 'package:anime_waifu/screens/chat/chat_settings_loader.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/core/state/app_state_lifecycle_coordinator.dart';
import 'package:anime_waifu/core/system_prompt_builder.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/services/companion/autonomous_companion_engine.dart';
import 'package:anime_waifu/services/avatar/avatar_lipsync_service.dart';
import 'package:anime_waifu/services/profile/profile_context_builder.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/screens/utilities/daily_ritual_page.dart';
// Screens now registered in AppRouter — only keep direct references
import 'package:anime_waifu/screens/utilities/features_hub_page.dart';
import 'package:anime_waifu/screens/utilities/main_themes.dart';
// Additional screen imports for part files
// Voice call screen removed per user request
import 'package:anime_waifu/services/ai/conversation_intent_classifier.dart';
import 'package:anime_waifu/services/ai/chat_request_context_builder.dart';
import 'package:anime_waifu/services/ai_personalization/alter_ego_service.dart';
import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';
import 'package:anime_waifu/services/ai_personalization/attention_focus_system.dart';
import 'package:anime_waifu/services/ai_personalization/context_awareness_service.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_memory_service.dart';
import 'package:anime_waifu/services/ai_personalization/mood_state_engine.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_moment_engine.dart';
import 'package:anime_waifu/services/ai_personalization/emotional_recovery_service.dart';
import 'package:anime_waifu/services/ai_personalization/personality_evolution_service.dart';
import 'package:anime_waifu/services/ai_personalization/multi_agent_brain.dart';
import 'package:anime_waifu/services/ai_personalization/personal_world_builder.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/ai_personalization/mood_auto_action.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart'
    as mood_service;
import 'package:anime_waifu/services/ui/mood_theme_service.dart' as mood_theme;
import 'package:anime_waifu/services/ai_personalization/proactive_ai_service.dart';
import 'package:anime_waifu/services/ai_personalization/real_world_presence_engine.dart';
import 'package:anime_waifu/services/ai_personalization/self_reflection_service.dart';
import 'package:anime_waifu/services/ai_personalization/simulated_life_loop.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/audio_voice/music_service.dart';
import 'package:anime_waifu/services/audio_voice/speech_cleanup.dart';
import 'package:anime_waifu/services/audio_voice/tts_sentence_queue.dart';
import 'package:anime_waifu/services/audio_voice/voice_emotion_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/services/database_storage/chat_history_restore_service.dart';
import 'package:anime_waifu/services/games_gamification/mini_game_service.dart';
import 'package:anime_waifu/services/integrations/contacts_lookup_service.dart';
import 'package:anime_waifu/services/integrations/open_app_service.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/services/memory_context/conversation_thread_memory.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/memory_context/memory_timeline_service.dart';
import 'package:anime_waifu/services/memory_context/rag_embedding_service.dart';
import 'package:anime_waifu/services/memory_context/semantic_memory_service.dart';
import 'package:anime_waifu/services/notifications_email/waifu_alarm_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/milestone_celebration.dart';
import 'package:anime_waifu/services/user_profile/habit_life_service.dart';
import 'package:anime_waifu/services/user_profile/jealousy_service.dart';
import 'package:anime_waifu/services/user_profile/life_events_service.dart';
import 'package:anime_waifu/services/user_profile/relationship_progression_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:anime_waifu/services/utilities_core/replicate_media_service.dart';
import 'package:anime_waifu/services/utilities_core/master_state_object.dart';
import 'package:anime_waifu/services/utilities_core/presence_message_generator.dart';
import 'package:anime_waifu/services/utilities_core/proactive_engine_service.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;

import 'package:anime_waifu/utils/api_call.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/screens/chat/chat_controller.dart';
import 'package:anime_waifu/screens/chat/chat_screen_components.dart';
import 'package:anime_waifu/screens/chat/chat_ui_helpers.dart';
import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:anime_waifu/services/audio_voice/edge_tts_voice_catalog.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:anime_waifu/services/utilities_core/adaptive_performance_engine.dart';
import 'package:anime_waifu/widgets/main_bottom_nav.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/widgets/o2_background_engine.dart';
import 'package:anime_waifu/widgets/premium_input_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'package:anime_waifu/services/launcher/launcher_selection_helper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';

import 'package:anime_waifu/widgets/liveliness_widgets.dart';
import 'package:anime_waifu/widgets/chat_bubble_renderer.dart';
import 'package:anime_waifu/widgets/chat_header_area.dart';
import 'package:anime_waifu/widgets/chat_message_list.dart';
import 'package:anime_waifu/screens/dev_config_sheet.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

import 'package:anime_waifu/screens/utilities/about_page.dart';
import 'package:anime_waifu/screens/utilities/main_debug.dart';
import 'package:anime_waifu/screens/utilities/main_dev_config.dart';
import 'package:anime_waifu/screens/utilities/main_drawer.dart';
import 'package:anime_waifu/screens/utilities/main_features.dart';
import 'package:anime_waifu/screens/utilities/main_notifications.dart';
import 'package:anime_waifu/screens/utilities/main_settings.dart';
import 'package:anime_waifu/screens/utilities/videos_page.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/navigation/embedded_back_bridge.dart';
import 'package:anime_waifu/core/security/permission_request_queue.dart';
import 'package:anime_waifu/features/companion_actions/companion_action.dart';
import 'package:anime_waifu/features/companion_actions/companion_action_registry.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_launcher.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_settings.dart';

class ChatHomePage extends StatefulWidget {
  /// When true, this page is a tab inside [LauncherShell] — the shell owns
  /// app-level back (tab exit / double-back exit) via [EmbeddedBackBridge],
  /// and this page must not call `SystemNavigator.pop()`.
  final bool embedInShell;

  const ChatHomePage({super.key, this.embedInShell = false});

  @override
  State<ChatHomePage> createState() => _ChatHomePageState();
}

// TODO(#298,#5) God Object — _ChatHomePageState was ~5843 lines (3500+ baseline).
// Extracted SystemPromptBuilder to lib/core/system_prompt_builder.dart (#14).
// Next steps: move API/image/voice logic to ChatController, TTS/STT to
// VoiceController, dispose/lifecycle to AppLifecycleMixin, and large
// build helpers (_buildDrawer etc.) to standalone widgets. Track incremental
// shrinkage here. Also see lib/core/storage_migration.dart (#299).
class _ChatHomePageState extends State<ChatHomePage>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        // Agent B (god-object split): the State doubles as the UI host that
        // satisfies the ChatControllerDelegate contract; send coordination is
        // delegated to ChatSendCoordinator below.
        ChatControllerDelegateMixin<ChatHomePage> {
  Timer? _fastPathSafetyTimer;
  static const _defaultModel = 'qwen/qwen3.8-27b';
  static final _defaultApiUrl = ApiConfig.defaultApiUrl;

  // ── Chat state now delegated to ChatProvider ─────────────────────────────
  List<ChatMessage> get _messages => _cp.messages;
  List<ChatMessage> get _pastMessages => _cp.pastMessages;
  int _swipeCount = 0;
  String get _currentVoiceText => _cp.currentVoiceText;
  set _currentVoiceText(String v) => _cp.currentVoiceText = v;

  final SpeechService _speechService = di.sl<SpeechService>();
  // FEAT-AI-004: latest emotion detected in voice input (chip + comfort
  // prefix). _pendingVoiceEmotion is consumed by the next AI reply.
  VoiceEmotion? _lastVoiceEmotion;
  VoiceEmotion? _pendingVoiceEmotion;
  late final TtsService _ttsService = di.sl.isRegistered<TtsService>()
      ? di.sl<TtsService>()
      : TtsService();
  late final bool _ownsTtsService = !di.sl.isRegistered<TtsService>();
  final ApiService _apiService = ApiService();
  final WakeWordService _wakeWordService = WakeWordService();
  final AssistantModeService _assistantModeService = AssistantModeService();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();
  final FocusNode _chatFocusNode = FocusNode();
  late final AnimationController _animationController;

  bool get _isAutoListening => _vp.isAutoListening;
  set _isAutoListening(bool v) => _vp.isAutoListening = v;
  bool get _continuousTtsEnabled => _vp.continuousTtsEnabled;
  set _continuousTtsEnabled(bool v) => _vp.continuousTtsEnabled = v;
  bool get _isTtsPaused => _vp.isTtsPaused;
  set _isTtsPaused(bool v) => _vp.isTtsPaused = v;
  bool get _assistantModeEnabled => _vp.assistantModeEnabled;
  set _assistantModeEnabled(bool v) => _vp.assistantModeEnabled = v;
  bool get _isBusy => _cp.isBusy;
  set _isBusy(bool v) => _cp.isBusy = v;
  bool get _isSpeaking => _cp.isSpeaking;
  set _isSpeaking(bool v) => _cp.isSpeaking = v;
  bool get _suspendWakeWord => _vp.suspendWakeWord;
  set _suspendWakeWord(bool v) => _vp.suspendWakeWord = v;
  bool get _isManualMicSession => _vp.isManualMicSession;
  set _isManualMicSession(bool v) => _vp.isManualMicSession = v;
  bool _isSubmittingText = false;
  bool _apiDispatchInFlight = false;
  int _apiGeneration = 0;

  /// L18 send-debounce clock + L15 optimistic-send orchestration live in
  /// [ChatSendCoordinator]; the State satisfies the host contract through
  /// [ChatControllerDelegateMixin] (see the delegate hooks below).
  late final ChatSendCoordinator _sendCoordinator = ChatSendCoordinator(
    delegate: this,
  );

  /// L15: id of the optimistic user message awaiting confirmation, and the
  /// original text of every send that failed (keyed by message id so the retry
  /// affordance can resend the exact wording).
  final List<String> _pendingOptimisticIds = <String>[];
  final Map<String, String> _failedSendOriginals = <String, String>{};

  // ── Phase 2: Live personality + memory extras injected before every LLM call
  String get _phase2PromptExtras => _cp.phase2PromptExtras;
  set _phase2PromptExtras(String v) => _cp.phase2PromptExtras = v;

  // Voice Model State
  String get _voiceModel => _vp.voiceModel;
  set _voiceModel(String v) => _vp.voiceModel = v;

  bool get _wakeEffectVisible => _vp.wakeEffectVisible;
  set _wakeEffectVisible(bool v) => _vp.wakeEffectVisible = v;
  String get _apiKeyStatus => _cp.apiKeyStatus;
  // ── Provider getters (bridge while migrating from local state) ──────────
  SettingsProvider get _sp => context.read<SettingsProvider>();
  ChatProvider get _cp => context.read<ChatProvider>();
  VoiceProvider get _vp => context.read<VoiceProvider>();

  String get _customRules => _cp.customRules;
  set _customRules(String v) => _cp.customRules = v;
  String get _waifuPromptOverride => _cp.waifuPromptOverride;
  set _waifuPromptOverride(String v) => _cp.waifuPromptOverride = v;
  // About page 7-tap easter egg state

  // ── Multi-select message deletion state ────────────────────────────────────
  bool _isMultiSelectMode = false;
  bool _drawerOpen = false;
  final Set<String> _selectedMessageIds = {};

  // ── Liveliness state ───────────────────────────────────────────────────
  final _particleKey = GlobalKey<ParticleOverlayState>();
  String get _currentMoodLabel => _cp.currentMoodLabel;
  set _currentMoodLabel(String v) => _cp.currentMoodLabel = v;
  // getter removed — was unused

  // ── Companion Quick Actions (existing avatar → shortcut launcher) ──────
  bool _companionQuickActionsOpen = false;
  final Set<String> _companionRegisteredActionIds = <String>{};

  CompanionQuickActionsSettings get _companionActionSettings =>
      context.read<CompanionQuickActionsSettings>();

  static const _surpriseActivities = [
    '🎮 Let\'s play Rock Paper Scissors!',
    '📜 Tell me a story about us ~',
    '🌙 Hit me with a midnight thought',
    '💌 Write me a love letter~',
    '🎙️ Sing me a line of a song~',
    '🧘 Give me a motivational quote',
    '🔮 Tell me my fortune today!',
    '🌟 Let\'s do 20 questions!',
    '📖 Tell me an anime recommendation',
    '🦹 Rate my rizz out of 10 😂',
  ];
  // DONE(#14): Prompt logic extracted to lib/core/system_prompt_builder.dart (see SystemPromptBuilder).
  // This getter now delegates to SystemPromptBuilder for testability.
  // Future: move remaining ChatHomePage responsibilities (API, TTS, STT) to dedicated services.
  String get _zeroTwoSystemPrompt {
    final basePrompt = SystemPromptBuilder.buildPrompt(
      selectedPersona: _selectedPersona,
      // Keep saved chat rules outside the builder's full-prompt override
      // short-circuit so they are always included below.
      customRules: '',
      waifuPromptOverride: _waifuPromptOverride,
      phase2PromptExtras: _phase2PromptExtras,
      devSystemQuery: _devSystemQuery,
    );
    final profileProvider = context.read<CompanionProfileProvider>();
    final activeProfile = profileProvider.active;
    final profilePrompt = activeProfile == null
        ? ''
        : ProfileContextBuilder.buildSystemPrompt(
            activeProfile,
            memories: profileProvider.activeMemories,
          );
    final combinedPrompt = [
      basePrompt,
      profilePrompt,
    ].where((section) => section.trim().isNotEmpty).join('\n\n');
    return SystemPromptBuilder.appendUserDefinedChatRules(
      prompt: combinedPrompt,
      customRules: _customRules,
    );
  }

  String get _chatHistoryId => _cp.chatHistoryId;

  String get _effectiveTtsApiKey => _devTtsApiKeyOverride.trim();

  String get _effectiveTtsModel => 'edge';

  String get _effectiveTtsVoice {
    final requested = _devTtsVoiceOverride.trim().isNotEmpty
        ? _devTtsVoiceOverride.trim()
        : _voiceModel;
    return EdgeTtsVoiceCatalog.resolve(requested);
  }

  Timer? _wakeEffectTimer;
  Timer? _backgroundTransitionTimer;
  int _navIndex =
      0; // 0=Chat 1=Notification 2=Videos 3=Setting 4=Themes 5=DevConfig 6=Debug 7=About
  // Cached from AdaptivePerformanceEngine — updated once on init, not every build
  int _cachedParticleCount = 20;
  // Fix #48: track last shown achievement milestone to avoid missing via additive tolerance or duplicate popups.
  Timer? _wakeInitRetryTimer;
  Timer? _wakeWatchdogTimer;
  int _wakeInitRetryCount = 0;
  static const int _maxWakeInitRetries = 5;
  Timer? _widgetRefreshTimer;
  Timer? _busyTimer;
  Timer? _inputStuckWatchdog;
  Timer? _togglingMicTimeout;
  Future<void>? _ensureWakeWordActiveTask;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  DateTime? _lastWakeDetectedAt;
  static const Duration _wakeDetectCooldown = Duration(seconds: 4);
  int _consecutiveWakeMisses = 0;
  bool _lastWakeResultHadCommand = false;
  static const int _maxPayloadMessages = 50;
  bool get _wakeWordReady => _vp.wakeWordReady;
  set _wakeWordReady(bool v) => _vp.wakeWordReady = v;
  bool get _wakeInitInProgress => _vp.wakeInitInProgress;
  set _wakeInitInProgress(bool v) => _vp.wakeInitInProgress = v;
  bool _isDisposed = false;
  bool get _ttsSpeaking => _ttsQueue.isSpeaking || _ttsService.isSpeaking;
  Timer? _autoListenRestartTimer;
  bool _autoListenResumeAfterBackground = false;
  bool _continuousListenStarting = false;
  bool _lastKnownAutoListening = false;
  VoiceProvider? _listeningVoiceProvider;
  late final TtsSentenceQueue _ttsQueue = TtsSentenceQueue(tts: _ttsService);
  String _lastSpokenText = '';
  DateTime? _lastSpeechEndedAt;
  String _lastFinalVoiceTranscript = '';
  DateTime? _lastFinalVoiceTranscriptAt;
  static const Duration _duplicateVoiceTranscriptWindow = Duration(seconds: 3);
  bool _showScrollToBottom = false;
  bool _cancelGenerationRequested = false;
  Timer? _scrollDebounceTimer;
  bool get _wakeWordEnabledByUser => _vp.wakeWordEnabledByUser;
  set _wakeWordEnabledByUser(bool v) => _vp.wakeWordEnabledByUser = v;

  bool get _pendingReplyDispatch => _vp.pendingReplyDispatch;
  set _pendingReplyDispatch(bool v) => _vp.pendingReplyDispatch = v;
  bool get _pendingReplyNeedsVoice => _vp.pendingReplyNeedsVoice;
  set _pendingReplyNeedsVoice(bool v) => _vp.pendingReplyNeedsVoice = v;
  bool get _proactiveEnabled => _cp.proactiveEnabled;
  set _proactiveEnabled(bool v) => _cp.proactiveEnabled = v;
  bool get _proactiveRandomEnabled => _cp.proactiveRandomEnabled;
  set _proactiveRandomEnabled(bool v) => _cp.proactiveRandomEnabled = v;
  final bool _backgroundWakeEnabled = true;
  set _hasUnreadNotifs(bool v) => _cp.hasUnreadNotifs = v;

  // ── Settings now delegated to SettingsProvider ─────────────────────────
  // These getters read from the provider, eliminating duplicate state.
  bool get _liteModeEnabled => _sp.liteModeEnabled;
  bool get _appLockEnabled => _sp.appLockEnabled;
  bool get _dualVoiceEnabled => _sp.dualVoiceEnabled;

  // Custom image state - delegate to SettingsProvider

  String get _dualVoiceSecondary => _sp.dualVoiceSecondary;
  int get _dualVoiceTurn => _sp.dualVoiceTurn;

  void setCustomFavorites(List<Map<String, dynamic>> favs) {
    _sp.setCustomFavorites(favs);
  }

  // For main_drawer extension
  ThemeData get materialTheme => Theme.of(context);
  ColorScheme get colors => materialTheme.colorScheme;
  AppDesignTokens get tokens => context.appTokens;
  Color get primary => colors.primary;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool get _advancedStrictWake => _sp.advancedStrictWake;
  bool get _hapticFeedbackEnabled => _sp.hapticFeedbackEnabled;
  bool get _wakePopupEnabled => _sp.wakePopupEnabled;
  bool get _autoScrollChat => _sp.autoScrollChat;
  double get _ttsSpeed => _sp.ttsSpeed;
  bool get _soundOnWake => _sp.soundOnWake;
  double get _wallpaperBrightness => _sp.wallpaperBrightness;
  String get _devApiKeyOverride => _sp.devApiKeyOverride;
  String get _devModelOverride => _sp.devModelOverride;
  String get _devApiUrlOverride => _sp.devApiUrlOverride;
  String get _devSystemQuery => _sp.devSystemQuery;
  String get _devWakeKeyOverride => _sp.devWakeKeyOverride;
  String get _devTtsApiKeyOverride => _sp.devTtsApiKeyOverride;
  String get _devTtsModelOverride => _sp.devTtsModelOverride;
  String get _devTtsVoiceOverride => _sp.devTtsVoiceOverride;
  String get _devBrevoApiKeyOverride => _sp.devBrevoApiKeyOverride;
  String get _sttProvider => _sp.sttProvider;

  // ── Chat image attach ────────────────────────────────────────────────
  File? get _selectedImage => _cp.selectedImage;
  set _selectedImage(File? v) => _cp.selectedImage = v;
  final ImagePicker _imagePicker = ImagePicker();

  // ── Persona & Smart Features ─────────────────────────────────────────────
  String get _selectedPersona => _cp.selectedPersona;
  set _selectedPersona(String v) => _cp.selectedPersona = v;
  set _cachedMemoryBlock(String v) => _cp.cachedMemoryBlock = v;
  List<ChatMessage> get _pinnedMessages => _cp.pinnedMessages;
  static const String _personaPrefKey = PrefsKeys.selectedPersona;
  static const String _sleepModePrefKey = PrefsKeys.sleepModeEnabled;
  static const String _lastSummaryDatePrefKey = PrefsKeys.lastSummaryDate;

  double get _chatFontSize => _sp.chatFontSize;

  List<Map<String, String>> get _notifHistory => _cp.notifHistory;
  set _notifHistory(List<Map<String, String>> v) => _cp.notifHistory = v;
  Timer? _inAppNotifHideTimer;
  Timer? _searchDebounce;
  bool get _showInAppNotif => _cp.showInAppNotif;
  set _showInAppNotif(bool v) => _cp.showInAppNotif = v;
  set _inAppNotifText(String v) => _cp.inAppNotifText = v;

  // Chat Search
  bool get _isChatSearchActive => _cp.isChatSearchActive;
  set _isChatSearchActive(bool v) => _cp.isChatSearchActive = v;
  String get _chatSearchQuery => _cp.chatSearchQuery;
  set _chatSearchQuery(String v) => _cp.chatSearchQuery = v;
  final TextEditingController _chatSearchController = TextEditingController();

  String get _chatImageAsset => _sp.chatImageAsset;
  String? get _effectiveChatCustomPath => _sp.effectiveChatCustomPath;

  int get _idleDurationSeconds => _cp.idleDurationSeconds;
  set _idleDurationSeconds(int v) => _cp.idleDurationSeconds = v;
  int get _proactiveIntervalSeconds => _cp.proactiveIntervalSeconds;
  set _proactiveIntervalSeconds(int v) => _cp.proactiveIntervalSeconds = v;
  Timer? _idleTimer;
  bool get _idleTimerEnabled => _cp.idleTimerEnabled;
  set _idleTimerEnabled(bool v) => _cp.idleTimerEnabled = v;
  bool get _idleBlockedUntilUserMessage => _cp.idleBlockedUntilUserMessage;
  set _idleBlockedUntilUserMessage(bool v) =>
      _cp.idleBlockedUntilUserMessage = v;
  int get _userMessageCount => _cp.userMessageCount;
  set _userMessageCount(int v) => _cp.userMessageCount = v;
  int get _idleConsumedAtUserMessageCount => _cp.idleConsumedAtUserMessageCount;
  set _idleConsumedAtUserMessageCount(int v) =>
      _cp.idleConsumedAtUserMessageCount = v;

  Timer? _proactiveMessageTimer;
  VoidCallback? _removeProactiveListener;
  bool _drainPendingInProgress = false;
  final math.Random _proactiveRandom = math.Random();
  Duration get _idleDuration => Duration(seconds: _idleDurationSeconds);
  Duration get _proactiveInterval =>
      Duration(seconds: _proactiveIntervalSeconds);
  Duration get _nextProactiveDelay {
    if (!_proactiveRandomEnabled) return _proactiveInterval;
    final nextSeconds =
        AppLimits.proactiveRandomIntervals[_proactiveRandom.nextInt(
          AppLimits.proactiveRandomIntervals.length,
        )];
    return Duration(seconds: nextSeconds);
  }

  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  // ignore: unused_field
  // These are canceled together by disposeScreen(_lifecycleScopeId).
  // ignore: cancel_subscriptions
  StreamSubscription<dynamic>? _intentSub;
  // ignore: cancel_subscriptions
  StreamSubscription<dynamic>? _affectionSub;
  // ignore: cancel_subscriptions
  StreamSubscription<int>? _milestoneSub;
  // ignore: cancel_subscriptions
  StreamSubscription<int>? _levelUpSub;
  late final String _lifecycleScopeId;
  Timer? _shareIntentStreamTimer;
  Timer? _shareIntentInitialTimer;
  String? _lastLoadedChatHistoryId;
  String? _lastLoadedPersona;
  VoidCallback? _chatProviderListener;

  void _onChatProviderChanged() {
    if (!mounted || _isDisposed) return;
    final currentHistoryId = _cp.chatHistoryId;
    final currentPersona = _cp.selectedPersona;
    if (currentHistoryId != _lastLoadedChatHistoryId ||
        currentPersona != _lastLoadedPersona) {
      _lastLoadedChatHistoryId = currentHistoryId;
      _lastLoadedPersona = currentPersona;
      _selectedPersona = currentPersona;
      unawaited(_loadMemory());
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _lastLoadedChatHistoryId = _cp.chatHistoryId;
    _lastLoadedPersona = _cp.selectedPersona;
    _chatProviderListener = _onChatProviderChanged;
    _cp.addListener(_chatProviderListener!);
    unawaited(AutonomousCompanionEngine.instance.initialize());
    _lifecycleScopeId = 'chat_home_${identityHashCode(this)}';
    AppStateLifecycleCoordinator.instance.registerScreenScope(
      _lifecycleScopeId,
    );
    if (widget.embedInShell) {
      EmbeddedBackBridge.register(_handleEmbeddedBack);
    }
    WidgetsBinding.instance.addObserver(this);
    // Deep Screen Vision: Observe shared screenshots over the shoulder (fix #16, #17)
    // SEC-SHARE-01: validate MIME type and path before accepting shared content.
    _intentSub = ReceiveSharingIntent.instance.getMediaStream().listen((
      List<SharedMediaFile> value,
    ) {
      if (_isDisposed || !mounted) return;
      if (value.isEmpty) return;
      final validated = _validateSharedMediaFile(value.first);
      if (validated == null) return;
      _cp.selectedImage = File(validated);
      // Use cancelable Timer instead of Future.delayed so it can be cancelled on dispose (fix #16)
      _shareIntentStreamTimer?.cancel();
      _shareIntentStreamTimer = Timer(const Duration(milliseconds: 500), () {
        if (_isDisposed || !mounted) return;
        _messages.add(
          ChatMessage(
            role: 'user',
            content:
                '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, read this screen for me! What do you see?',
            imagePath: validated,
          ),
        );
        _listKey.currentState?.insertItem(_messages.length - 1);
        _userMessageCount++;
        if (!_isBusy) unawaited(_sendToApiAndReply(readOutReply: true));
      });
    });
    final intentSub = _intentSub;
    if (intentSub != null) {
      AppStateLifecycleCoordinator.instance.bindSubscriptionToScreen(
        _lifecycleScopeId,
        intentSub,
      );
    }
    ReceiveSharingIntent.instance.getInitialMedia().then((
      List<SharedMediaFile> value,
    ) {
      if (_isDisposed || !mounted) return;
      if (value.isEmpty) return;
      final validated = _validateSharedMediaFile(value.first);
      if (validated == null) return;
      _cp.selectedImage = File(validated);
      _shareIntentInitialTimer?.cancel();
      _shareIntentInitialTimer = Timer(const Duration(milliseconds: 2000), () {
        if (_isDisposed || !mounted) return;
        _messages.add(
          ChatMessage(
            role: 'user',
            content:
                '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, read this screen for me! What do you see?',
            imagePath: validated,
          ),
        );
        _listKey.currentState?.insertItem(_messages.length - 1);
        _userMessageCount++;
        if (!_isBusy) unawaited(_sendToApiAndReply(readOutReply: true));
      });
      ReceiveSharingIntent.instance.reset(); // clear
    });

    _startWakeWatchdog();
    _startScheduledMsgTimer();

    // Periodic widget refresh (every 30 mins)
    _widgetRefreshTimer = Timer.periodic(const Duration(minutes: 30), (timer) {
      setState(() {});
    });

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _registerCompanionActions();

    _speechService.onResult = _handleSpeechResult;
    // FEAT-AI-004: show the detected voice emotion as a chip above the chat.
    _speechService.onEmotion = (emotion) {
      if (!mounted) return;
      setState(() => _lastVoiceEmotion = emotion);
    };
    _speechService.onStatus = (status) {
      _onSpeechStatusChanged(status);
    };
    _speechService.onError = (error) {
      _onSpeechError(error);
    };

    // Bind manual mic trigger for external components (e.g. Launcher)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<VoiceProvider>().startManualMicCallback = _toggleManualMic;
    });

    // Listen for daily streak bonuses
    _affectionSub = AffectionService.instance.onDailyLoginBonus.listen((bonus) {
      if (!mounted) return;
      final streak = AffectionService.instance.streakDays;
      unawaited(
        _addNotifToHistory('🔥 Daily Streak: Day $streak! (+$bonus💖)'),
      );
    });
    final affSub = _affectionSub;
    if (affSub != null) {
      AppStateLifecycleCoordinator.instance.bindSubscriptionToScreen(
        _lifecycleScopeId,
        affSub,
      );
    }
    _milestoneSub = AffectionService.instance.onPointsMilestone.listen((
      milestone,
    ) {
      if (mounted) MilestoneCelebration.show(context, milestone);
    });
    final mileSub = _milestoneSub;
    if (mileSub != null) {
      AppStateLifecycleCoordinator.instance.bindSubscriptionToScreen(
        _lifecycleScopeId,
        mileSub,
      );
    }
    _levelUpSub = AffectionService.instance.onLevelUp.listen((level) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(MilestoneCelebration.levelUpMessage(level)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    });
    final lvlSub = _levelUpSub;
    if (lvlSub != null) {
      AppStateLifecycleCoordinator.instance.bindSubscriptionToScreen(
        _lifecycleScopeId,
        lvlSub,
      );
    }

    _ttsService.onSpeechText = AvatarLipSyncService.instance.setSpeechText;
    _ttsService.onSpeechProgress =
        AvatarLipSyncService.instance.updateSpeechProgress;
    _ttsService.onSpeechAmplitudeEnvelope =
        AvatarLipSyncService.instance.setAudioAmplitudeEnvelope;
    _ttsService.onStart = () {
      if (mounted && !_isDisposed) {
        if (!_isSpeaking) {
          setState(() => _isSpeaking = true);
        }
        if (!_animationController.isAnimating) {
          _animationController.repeat(reverse: true);
        }
      }
      AvatarLipSyncService.instance.start();
    };

    _ttsService.onComplete = () {
      if (!_isDisposed) {
        _lastSpeechEndedAt = DateTime.now();
      }
      // When the persistent sentence queue is active, per-sentence completion
      // must NOT end the speaking session or reopen the mic mid-reply.
      if (_ttsQueue.isActive) return;
      _onTtsPlaybackComplete();
    };
    _ttsService.onPause = () {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isTtsPaused = true;
        _isSpeaking = false;
      });
      _animationController.stop();
      AvatarLipSyncService.instance.stop();
    };
    _ttsService.onResume = () {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isTtsPaused = false;
        _isSpeaking = true;
      });
      if (!_animationController.isAnimating) {
        _animationController.repeat(reverse: true);
      }
      AvatarLipSyncService.instance.start();
    };

    _ttsQueue.onPlaybackStart = () {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isSpeaking = true;
        _isTtsPaused = false;
      });
      if (!_animationController.isAnimating) {
        _animationController.repeat(reverse: true);
      }
      AvatarLipSyncService.instance.start();
    };
    _ttsQueue.onPlaybackDrain = () {
      // Keep the complete assistant reply for echo detection so the mic can
      // reject playback that comes back as a new transcript.
      final completedReply = _lastAssistantMessageText();
      if (completedReply != null && completedReply.trim().isNotEmpty) {
        _lastSpokenText = completedReply;
        _ttsService.lastSpokenText = completedReply;
      }
      _onTtsPlaybackComplete();
    };
    _ttsQueue.addListener(_onTtsQueueChanged);
    if (_continuousTtsEnabled) {
      _ttsQueue.ensureActive();
    }
    _listeningVoiceProvider = context.read<VoiceProvider>();
    _lastKnownAutoListening = _listeningVoiceProvider!.isAutoListening;
    _listeningVoiceProvider!.addListener(_onVoiceProviderChanged);
    _loadNotifHistory();
    unawaited(_loadPersonaAndSmartSettings());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkApiKey();
      unawaited(_loadOutfitPreference());
      unawaited(_loadCustomImagePaths());
      unawaited(_loadCustomFavorites());
      unawaited(_loadNewSettings());
    });
    _scheduleStartupTasks();
    _scrollController.addListener(() {
      if (!mounted) return;
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      final atBottom = (maxScroll - currentScroll) < 100;
      if (atBottom != !_showScrollToBottom) {
        _scrollDebounceTimer?.cancel();
        _scrollDebounceTimer = Timer(const Duration(milliseconds: 100), () {
          if (mounted) setState(() => _showScrollToBottom = !atBottom);
        });
      }
    });
    _startIdleTimer();
    _initProactiveEngine();
    _startProactiveTimer();

    // ── Defensive watchdog: periodically clear stuck state flags ─────────
    // If _isSubmittingText or _isBusy somehow gets stuck, both buttons become
    // permanently unresponsive. This timer checks every 30s and resets them
    // with user feedback (fix #15).
    _inputStuckWatchdog?.cancel();
    _inputStuckWatchdog = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted || _isDisposed) {
        _inputStuckWatchdog?.cancel();
        return;
      }
      if (_isSubmittingText && !_isBusy) {
        if (kDebugMode)
          AppLogger.debug('Watchdog', 'Clearing stuck _isSubmittingText');
        _isSubmittingText = false;
      }
      if (_isBusy &&
          !_apiDispatchInFlight &&
          !_isManualMicSession &&
          !_speechService.listening) {
        if (kDebugMode)
          AppLogger.debug(
            'Watchdog',
            'Clearing stuck _isBusy — cancelling pending',
          );
        _pendingReplyDispatch = false;
        _pendingReplyNeedsVoice = false;
        setState(() => _isBusy = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Action timed out — reset. Please try again.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        unawaited(_ttsService.stop());
      }
    });

    // Cache perf engine result once — avoids calling it every build frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _cachedParticleCount = AdaptivePerformanceEngine().particleCount;
        });
      }
    });

    // Check if we were woken up by WaifuAlarmService
    Future.delayed(const Duration(seconds: 2), _checkTriggeredAlarms);

    // --- Orphan Integration: Daily Ritual ---
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDailyRitualIfNeeded();
    });
  }

  /// Shows Daily Ritual page once per day as a morning briefing
  /// Shows Daily Ritual page once per day as a morning briefing
  Future<void> _showDailyRitualIfNeeded() async {
    if (!mounted) return;
    if (!_sp.dailyRitualAutoShow) return;
    final prefs = PrefsCache.instance;
    final today = DateTime.now();
    final key = 'daily_ritual_shown_${today.year}_${today.month}_${today.day}';
    if (prefs.getBool(key) == true) return;
    if (today.hour < 5 || today.hour > 11) return;
    await prefs.setBool(key, true);
    // Stagger after MorningGreetingCard (shows immediately)
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DailyRitualPage()),
    );
  }

  Future<void> _checkTriggeredAlarms() async {
    if (!mounted) return;
    final prefs = PrefsCache.instance;
    final triggered = prefs.getBool(PrefsKeys.alarmTriggered) ?? false;
    if (triggered) {
      AppLogger.info(
        'Alarm',
        'Alarm was triggered! Running Morning Routine...',
      );
      await prefs.setBool(PrefsKeys.alarmTriggered, false);
      // Simulate user asking for morning routine
      final msg = ChatMessage(
        role: 'user',
        content: 'Start my morning routine.',
      );
      _appendMessage(msg);
      // Send directly to API dispatcher
      try {
        unawaited(_sendToApiAndReply(readOutReply: true));
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Alarm', 'Alarm API call failed: $e');
      }
    }
  }

  void updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  // ── Persona, Sleep Mode & Memory ─────────────────────────────────────────

  Future<void> _setPersona(String persona) async {
    // Full re-skin on persona change: theme + outfit + assets + prompt.
    // WaifuProfileApplier handles Theme/Settings/Persona/Chat providers;
    // this legacy path keeps _ChatHomePageState._selectedPersona in sync.
    final normalized = WaifuProfiles.normalize(persona);
    try {
      await WaifuProfileApplier.apply(context, normalized);
    } catch (e) {
      final prefs = PrefsCache.instance;
      await prefs.setString(_personaPrefKey, normalized);
    }
    if (mounted) {
      setState(
        () => _selectedPersona = WaifuProfiles.getById(normalized).personaKey,
      );
    } else {
      _selectedPersona = WaifuProfiles.getById(normalized).personaKey;
    }
    unawaited(_loadMemory()); // Reload chat history for new persona
  }

  Future<void> _refreshMemoryCache() async {
    final block = await MemoryService.buildMemoryPromptBlock();
    if (mounted) setState(() => _cachedMemoryBlock = block);
  }

  Future<void> _loadPersonaAndSmartSettings() async {
    final prefs = PrefsCache.instance;
    final personaRaw = prefs.getString(_personaPrefKey) ?? 'Default';
    final persona = WaifuProfiles.getById(personaRaw).personaKey;
    final sleep = prefs.getBool(_sleepModePrefKey) ?? false;
    final memoryBlock = await MemoryService.buildMemoryPromptBlock();
    if (!mounted) return;
    _cp.selectedPersona = persona;
    _cp.sleepModeEnabled = sleep;
    _cp.cachedMemoryBlock = memoryBlock;
    setState(() {});
    unawaited(_checkDailySummaryTrigger());
    // One-time migration: move legacy chats/{uid} → chats_{personaId}/{uid}
    unawaited(_migrateLegacyChats());
  }

  Future<void>? _legacyMigrationFuture;
  Future<void> _migrateLegacyChats() => _legacyMigrationFuture ??= () async {
    try {
      await FirestoreService().migrateLegacyChats(_chatHistoryId);
    } catch (e) {
      AppLogger.debug('Migration', 'Legacy chat migration skipped: $e');
    }
  }();

  Future<void> _checkDailySummaryTrigger() async {
    final now = DateTime.now();
    if (now.hour >= 5 && now.hour <= 11) {
      final prefs = PrefsCache.instance;
      final lastDate = prefs.getString(_lastSummaryDatePrefKey);
      final todayStr = '${now.year}-${now.month}-${now.day}';
      if (lastDate != todayStr) {
        await prefs.setString(_lastSummaryDatePrefKey, todayStr);
        await Future.delayed(const Duration(seconds: 4));
        if (mounted && !_isBusy) {
          _appendMessage(
            ChatMessage(role: 'user', content: 'Can I get my daily summary?'),
          );
          _scrollToBottom();
          await _sendToApiAndReply(readOutReply: true);
        }
      }
    }
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _startIdleTimer();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Settings methods: thin delegates to SettingsProvider (single source of truth)
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _loadOutfitPreference() => _sp.loadOutfitPreference();
  Future<void> _loadNewSettings() => _sp.loadNewSettings();
  Future<void> _loadCustomImagePaths() => _sp.loadCustomImagePaths();
  Future<void> _loadCustomFavorites() => _sp.loadCustomFavorites();

  ImageProvider _imageProviderFor({
    required String assetPath,
    required String? customPath,
  }) {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      // Avoid blocking File.existsSync() on main isolate (fix #26).
      // Return FileImage directly; widget errorBuilder handles missing files.
      // For strict existence check, use _imageProviderForAsync with await file.exists().
      return FileImage(file);
    }
    return AssetImage(assetPath);
  }

  /// Async variant that performs non-blocking existence check (fix #26).
  // ignore: unused_element
  Future<ImageProvider> _imageProviderForAsync({
    required String assetPath,
    required String? customPath,
  }) async {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      if (await file.exists()) {
        return FileImage(file);
      }
    }
    return AssetImage(assetPath);
  }

  void _startIdleTimer() {
    _idleTimer?.cancel();
    if (!_idleTimerEnabled || _idleBlockedUntilUserMessage) return;
    _idleTimer = Timer(_idleDuration, _onIdleTimeout);
  }

  Future<void> _onIdleTimeout() async {
    if (!mounted || _isDisposed || !_idleTimerEnabled) {
      return;
    }

    if (_isInForeground && _navIndex == 0) {
      _idleTimer?.cancel();
      return;
    }

    // Keep polling if we timed out during a transient state
    // (not on chat, app not foreground, or currently busy).
    if (_isBusy || !_isInForeground || _navIndex != 0) {
      _startIdleTimer();
      return;
    }

    if (_idleConsumedAtUserMessageCount == _userMessageCount) return;
    _idleConsumedAtUserMessageCount = _userMessageCount;
    _idleBlockedUntilUserMessage = true;
    _idleTimer?.cancel();
    AppLogger.info(
      'Chat',
      'In-app Idle timeout (Chat). Generating response...',
    );

    try {
      final prompt = [
        {
          'role': 'system',
          'content':
              "$_zeroTwoSystemPrompt\nI've been quiet for a while. Send me a short, reactionary check-up message (max 15 words) because you're bored or miss me. Use '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}' or '${WaifuProfiles.currentPetName}'.",
        },
        {'role': 'user', 'content': '...'},
      ];

      final aiMessage = await _apiService.sendConversation(prompt);
      if (aiMessage.isEmpty) return;

      _appendMessage(ChatMessage(role: 'assistant', content: aiMessage));
      _scrollToBottom();
      // Idle check-ins stay silent: Android posts its notification sound, but
      // must never read a full unsolicited message aloud.
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Chat', 'Idle AI generation error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PHASE 2: PERSONALITY ECOSYSTEM WIRING
  // ═══════════════════════════════════════════════════════════════════════════

  /// Called once on app startup — initializes all Phase 2 services.
  Future<void> _initPhase2() async {
    try {
      await PersonalityEvolutionService.instance.initialize();
      // Record activity for jealousy system (user opened app)
      await JealousyService.instance.recordActivity();

      // Initialize life events (first chat date tracking)
      await LifeEventsService.instance.initializeIfNeeded();

      // Check for jealousy message on return (show if absent 2h+)
      final personaName = WaifuProfiles.current.name;
      final jealousyMsg = await JealousyService.instance.getJealousyMessage(
        personaName,
      );
      if (jealousyMsg != null && mounted) {
        // Delay slightly so app is fully loaded
        await Future.delayed(const Duration(seconds: 2));
        if (mounted && !_isDisposed) {
          _appendMessage(ChatMessage(role: 'assistant', content: jealousyMsg));
          _scrollToBottom();
        }
      }

      // Auto-detect alter ego mode from personality mood
      await AlterEgoService.instance.autoDetectFromMood(
        PersonalityEngine.instance.mood,
      );

      // ── Next-Tier Presence Systems init ───────────────────────────
      RealWorldPresenceEngine.instance.startPolling();
      await HabitLifeService.instance.initialize();
      await HabitLifeService.instance.recordAppOpen();
      await SelfReflectionService.instance.loadModel();
      SimulatedLifeLoop.instance.initialize();
      await ConversationThreadMemory.instance.load();
      await PersonalWorldBuilder.instance.load();
      if (kDebugMode)
        AppLogger.debug('Phase2', 'Phase 2: All presence systems initialized');

      // ── Phase 3: Advanced Cognition Systems ────────────────────────
      await RelationshipProgressionService.instance.load();
      await MemoryTimelineService.instance.load();
      await MemoryTimelineService.instance.recordFirstMessageIfNeeded();
      await EmotionalRecoveryService.instance.loadPhase();
      await SignatureMomentsEngine.instance.recordFirstChatDate();
      // PresenceMessageGenerator reads credentials from SharedPreferences automatically
      await PresenceMessageGenerator.instance.initialize();
      if (kDebugMode)
        AppLogger.debug(
          'Phase2',
          'Phase 3: Advanced cognition systems initialized',
        );

      // Check for life event milestone (anniversary / day milestone)
      final milestoneBlock = await LifeEventsService.instance
          .checkAndTriggerMilestone();
      if (milestoneBlock != null) {
        // Will be included next time _refreshPhase2Extras runs
        if (kDebugMode)
          AppLogger.debug('Phase2', 'Life event milestone triggered!');
      }

      // Memory consolidation — rate-limited to once per 24h
      final prefs = PrefsCache.instance;
      final lastConsolMs = prefs.getInt(PrefsKeys.lastConsolidationMs) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastConsolMs > const Duration(hours: 24).inMilliseconds) {
        unawaited(
          SemanticMemoryService.instance.consolidateMemories().then((_) {
            prefs.setInt(PrefsKeys.lastConsolidationMs, nowMs);
          }),
        );
      }

      if (kDebugMode) AppLogger.debug('Phase2', 'Phase 2 initialized');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'init error: $e');
    }
  }

  DateTime? _lastPhase2Refresh;
  static const int _phase2TtlSeconds = 300; // 5 minutes
  int _lastPhase2MsgCount = 0;
  DateTime? _lastMoodActionAt;
  String _lastMoodActionKey = '';

  /// Rebuilds the full context extras block — called before every LLM API call.
  /// Gathers: personality traits, emotional memories, RAG retrieval, context awareness,
  /// jealousy tone, alter ego mode, life events milestone.
  /// Optimized with parallel execution for independent operations.
  /// Caches result for [_phase2TtlSeconds] unless new user messages arrive.
  Future<void> _refreshPhase2Extras() async {
    // Skip if cache is still fresh AND no new user messages
    final lastRefresh = _lastPhase2Refresh;
    if (lastRefresh != null) {
      final elapsed = DateTime.now().difference(lastRefresh).inSeconds;
      if (elapsed < _phase2TtlSeconds &&
          _messages.length == _lastPhase2MsgCount) {
        return;
      }
    }
    _lastPhase2MsgCount = _messages.length;
    _lastPhase2Refresh = DateTime.now();

    try {
      final buf = StringBuffer();

      // Run independent async operations in parallel for performance
      final lastUserMsg = _messages.reversed.firstWhere(
        (m) => m.role == 'user',
        orElse: () => ChatMessage(role: 'user', content: ''),
      );
      final recentUserMsgs = _messages.reversed
          .where((m) => m.role == 'user')
          .take(5)
          .map((m) => m.content)
          .toList();

      final results = await Future.wait([
        Future.value(PersonalityEngine.instance.buildPersonalityPromptBlock()),
        SemanticMemoryService.instance.buildSemanticContextBlock(
          currentMessage: lastUserMsg.content,
          recentMessages: recentUserMsgs,
          currentMood: PersonalityEngine.instance.mood,
        ),
        RagEmbeddingService.instance.buildRagContextBlock(lastUserMsg.content),
        ContextAwarenessService.instance.getContextBlock(),
        MasterStateObject.instance.buildMasterContextBlock(),
        JealousyService.instance.buildJealousyPromptBlock(),
        Future.value(AlterEgoService.instance.buildAlterEgoPromptBlock()),
        LifeEventsService.instance.checkAndTriggerMilestone(),
      ]);

      // Append all parallel results
      for (final result in results) {
        if (result != null && result.isNotEmpty) {
          buf.write(result);
        }
      }

      // Add synchronous blocks
      buf.write(
        RelationshipProgressionService.instance.getProgressionContextBlock(),
      );
      buf.write(MemoryTimelineService.instance.getTimelineContextBlock());
      buf.write(EmotionalRecoveryService.instance.getRecoveryContextBlock());
      buf.write(MultiAgentBrainService.instance.getPlanContextBlock());
      buf.write(PersonalityEvolutionService.instance.getSystemPromptModifier());
      buf.write(
        EmotionalMemoryService.buildResponseGuidance(lastUserMsg.content),
      );

      // Critic note from last exchange
      final prefs = PrefsCache.instance;
      final note = prefs.getString('mab_critic_note');
      if (note != null && note.isNotEmpty) {
        buf.writeln(
          '// [CRITIC NOTE from last response — self-correct]: $note',
        );
        await prefs.remove('mab_critic_note');
      }

      _phase2PromptExtras = buf.toString();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'extras refresh error: $e');
      _phase2PromptExtras = '';
    }
  }

  /// Called after every AI reply — saves emotional memory + updates personality.
  Future<void> _phase2AfterReply(String assistantText) async {
    try {
      final lastUserMsg = _messages.lastWhere(
        (m) => m.role == 'user',
        orElse: () => ChatMessage(role: '', content: ''),
      );

      // Record activity (resets jealousy timer)
      await JealousyService.instance.recordActivity();

      // Auto-detect emotion in the reply and save as memory (if significant)
      final (emotion, importance) = EmotionalMemoryService.detectEmotion(
        assistantText,
      );
      if (importance >= 0.5) {
        // Only save emotionally significant moments
        final waifuId = WaifuProfiles.normalize(_selectedPersona);
        await EmotionalMemoryService.instance.saveMemory(
          text: assistantText.length > 200
              ? assistantText.substring(0, 200)
              : assistantText,
          emotion: emotion,
          importance: importance,
          waifuId: waifuId,
        );
      }

      // Record user interaction in personality engine (normal positive chat)
      await PersonalityEngine.instance.onUserInteracted(wasNice: true);

      if (lastUserMsg.content.trim().isNotEmpty) {
        final (_, emotionalIntensity) = EmotionalMemoryService.detectEmotion(
          lastUserMsg.content,
        );
        await PersonalityEvolutionService.instance.recordInteraction(
          userMessage: lastUserMsg.content,
          aiResponse: assistantText,
          type: PersonalityEvolutionService.classifyInteraction(
            lastUserMsg.content,
          ),
          emotionalIntensity: emotionalIntensity,
        );
      }

      // Check for "I love you" in the last user message
      if (ChatController.containsLoveDeclaration(lastUserMsg.content)) {
        await PersonalityEngine.instance.onUserInteracted(wasFlirty: true);
        await LifeEventsService.instance.recordFirstLoveYou();
      }
      await _maybeRunMoodAutoAction(lastUserMsg.content);
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Phase2', 'after-reply error: $e');
    }
  }

  /// Opt-in mood/intent auto-actions (Settings -> Mood Auto Actions).
  /// Cooldown 5 min. Never sends location/message silently: maps opens Maps
  /// search for "my location" so user decides what to share.
  Future<void> _maybeRunMoodAutoAction(String userText) async {
    if (!_sp.moodAutoActionsEnabled || !mounted) return;
    final decision = MoodAutoAction.decide(userText);
    if (decision == null) return;
    final now = DateTime.now();
    if (!MoodAutoAction.shouldAllow(
      key: decision.key,
      lastKey: _lastMoodActionKey,
      lastAt: _lastMoodActionAt,
      now: now,
    )) {
      return;
    }
    _lastMoodActionKey = decision.key;
    _lastMoodActionAt = now;
    try {
      OpenAppActionResult? result;
      switch (decision.key) {
        case 'maps':
          result = await OpenAppService.handleMapsAction(decision.syntheticAction);
          break;
        case 'angry-music':
          result = await OpenAppService.handleMusicAction(decision.syntheticAction);
          break;
        case 'sad-video':
          result = await OpenAppService.handleYoutubeAction(decision.syntheticAction);
          break;
      }
      if (kDebugMode) {
        AppLogger.debug('MoodAction', '${decision.key} -> ${result?.assistantMessage}');
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('MoodAction', 'failed: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════

  // ── Phase 3: Slash command handler ──────────────────────────────────────────
  /// Returns true if a slash command was handled (no LLM call needed).
  Future<bool> _handlePhase3SlashCommand(String raw) async {
    final parts = raw.split(' ');
    final cmd = parts[0].toLowerCase();

    switch (cmd) {
      // /mood — show current personality state
      case '/mood':
        final pe = PersonalityEngine.instance;
        final reply =
            '🧠 Current Mood: ${pe.mood.label}\n'
            '❤️ Affection: ${pe.affection.round()}/100\n'
            '😈 Jealousy: ${pe.jealousy.round()}/100\n'
            '🤝 Trust: ${pe.trust.round()}/100\n'
            '😜 Playfulness: ${pe.playfulness.round()}/100\n'
            '💞 Dependency: ${pe.dependency.round()}/100';
        _appendMessage(ChatMessage(role: 'assistant', content: reply));
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /mode [name] — switch alter ego
      case '/mode':
        final modeName = parts.length > 1 ? parts.sublist(1).join(' ') : '';
        if (modeName.isEmpty) {
          final currentMode = AlterEgoService.instance.currentMode;
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content:
                  '🎭 Current mode: ${currentMode.label}\n'
                  'Available: normal, tsundere, yandere, sleepy, assistant',
            ),
          );
          if (mounted) setState(() => _isBusy = false);
          return true;
        }
        final success = await AlterEgoService.instance.setModeByName(modeName);
        if (success) {
          final newMode = AlterEgoService.instance.currentMode;
          final greeting = newMode.wakeGreeting.replaceAll(
            '{name}',
            WaifuProfiles.currentPetName,
          );
          _appendMessage(ChatMessage(role: 'assistant', content: greeting));
        } else {
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content:
                  '❓ Unknown mode. Try: normal, tsundere, yandere, sleepy, assistant',
            ),
          );
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /remember — pin the last AI memory forever
      case '/remember':
        final mems = await EmotionalMemoryService.instance.getAllMemories();
        if (mems.isEmpty) {
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '💭 No memories found yet.',
            ),
          );
        } else {
          await EmotionalMemoryService.instance.pinMemory(mems.first.id);
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '📌 Pinned to my heart forever: "${mems.first.text}"',
            ),
          );
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /forget — delete the most recent emotional memory
      case '/forget':
        final mems = await EmotionalMemoryService.instance.getAllMemories();
        if (mems.isEmpty) {
          _appendMessage(
            ChatMessage(role: 'assistant', content: '💭 Nothing to forget.'),
          );
        } else {
          final toForget = mems.first;
          await EmotionalMemoryService.instance.forgetMemory(toForget.id);
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '🌫️ Erased from my memory: "${toForget.text}"',
            ),
          );
        }
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /dream — show today's dream from ProactiveAIService
      case '/dream':
        final mood = PersonalityEngine.instance.mood;
        final dream = ProactiveAIService.generateDreamMessage(mood);
        _appendMessage(ChatMessage(role: 'assistant', content: '🌙 $dream'));
        if (mounted) setState(() => _isBusy = false);
        return true;

      // /help — show all available commands
      case '/help':
        const helpText =
            '✨ Phase 3 Chat Commands:\n\n'
            '/mood — Show my current personality stats\n'
            '/mode [name] — Switch personality mode (normal/tsundere/yandere/sleepy/assistant)\n'
            '/remember — Pin the most recent memory forever\n'
            '/forget — Delete the most recent memory\n'
            '/dream — Show what I dreamed about last night\n'
            '/help — Show this message';
        _appendMessage(ChatMessage(role: 'assistant', content: helpText));
        if (mounted) setState(() => _isBusy = false);
        return true;

      default:
        return false; // Not a recognized command, fall through to normal AI
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════

  void _startProactiveTimer() {
    _proactiveMessageTimer?.cancel();
    _proactiveMessageTimer = Timer(_nextProactiveDelay, _proactiveTick);
  }

  Future<void> _proactiveTick() async {
    if (!mounted || _isDisposed) return;

    try {
      // Proactive check fires regardless of which screen is active.
      // ProactiveEngineService handles its own cooldown/gap logic.
      if (_proactiveEnabled && _isInForeground && !_isBusy) {
        if (kDebugMode)
          AppLogger.debug(
            'Proactive',
            'Tick — checking ProactiveEngineService...',
          );
        // Delegate to the advanced engine; it calls onMessage if a message
        // should fire. The onMessage callback is wired in _initProactiveEngine.
        await ProactiveEngineService.instance.checkNow();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Proactive', 'Proactive tick error: $e');
    } finally {
      if (mounted && !_isDisposed && _proactiveEnabled) {
        _proactiveMessageTimer = Timer(_nextProactiveDelay, _proactiveTick);
      }
    }
  }

  /// Wire ProactiveEngineService so its messages appear in the chat.
  void _initProactiveEngine() {
    _removeProactiveListener = ProactiveEngineService.instance.addListener((
      msg,
      trigger,
    ) async {
      if (!mounted || _isDisposed) return;

      final isChatScreenVisible = _isInForeground && _navIndex == 0;
      if (!isChatScreenVisible) {
        _appendMessage(ChatMessage(role: 'assistant', content: msg));
        _scrollToBottom();
        unawaited(_addNotifToHistory(msg));
      }

      // Show in-app notification popup if on another screen
      if (_navIndex != 0) {
        _showInAppNotificationPopup(msg);
      }
      // A proactive check-in should only use the notification alert. Reading
      // its full text aloud is disruptive when the user is using another app.
      if (kDebugMode) AppLogger.debug('ProactiveEngine', '$trigger → $msg');
    });
    // Start the proactive engine so random time messages and notifications work
    if (_proactiveEnabled) {
      ProactiveEngineService.instance.start();
    }
  }

  void _scheduleStartupTasks() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (kDebugMode)
          AppLogger.debug('Startup', '=== Requesting permissions ===');
        var micGranted = await _ensureMicPermission(requestIfNeeded: true);

        // Request Notification Permission for Android 13+
        if (await Permission.notification.isDenied) {
          await PermissionRequestQueue.run(
            () => Permission.notification.request(),
          );
        }
        var canNotifications = await _assistantModeService
            .canPostNotifications();
        if (!canNotifications) {
          await _assistantModeService.requestNotificationPermission();
          await Future.delayed(const Duration(milliseconds: 600));
          canNotifications = await _assistantModeService.canPostNotifications();
        }

        if (mounted) {
          setState(() => _sp.notificationsAllowed = canNotifications);
        } else {
          _sp.notificationsAllowed = canNotifications;
        }

        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission granted: $micGranted');

        // Load user profile early for system prompt customization
        try {
          await UserProfileService.instance.load();
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug('Startup', 'UserProfileService load failed: $e');
        }

        // Sync custom personas from Firestore
        try {
          final settings = await FirestoreService().loadSettings();
          if (settings.containsKey('customPersonasList')) {
            await PrefsCache.instance.setString(
              PrefsKeys.customPersonasList,
              settings['customPersonasList'],
            );
          }
        } catch (e) {
          if (kDebugMode)
            AppLogger.debug(
              'Startup',
              'Failed to load custom personas from Firestore: $e',
            );
        }

        // CRITICAL: Load persona BEFORE loading memory so we load the correct profile's chat history
        final prefs = PrefsCache.instance;
        final personaRaw = prefs.getString(_personaPrefKey) ?? 'Default';
        final persona = WaifuProfiles.getById(personaRaw).personaKey;
        _cp.selectedPersona = persona;
        if (kDebugMode) AppLogger.debug('Startup', 'Loaded persona: $persona');

        await _migrateLegacyChats();
        await _loadMemory(); // Load history early so it's ready when services start

        // Keep startup deterministic: config first, then wake engine.
        await _initServices();
        await _loadDevConfig();
        // Respect the user's saved wake word preference — no force-reset.
        await _loadWakePreferences();
        AppLogger.info(
          'WakeWord',
          'Wake word enabled by user: $_wakeWordEnabledByUser',
        );

        await _loadAssistantMode();

        if (micGranted && _wakeWordEnabledByUser) {
          AppLogger.info('Startup', '=== Initializing wake word ===');
          try {
            await _initWakeWord();
          } catch (e) {
            AppLogger.info('WakeWord', 'Init error: $e');
          }
          AppLogger.info('WakeWord', 'Wake word ready: $_wakeWordReady');
          if (_wakeWordReady) {
            AppLogger.info('Startup', '=== Starting wake word listening ===');
            try {
              await _ensureWakeWordActive();
            } catch (e) {
              AppLogger.info('WakeWord', 'Start error: $e');
            }
            AppLogger.info('Startup', '=== Wake word active ===');
          } else {
            AppLogger.info(
              'Startup',
              '=== Wake word initialization failed ===',
            );
          }
        } else {
          AppLogger.info(
            'Startup',
            '=== Skipping wake word (micGranted=$micGranted, enabled=$_wakeWordEnabledByUser) ===',
          );
          await _wakeWordService.stop();
        }
        unawaited(_drainPendingProactiveMessages());
        _startIdleTimer();

        // ── Phase 2: Initialize personality ecosystem on startup ──
        unawaited(_initPhase2());

        if (mounted) {
          final startupImages = [
            WaifuProfiles.current.avatar,
            WaifuProfiles.current.outfit,
            ...WaifuProfiles.current.backgrounds,
          ];
          for (final asset in startupImages) {
            unawaited(precacheImage(AssetImage(asset), context));
          }
        }

        // Prompt to set O2 Launcher as default (one-time)
        unawaited(_promptSetDefaultLauncher());
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Startup', 'Startup task error: $e');
      }
    });
  }

  Future<bool> _ensureMicPermission({required bool requestIfNeeded}) async {
    try {
      var status = await Permission.microphone.status;
      if (kDebugMode)
        AppLogger.debug('Permissions', 'Mic permission status: $status');

      if (status.isGranted) {
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission already granted');
        return true;
      }

      if (status.isDenied) {
        if (!requestIfNeeded) {
          AppLogger.info(
            'Permissions',
            'Mic permission denied (not requesting)',
          );
          return false;
        }
        if (kDebugMode)
          AppLogger.debug(
            'Permissions',
            'Permission denied, requesting now...',
          );
        // Other widgets (activity rings, calendar, etc.) may request
        // permissions concurrently at startup, which makes permission_handler
        // throw "A request for permissions is already running". Retry instead
        // of letting the mic permission silently fail.
        // Serialized queue: several widgets request permissions at startup
        // and permission_handler rejects overlapping requests.
        status = await PermissionRequestQueue.run(
          () => Permission.microphone.request(),
        );
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Request result: $status');
      } else if (status.isPermanentlyDenied) {
        if (kDebugMode)
          AppLogger.debug('Permissions', 'Mic permission permanently denied');
        if (mounted) {
          final shouldOpen = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              title: Text(
                'Permission Required',
                style: GoogleFonts.outfit(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Text(
                'Microphone permission is permanently denied. Please enable it in app settings to use background features.',
                style: GoogleFonts.outfit(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  height: 1.4,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.outfit(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.54),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(
                    'Open Settings',
                    style: GoogleFonts.outfit(
                      color: Colors.lightGreenAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
          if (shouldOpen == true) {
            await openAppSettings();
          }
        }
        return false;
      }

      if (status.isGranted) {
        AppLogger.info('Permissions', 'Mic permission granted after request');
        return true;
      }

      AppLogger.info(
        'Permissions',
        'Microphone permission not granted. Status: $status',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required for wake word.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return false;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Permissions', 'Mic permission check error: $e');
      return false;
    }
  }

  Future<bool> _ensureBatteryOptimizationBypass({
    required bool requestIfNeeded,
  }) async {
    if (!Platform.isAndroid) return true;
    try {
      var ignoring = await _assistantModeService
          .isIgnoringBatteryOptimizations();
      if (!ignoring && requestIfNeeded) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Allow 'Unrestricted battery' for reliable background wake word.",
              ),
              duration: Duration(seconds: 4),
            ),
          );
        }
        await _assistantModeService.requestIgnoreBatteryOptimizations();
        await Future.delayed(const Duration(milliseconds: 700));
        ignoring = await _assistantModeService.isIgnoringBatteryOptimizations();
      }
      return ignoring;
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('General', 'Battery optimization check error: $e');
      return false;
    }
  }

  void _appendMessage(ChatMessage message) {
    if (_isDisposed || !mounted) return;

    if (message.role == 'user' && message.content.trim().isNotEmpty) {
      _userMessageCount += 1;
      _idleBlockedUntilUserMessage = false;
      EmotionalMomentEngine.instance.recordUserMessage();
      ConversationPresenceService.instance.onUserReplied();
      AttentionFocusSystem.instance.onUserMessage(message.content);
      final topic = ChatController.detectTopic(message.content);
      unawaited(SelfReflectionService.instance.recordTopicMentioned(topic));
      unawaited(
        ConversationThreadMemory.instance.addMessage(
          role: 'user',
          content: message.content,
          topic: topic,
        ),
      );
    } else if (message.role == 'assistant') {
      AttentionFocusSystem.instance.onAiMessageSent();
      ConversationPresenceService.instance.onAiMessageSent();
      // Update world state on each AI message
      unawaited(
        MasterStateObject.instance.onExchangeComplete(
          topic: ChatController.detectTopic(message.content),
        ),
      );
      unawaited(
        ConversationThreadMemory.instance.addMessage(
          role: 'assistant',
          content: message.content,
          topic: ChatController.detectTopic(message.content),
        ),
      );
    }

    // ── Liveliness: trigger particles + mood update on AI messages
    if (message.role == 'assistant' && message.content.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 200), () {
        _triggerParticles(message.content);
        _updateMoodLabel();
      });
    }

    // Ensure we are updating state for basic list additions
    setState(() {
      final int insertIndex = _messages.length;
      _messages.add(message);
      _listKey.currentState?.insertItem(
        insertIndex,
        duration: const Duration(milliseconds: 280),
      );
    });

    unawaited(_saveMemory());
  }

  // ── ChatControllerDelegate hooks (Agent B wiring) ─────────────────────────
  // Standard widget-tree behaviour comes from ChatControllerDelegateMixin
  // (snackbars/toasts, haptics, rebuilds, drawer, navigation); the hooks below
  // bind the remaining host contract to this State's own widgets and state.

  @override
  void scrollToBottom({bool animate = true}) => _scrollToBottom();

  @override
  void scrollToIndex(int index, {bool animate = true}) {
    // Rows belong to an AnimatedList with no index-scroll affordance yet;
    // nothing invokes index scrolls in this wave — safe no-op until the
    // viewport controller is extracted.
  }

  @override
  String getComposerText() => _textController.text;

  @override
  void setComposerText(String text) => _textController.text = text;

  @override
  void clearComposer() => _textController.clear();

  @override
  void focusComposer() => _chatFocusNode.requestFocus();

  @override
  void unfocusComposer() => _chatFocusNode.unfocus();

  @override
  String? getSelectedImagePath() => _selectedImage?.path;

  @override
  void setSelectedImagePath(String? path) {
    if (mounted) {
      setState(() => _selectedImage = path == null ? null : File(path));
    }
  }

  @override
  void clearSelectedImage() {
    if (mounted) setState(() => _selectedImage = null);
  }

  @override
  void triggerParticles(String emotion) =>
      _particleKey.currentState?.trigger(emotion);

  @override
  void updateMood(String mood) {
    if (!ChatController.shouldUpdateMoodLabel(_currentMoodLabel, mood)) return;
    if (mounted) setState(() => _currentMoodLabel = mood);
  }

  @override
  void setBusy(bool isBusy) {
    if (mounted) {
      setState(() => _isBusy = isBusy);
    } else {
      _isBusy = isBusy;
    }
  }

  @override
  void setSubmitting(bool isSubmitting) {
    _isSubmittingText = isSubmitting;
  }

  @override
  void updateVoiceTranscript(String text) {
    _currentVoiceText = text;
  }

  @override
  void onMessageAppended(ChatMessage message) => _appendMessage(message);

  @override
  void onOptimisticSendStarted(String pendingId) {
    _pendingOptimisticIds.add(pendingId);
    _failedSendOriginals.remove(pendingId);
  }

  // ── L15: optimistic send reconciliation ───────────────────────────────────

  /// Promotes the optimistic user message to its persisted id after a
  /// successful dispatch and re-saves so Firestore holds the confirmed id too
  /// (`saveChatHistory` overwrites the whole history array, so the swap is
  /// idempotent — never a duplicate row). No-op when there is nothing pending.
  ///
  /// Routed through the [ChatControllerDelegate.onOptimisticSendConfirmed] hook
  /// (the same hook [ChatSendCoordinator.handleOptimisticSuccess] notifies).
  /// Intentionally *not* routed through `handleOptimisticSuccess` itself: this
  /// commit also fires mid-dispatch in `_sendToApiAndReply`, where the busy/
  /// submitting locks must survive until reply post-processing finishes —
  /// `handleOptimisticSuccess` force-clears them unconditionally.
  void _commitOptimisticMessage() {
    if (_isDisposed || _pendingOptimisticIds.isEmpty) return;
    final pendingIds = List<String>.from(_pendingOptimisticIds);
    _pendingOptimisticIds.clear();
    unawaited(_recordCompanionChatActivity());
    for (final pendingId in pendingIds) {
      onOptimisticSendConfirmed(
        pendingId,
        ChatController.confirmedIdFor(pendingId),
      );
    }
  }

  Future<void> _recordCompanionChatActivity() async {
    try {
      await context.read<CompanionProfileProvider>().recordChatActivity();
    } catch (e, st) {
      AppLogger.warn(
        'ChatHomePage',
        'Could not update companion arc: $e',
        e,
        st,
      );
    }
  }

  /// Marks the optimistic user message as failed, keeping the original wording
  /// in [_failedSendOriginals] so the bubble's retry affordance can resend it
  /// verbatim. Reuses the `CONNECTION_SYNC_ERROR:` convention that
  /// `ChatBubbleRenderer` already styles as an error bubble.
  ///
  /// Routed through [ChatSendCoordinator.handleOptimisticFailure]: it builds
  /// the retryable failure content via `ChatController.optimisticFailureContent`
  /// and notifies [ChatControllerDelegate.onOptimisticSendFailed], which owns
  /// the retry bookkeeping + in-place bubble mutation.
  void _failOptimisticMessage(String reason) {
    if (_isDisposed || _pendingOptimisticIds.isEmpty) return;
    final pendingId = _pendingOptimisticIds.removeAt(0);
    final idx = _messages.indexWhere((m) => m.id == pendingId);
    if (idx == -1) return;
    _sendCoordinator.handleOptimisticFailure(
      pendingId: pendingId,
      originalText: _messages[idx].content,
    );
    AppLogger.debug('Chat', 'Optimistic send marked failed: $reason');
  }

  /// L15 retry affordance: drop the failed bubble and put its text back in the
  /// composer so the user can review/edit before resending.
  void _retryFailedSend(ChatMessage msg) {
    final original =
        _failedSendOriginals.remove(msg.id) ??
        _sendCoordinator.recoverFailedContent(msg.content);
    if (original == null) return;
    final idx = _messages.indexWhere((m) => m.id == msg.id);
    if (idx != -1) {
      // AnimatedList owns the row, so remove through it to keep the indices of
      // the remaining bubbles in sync.
      _listKey.currentState?.removeItem(
        idx,
        (context, animation) => const SizedBox.shrink(),
        duration: const Duration(milliseconds: 200),
      );
      _messages.removeAt(idx);
    }
    _textController.text = original;
    _chatFocusNode.requestFocus();
    if (mounted) setState(() {});
    // Persist the removal so the failed bubble does not come back on restart.
    unawaited(_saveMemory());
  }

  /// Delegate hook (Agent B wiring): promotes the pending bubble to its
  /// persisted id. Invoked by [_commitOptimisticMessage] and, equivalently,
  /// by [ChatSendCoordinator.handleOptimisticSuccess].
  @override
  void onOptimisticSendConfirmed(String pendingId, String confirmedId) {
    final idx = _messages.indexWhere((m) => m.id == pendingId);
    if (idx == -1) return;
    void promote() {
      _messages[idx] = _messages[idx].copyWith(id: confirmedId);
    }

    if (mounted) {
      setState(promote);
    } else {
      promote();
    }
    unawaited(_saveMemory());
  }

  /// Delegate hook (Agent B wiring): records the original wording for the
  /// retry affordance and flips the pending bubble into the styled
  /// `CONNECTION_SYNC_ERROR:` failure bubble in place.
  @override
  void onOptimisticSendFailed(String pendingId, String errorText) {
    final idx = _messages.indexWhere((m) => m.id == pendingId);
    if (idx == -1) return;
    final original = _messages[idx].content;
    final confirmedId = ChatController.confirmedIdFor(pendingId);
    _failedSendOriginals[confirmedId] = original;
    void markFailed() {
      _messages[idx] = _messages[idx].copyWith(
        id: confirmedId,
        content: errorText,
      );
    }

    if (mounted) {
      setState(markFailed);
    } else {
      markFailed();
    }
    unawaited(_saveMemory());
  }

  // ── API Retry with Exponential Backoff ─────────────────────────────────────
  Future<String> _sendWithRetry(
    List<Map<String, dynamic>> payload, {
    int maxAttempts = 3,
    String? modelOverride,
    Duration? requestTimeout,
  }) async {
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final reply = await _apiService.sendConversation(
          payload,
          modelOverride: modelOverride,
          requestTimeout: requestTimeout,
        );
        if (reply.isNotEmpty) return reply;
      } catch (e) {
        if (attempt == maxAttempts) rethrow;
        final delay = Duration(milliseconds: 800 * attempt);
        if (kDebugMode)
          AppLogger.debug(
            'API',
            'attempt $attempt failed, retrying in ${delay.inMilliseconds}ms: $e',
          );
        await Future.delayed(delay);
      }
    }
    return '';
  }

  // ── Sleep Timer for Music ──────────────────────────────────────────────────

  // ── Reaction Picker ────────────────────────────────────────────────────────
  void _showReactionPicker(BuildContext context, ChatMessage msg) {
    const reactions = ['❤️', '😂', '😮', '😢', '🔥', '👏', '💕', '✨'];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        child: GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          glow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'React to this message',
                style: GoogleFonts.outfit(
                  color: colors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Pick a quick response for this assistant reply.',
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: reactions.map((emoji) {
                    final isSelected = msg.reaction == emoji;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: GestureDetector(
                        onTap: () async {
                          Navigator.pop(context);
                          final isHeart = emoji == '❤️';
                          final isNew = msg.reaction != emoji;
                          setState(() {
                            final idx = _messages.indexWhere(
                              (m) => m.id == msg.id,
                            );
                            if (idx != -1) {
                              _messages[idx] = _messages[idx].copyWith(
                                reaction: isSelected ? null : emoji,
                              );
                            } else {
                              // Fallback for pastMessages
                              final pIdx = _cp.pastMessages.indexWhere(
                                (m) => m.id == msg.id,
                              );
                              if (pIdx != -1) {
                                _cp.pastMessages[pIdx] = _cp.pastMessages[pIdx]
                                    .copyWith(
                                      reaction: isSelected ? null : emoji,
                                    );
                              }
                            }
                          });
                          if (isHeart && isNew && msg.role == 'assistant') {
                            await AffectionService.instance.addPoints(5);
                            if (mounted) setState(() {});
                            _showInAppNotificationPopup('+5 affection ❤️');
                          }
                          HapticGate.run(HapticFeedback.lightImpact);
                          unawaited(_saveMemory());
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? tokens.heroGradient
                                : LinearGradient(
                                    colors: <Color>[
                                      tokens.panelElevated,
                                      tokens.panelMuted,
                                    ],
                                  ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? colors.primary.withValues(alpha: 0.42)
                                  : tokens.outline,
                            ),
                            boxShadow: isSelected
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: colors.primary.withValues(
                                        alpha: 0.22,
                                      ),
                                      blurRadius: 18,
                                      spreadRadius: -2,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // SEC-SHARE-01: Validate a SharedMediaFile received from an external share intent.
  //
  // Rules:
  //   1. Only image/* MIME types are accepted for the Screen Vision OCR path.
  //      text/* shares are intentionally not accepted here (the DLP service
  //      handles those; inserting raw shared text directly into the chat prompt
  //      is an injection vector).
  //   2. The resolved path must be absolute and must not contain path-traversal
  //      sequences ("../", "..\\").  An attacker-controlled path like
  //      "content://evil/../../../data/data/..." could otherwise read private
  //      app files if the content provider is later opened as a File.
  //   3. The path must resolve to a file that actually exists on disk (or is a
  //      content:// URI supplied by the platform — in that case
  //      receive_sharing_intent copies it to a cache dir so the .path is a real
  //      absolute path and File.existsSync() will return true).
  //
  // Returns the validated absolute path, or null if validation fails.
  String? _validateSharedMediaFile(SharedMediaFile file) {
    // Rule 1 — MIME type allowlist (image only for Screen Vision OCR).
    final type = file.type;
    if (type != SharedMediaType.image) {
      AppLogger.warn(
        'ChatHome',
        'SEC-SHARE-01: rejected share — unexpected type=$type',
      );
      return null;
    }

    final raw = file.path;

    // Rule 2 — no path traversal.
    if (raw.contains('..')) {
      AppLogger.warn(
        'ChatHome',
        'SEC-SHARE-01: rejected share — path traversal detected',
      );
      return null;
    }

    // Rule 2b — must be absolute (not relative, not empty).
    if (raw.isEmpty || !raw.startsWith('/')) {
      AppLogger.warn(
        'ChatHome',
        'SEC-SHARE-01: rejected share — path is not absolute',
      );
      return null;
    }

    // Rule 3 — file must exist.
    try {
      if (!File(raw).existsSync()) {
        AppLogger.warn(
          'ChatHome',
          'SEC-SHARE-01: rejected share — file does not exist at path',
        );
        return null;
      }
    } catch (_) {
      AppLogger.warn('ChatHome', 'SEC-SHARE-01: rejected share — existsSync threw');
      return null;
    }

    return raw;
  }

  void _startWakeWatchdog() {
    _wakeWatchdogTimer?.cancel();
    _wakeWatchdogTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted || _isDisposed) return;
      if (!_wakeWordEnabledByUser) return;
      unawaited(_ensureWakeWordActive());
    });
  }

  Future<void> _promptSetDefaultLauncher() async {
    if (!mounted) return;
    await LauncherSelectionHelper.instance.showIfNeeded(context);
  }

  Timer? _scheduledMsgTimer;
  final Set<String> _playedScheduledMsgs =
      {}; // prevent duplicate plays in same minute
  static const int _maxPlayedScheduledMsgs = 200;

  void _startScheduledMsgTimer() {
    _scheduledMsgTimer?.cancel();
    _scheduledMsgTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      if (!mounted || _isDisposed) return;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final now = DateTime.now();
      if (now.second > 30) return;

      try {
        final snap = await FirebaseFirestore.instance
            .collection('scheduled_messages')
            .doc(user.uid)
            .get();
        if (!snap.exists) return;

        final list = (snap.data()?['messages'] as List?) ?? [];
        final int currentDay = now.weekday; // 1 = Mon, 7 = Sun
        final int currentHour = now.hour;
        final int currentMinute = now.minute;

        for (final item in list) {
          final m = item as Map<String, dynamic>;
          final enabled = m['enabled'] as bool? ?? false;
          final days = List<int>.from(m['days'] as List? ?? []);
          final hour = m['hour'] as int? ?? -1;
          final minute = m['minute'] as int? ?? -1;
          final String id = m['id'] as String? ?? '';
          final String message = m['message'] as String? ?? '';

          if (!enabled || !days.contains(currentDay)) continue;
          if (hour == currentHour && minute == currentMinute) {
            final playKey =
                '${id}_${now.year}_${now.month}_${now.day}_${hour}_$minute';
            if (!_playedScheduledMsgs.contains(playKey)) {
              // Cap set size to prevent unbounded growth
              if (_playedScheduledMsgs.length >= _maxPlayedScheduledMsgs) {
                _playedScheduledMsgs.clear();
              }
              _playedScheduledMsgs.add(playKey);

              if (mounted) {
                _appendMessage(
                  ChatMessage(role: 'assistant', content: message),
                );

                // Show a quick visual indicator
                setState(() {
                  _showInAppNotif = true;
                  _inAppNotifText = '⏰ Scheduled: $message';
                });

                _inAppNotifHideTimer?.cancel();
                _inAppNotifHideTimer = Timer(const Duration(seconds: 5), () {
                  if (mounted) setState(() => _showInAppNotif = false);
                });
              }
            }
          }
        }
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Messages', 'Scheduled msg check error: $e');
      }
    });
    // Play set is cleared once on init; each key includes the date so it won't grow past daily unique messages.
  }

  Future<void> _loadWakePreferences() async {
    final snapshot = loadChatSettings(
      sp: _sp,
      vp: _vp,
      cp: _cp,
      personaPrefKey: _personaPrefKey,
    );
    if (mounted) {
      setState(() {
        _wakeWordEnabledByUser = snapshot.wakeWordEnabledByUser;
        _idleTimerEnabled = snapshot.idleTimerEnabled;
        _idleDurationSeconds = snapshot.idleDurationSeconds;
        _proactiveIntervalSeconds = snapshot.proactiveIntervalSeconds;
        _proactiveRandomEnabled = snapshot.proactiveRandomEnabled;
        _proactiveEnabled = snapshot.proactiveEnabled;
        _voiceModel = snapshot.voiceModel;
        _selectedPersona = snapshot.selectedPersona;
      });
    } else {
      _wakeWordEnabledByUser = snapshot.wakeWordEnabledByUser;
      _idleTimerEnabled = snapshot.idleTimerEnabled;
      _idleDurationSeconds = snapshot.idleDurationSeconds;
      _proactiveIntervalSeconds = snapshot.proactiveIntervalSeconds;
      _proactiveRandomEnabled = snapshot.proactiveRandomEnabled;
      _proactiveEnabled = snapshot.proactiveEnabled;
      _voiceModel = snapshot.voiceModel;
      _selectedPersona = snapshot.selectedPersona;
    }
    _syncLiteModeRuntime();
    if (_idleTimerEnabled) {
      _startIdleTimer();
    } else {
      _idleTimer?.cancel();
    }
    // Ensure proactive scheduler uses loaded saved values immediately.
    _startProactiveTimer();
    // Apply loaded voice model and speed to TTS service
    _applyVoiceModelToTts(_voiceModel);
    _ttsService.speed = _ttsSpeed;
    if (_continuousTtsEnabled) {
      _ttsQueue.ensureActive();
    } else {
      unawaited(_ttsQueue.stop());
    }
  }

  void _syncLiteModeRuntime() {
    // lite mode only affects particles/background — handled by AdaptivePerformanceEngine
  }

  Future<void> _toggleLiteMode() async {
    await _sp.toggleLiteMode();
    _syncLiteModeRuntime();
  }

  Future<void> _toggleAppLock() async {
    await _sp.toggleAppLock();
    if (mounted) {
      AppLockScope.keyOf(
        context,
      ).currentState?.updateLockStatus(_appLockEnabled);
    }
  }

  Future<void> _persistWakeWordEnabled(bool enabled) async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.wakeWordEnabled, enabled);
  }

  Future<void> _toggleWakeWordEnabled() async {
    final next = !_wakeWordEnabledByUser;

    if (next) {
      final hasMic = await _ensureMicPermission(requestIfNeeded: true);
      if (!hasMic) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Microphone permission is required for wake word detection. Please enable it in app settings.',
              ),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }
    }

    await _persistWakeWordEnabled(next);

    if (mounted) {
      setState(() => _wakeWordEnabledByUser = next);
    } else {
      _wakeWordEnabledByUser = next;
    }
    unawaited(_ensureWakeWordActive());

    if (!_wakeWordEnabledByUser) {
      _wakeWordReady = false;
      await _wakeWordService.stop();
      if (_assistantModeEnabled) {
        await _assistantModeService.setWakeMode(false);
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Wake word disabled')));
      }
      return;
    }

    // Clear any stale suspend flag so wake word can actually start.
    _suspendWakeWord = false;
    if (!_wakeWordReady) {
      await _initWakeWord();
    }
    await _ensureWakeWordActive();
    if (_assistantModeEnabled) {
      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled &&
            !_isInForeground &&
            hasMic &&
            _wakeWordEnabledByUser,
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Wake word enabled')));
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_chatProviderListener != null) {
      _cp.removeListener(_chatProviderListener!);
      _chatProviderListener = null;
    }
    CompanionActionRegistry.instance.unregisterAll(
      _companionRegisteredActionIds,
    );
    _companionRegisteredActionIds.clear();
    if (widget.embedInShell) {
      EmbeddedBackBridge.unregister(_handleEmbeddedBack);
    }
    AppStateLifecycleCoordinator.instance.disposeScreen(_lifecycleScopeId);
    _removeProactiveListener?.call();
    _removeProactiveListener = null;
    WidgetsBinding.instance.removeObserver(this);
    _backgroundTransitionTimer?.cancel();
    _idleTimer?.cancel();
    _proactiveMessageTimer?.cancel();
    _wakeEffectTimer?.cancel();
    _wakeWatchdogTimer?.cancel();
    _wakeInitRetryTimer?.cancel();
    _widgetRefreshTimer?.cancel();
    _busyTimer?.cancel();
    _inputStuckWatchdog?.cancel();
    _togglingMicTimeout?.cancel();
    _scrollDebounceTimer?.cancel();
    _autoListenRestartTimer?.cancel();
    _inAppNotifHideTimer?.cancel();
    _searchDebounce?.cancel();
    _scheduledMsgTimer?.cancel();
    // #27 FIX: dispose() is synchronous — async services must be cleaned via unawaited.
    // Fire-and-forget is intentional here: awaiting would block super.dispose() and risk
    // use-after-dispose if framework expects immediate teardown. Errors are swallowed
    // with catchError so they don't become unhandled exceptions; services handle
    // their own internal state cleanup and will be re-initialized on next mount.
    unawaited(
      _speechService.cancel().catchError((Object e) {
        if (kDebugMode) AppLogger.debug('Dispose', 'speech cancel error: $e');
      }),
    );
    _ttsQueue.removeListener(_onTtsQueueChanged);
    _listeningVoiceProvider?.removeListener(_onVoiceProviderChanged);
    _listeningVoiceProvider = null;
    unawaited(
      _ttsQueue.stop().catchError((Object e) {
        if (kDebugMode) AppLogger.debug('Dispose', 'tts queue stop error: $e');
      }),
    );
    if (_ownsTtsService) {
      unawaited(
        _ttsService.dispose().catchError((Object e) {
          if (kDebugMode) AppLogger.debug('Dispose', 'tts dispose error: $e');
        }),
      );
    }
    unawaited(
      _wakeWordService.dispose().catchError((Object e) {
        if (kDebugMode) AppLogger.debug('Dispose', 'wake dispose error: $e');
      }),
    );
    // #302: tear down the long-lived singletons so their timers/streams don't
    // outlive the app. Guarded — a missing dispose() shouldn't crash teardown.
    for (final disposeFn in [
      () => ProactiveAIService.instance.dispose(),
      () => RealWorldPresenceEngine.instance.dispose(),
      () => SimulatedLifeLoop.instance.dispose(),
    ]) {
      try {
        disposeFn();
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Dispose', 'singleton dispose error: $e');
      }
    }
    // #267: release the shared HTTP client.
    disposeHttpClient();
    _animationController.dispose();
    _scrollController.dispose();
    _textController.dispose();
    _chatFocusNode.dispose();
    _chatSearchController.dispose();
    _shareIntentStreamTimer?.cancel();
    _shareIntentInitialTimer?.cancel();
    _fastPathSafetyTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;
    _backgroundTransitionTimer?.cancel();

    if (state == AppLifecycleState.resumed) {
      _suspendWakeWord = false;
      if (_autoListenResumeAfterBackground) {
        // The background assistant hand-off paused continuous voice mode;
        // the mode stays on until the user explicitly turns it off.
        _autoListenResumeAfterBackground = false;
        _isAutoListening = true;
      }
      if (_assistantModeEnabled) {
        // Hand-off: stop native wake first, then restore Flutter wake.
        unawaited(() async {
          await _assistantModeService.setProactiveMode(false);
          await _assistantModeService.setWakeMode(false);
          if (!_wakeWordReady) {
            await _initWakeWord();
          }
          if (_isAutoListening) {
            _scheduleAutoListenRestart(
              delay: const Duration(milliseconds: 1200),
            );
          } else {
            await _ensureWakeWordActive();
          }
          await _drainPendingProactiveMessages();
        }());
        return;
      }

      if (!_wakeWordReady) {
        unawaited(_initWakeWord());
      }
      if (_isAutoListening) {
        _scheduleAutoListenRestart(delay: const Duration(milliseconds: 1200));
      } else {
        unawaited(_ensureWakeWordActive());
      }
      unawaited(_drainPendingProactiveMessages());
      return;
    }

    // Ignore transient inactive state (e.g. notification shade, quick overlays)
    // to avoid false background wake/mic transitions and audible system cues.
    if (state == AppLifecycleState.inactive) {
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      // Capture state now so the timer callback doesn't race against a
      // subsequent resumed event that may flip _isInForeground back to true.
      final capturedState = state;
      _backgroundTransitionTimer = Timer(const Duration(milliseconds: 450), () {
        if (_isDisposed) return;
        // Only proceed if we are still in the non-foreground state that
        // triggered this timer (guards against rapid pause→resume transitions).
        if (capturedState == AppLifecycleState.resumed) return;
        if (_assistantModeEnabled) {
          unawaited(_enterBackgroundAssistantMode());
        } else {
          unawaited(_speechService.stopListening());
          if (_wakeWordEnabledByUser) {
            _suspendWakeWord = false;
            unawaited(_ensureWakeWordActive());
          } else {
            unawaited(_wakeWordService.stop());
          }
        }
      });
    }
  }

  Future<void> _drainPendingProactiveMessages() async {
    if (_drainPendingInProgress) return;
    _drainPendingInProgress = true;
    try {
      final prefs = PrefsCache.instance;
      final snapshotRaw =
          prefs.getString(PrefsKeys.pendingProactiveMessages) ?? '[]';
      final snapshot = ChatController.decodePendingQueue(snapshotRaw);
      final list = snapshot;
      if (list.isNotEmpty) {
        bool addedAny = false;
        for (var l in list) {
          final parsed = ChatController.parsePendingEntry(l);
          if (parsed == null) continue;
          final role = parsed['role'] ?? 'assistant';
          final text = parsed['content'] ?? '';

          if (text.isNotEmpty) {
            final safeRole = role == 'user' ? 'user' : 'assistant';
            _appendMessage(ChatMessage(role: safeRole, content: text));
            if (safeRole == 'assistant') {
              await _addNotifToHistory(text);
            }
            addedAny = true;
          }
        }
        if (addedAny) {
          _scrollToBottom();
          await _saveMemory();
        }
        final latestRaw =
            prefs.getString(PrefsKeys.pendingProactiveMessages) ?? '[]';
        final latest = ChatController.decodePendingQueue(latestRaw);
        final remaining = ChatController.subtractDrainedEntries(
          latest: latest,
          drained: list,
        );
        await prefs.setString(
          PrefsKeys.pendingProactiveMessages,
          jsonEncode(remaining),
        );
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Messages', 'Error reading pending messages: $e');
    } finally {
      _drainPendingInProgress = false;
    }
  }

  Future<void> _enterBackgroundAssistantMode() async {
    // Background priority: native assistant service owns wake/STT while app is not foreground.
    await _speechService.stopListening();
    await _ttsQueue.interruptCurrent();

    _autoListenResumeAfterBackground = _isAutoListening;
    _isAutoListening = false;
    _isSpeaking = false;
    _isTtsPaused = false;
    _isManualMicSession = false;
    _suspendWakeWord = true;

    try {
      // Flush current preference values to FlutterSharedPreferences NOW so that
      // syncBackgroundWakeFromFlutterPrefs() in the native service reads fresh
      // values even if the native service is restarted after a swipe-away.
      final prefs = PrefsCache.instance;
      await prefs.setBool(PrefsKeys.wakeWordEnabled, _wakeWordEnabledByUser);
      await prefs.setBool(
        PrefsKeys.assistantModeEnabled,
        _assistantModeEnabled,
      );
      await prefs.setBool(PrefsKeys.proactiveEnabled, _proactiveEnabled);

      await _assistantModeService.start(
        apiKey: _devApiKeyOverride.isNotEmpty
            ? _devApiKeyOverride
            : AppConfig().primaryAiApiKey,
        apiUrl: _devApiUrlOverride.isNotEmpty
            ? _devApiUrlOverride
            : _defaultApiUrl,
        model: _devModelOverride.trim().isNotEmpty
            ? _devModelOverride.trim()
            : _defaultModel,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: _effectiveTtsModel,
        ttsVoice: _effectiveTtsVoice,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveIntervalSeconds * 1000,
        proactiveRandomEnabled: _proactiveRandomEnabled,
        requireMicrophone: Platform.isAndroid && _wakeWordEnabledByUser,
      );
      // App is outside foreground now: allow proactive notifications if enabled.
      await _assistantModeService.setProactiveMode(_proactiveEnabled);
      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled && hasMic && _wakeWordEnabledByUser,
      );
      // We no longer stop the Flutter ONNX wake word engine in the background.
      // The native service will keep the process alive, and Dart will handle wake word.
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('WakeWord', 'Background wake start error: $e');
    }
  }

  Future<void> _initServices() async {
    try {
      await _speechService.init();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Speech', 'Speech init error: $e');
    }
    try {
      await MusicPlayerService.initHandler();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Music', 'AudioService init error: $e');
    }
    try {
      await MusicPlayerService.instance.init();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Music', 'Music player init error: $e');
    }
  }

  Future<void> _initWakeWord() async {
    if (_isDisposed || _wakeWordReady || _wakeInitInProgress) {
      AppLogger.info(
        'WakeWord',
        'skipped (disposed=$_isDisposed ready=$_wakeWordReady inProgress=$_wakeInitInProgress)',
      );
      return;
    }
    if (!_wakeWordEnabledByUser) {
      AppLogger.info('WakeWord', 'skipped (user disabled)');
      return;
    }
    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (!hasMic) {
      AppLogger.info('WakeWord', 'skipped (no mic permission)');
      return;
    }
    _wakeInitInProgress = true;
    try {
      AppLogger.info('WakeWord', 'Starting ONNX wake word initialization...');
      await _wakeWordService.init(_onWakeWordDetected);
      // Apply strict/relaxed thresholds based on user setting
      _wakeWordService.setStrictMode(_advancedStrictWake);
      _wakeWordReady = true;
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryCount = 0;
      AppLogger.info('WakeWord', 'SUCCESS');
    } catch (e, st) {
      AppLogger.info('WakeWord', 'FAILED - $e\n$st');

      _wakeInitRetryCount++;
      if (_wakeInitRetryCount > _maxWakeInitRetries) {
        AppLogger.info(
          'WakeWord',
          'Max retries ($_maxWakeInitRetries) reached, giving up',
        );
        return;
      }
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryTimer = Timer(const Duration(seconds: 8), () {
        if (mounted && !_wakeWordReady) {
          AppLogger.info(
            'WakeWord',
            'Retrying after 8 seconds (attempt $_wakeInitRetryCount/$_maxWakeInitRetries)',
          );
          unawaited(_initWakeWord());
        }
      });
    } finally {
      _wakeInitInProgress = false;
    }
  }

  Future<void> _onWakeWordDetected(int keywordIndex) async {
    try {
      if (_isDisposed || !mounted) return;
      if (!_wakeWordEnabledByUser) return;
      if (_isManualMicSession) return;
      final now = DateTime.now();
      final lastWake = _lastWakeDetectedAt;
      if (lastWake != null && now.difference(lastWake) < _wakeDetectCooldown) {
        return;
      }
      if (_isBusy || _isSpeaking || _speechService.listening) {
        return;
      }

      // Set cooldown immediately to block concurrent detections before any await
      _lastWakeDetectedAt = now;

      if (!mounted || _isDisposed) return;
      _showWakeEffect();

      // Map keywordIndex to wake word label
      String wakeName = '';
      try {
        final loaded = _wakeWordService.loadedKeywords;
        if (keywordIndex >= 0 && keywordIndex < loaded.length) {
          wakeName = loaded[keywordIndex];
        }
      } catch (e) {
        if (kDebugMode) AppLogger.debug('Component', 'error: $e');
      }

      // Show overlay on wake word regardless of which screen is active
      bool isBackground = _appLifecycleState != AppLifecycleState.resumed;
      if (Platform.isAndroid && _wakePopupEnabled) {
        await _assistantModeService.showOverlay(
          status: 'Wake word detected',
          transcript: wakeName.isNotEmpty ? wakeName : 'Speak your command',
        );
      } else if (isBackground) {
        await _assistantModeService.bringToFront();
      }

      await _showBackgroundListeningNotification(
        status: 'Wake word detected',
        transcript: wakeName,
        pulse: _soundOnWake,
      );

      _suspendWakeWord = true;
      await _wakeWordService.stop().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      await Future.delayed(const Duration(milliseconds: 80));
      if (!mounted || _isDisposed) return;
      if (!_speechService.listening && !_isBusy) {
        await _startSttFromWake();
      }
    } catch (e) {
      // ignore: avoid_print
      if (kDebugMode) AppLogger.debug('WakeWord', 'callback error: $e');
      await _showBackgroundListeningNotification(
        status: 'Mic error',
        transcript: 'Retrying wake word...',
      ).timeout(const Duration(seconds: 3), onTimeout: () {});
      await _ensureWakeWordActive();
    }
  }

  void _showWakeEffect() {
    if (_isDisposed) return;
    _wakeEffectTimer?.cancel();
    if (mounted) {
      setState(() => _wakeEffectVisible = true);
    } else {
      _wakeEffectVisible = true;
    }
    if (_hapticFeedbackEnabled) {
      HapticGate.run(HapticFeedback.lightImpact);
    }
    _wakeEffectTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted && !_isDisposed) {
        setState(() => _wakeEffectVisible = false);
      } else {
        _wakeEffectVisible = false;
      }
    });
  }

  Future<void> _ensureWakeWordActive() {
    final inFlight = _ensureWakeWordActiveTask;
    if (inFlight != null) {
      return inFlight;
    }

    final task = _ensureWakeWordActiveInternal();
    _ensureWakeWordActiveTask = task;
    task.whenComplete(() {
      if (identical(_ensureWakeWordActiveTask, task)) {
        _ensureWakeWordActiveTask = null;
      }
    });
    return task;
  }

  Future<void> _ensureWakeWordActiveInternal() async {
    if (!mounted || _isDisposed) return;

    if (!_wakeWordEnabledByUser) {
      if (_wakeWordService.isRunning) {
        // ignore: avoid_print
        AppLogger.info('WakeGuard', 'Stopping: user disabled wake word');
        await _wakeWordService.stop().timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
      }
      _wakeWordReady = false;
      return;
    }

    // In background assistant mode, native service handles foreground priority for closed-app reliability.
    // The Flutter ONNX model will continue running to detect wake words.
    // (We removed the old behavior of stopping _wakeWordService here).

    // While an actual mic/audio flow is active, keep wake engine paused.
    // Note: _isSpeaking is intentionally NOT blocked here — the ONNX wake
    // word engine uses AudioRecord on a separate audio session from
    // MediaPlayer (TTS), so they coexist fine. Blocking on _isSpeaking
    // prevented the wake word from ever re-arming after a TTS reply.
    if (_isBusy || (_isAutoListening && _speechService.listening)) {
      AppLogger.info(
        'WakeGuard',
        'Blocked: busy=$_isBusy autoListen=$_isAutoListening sttListening=${_speechService.listening}',
      );
      if (_wakeWordService.isRunning) {
        await _wakeWordService.stop().timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
      }
      return;
    }

    // Auto-clear suspend flag only when STT is not actively recording and
    // no manual mic session is in progress. Prevents the flag from getting
    // stuck after a wake→STT→response cycle, while also preventing the wake
    // word from restarting mid-session when user tapped the mic button.
    if (_suspendWakeWord && !_speechService.listening && !_isManualMicSession) {
      AppLogger.info('WakeGuard', 'Auto-clearing _suspendWakeWord');
      _suspendWakeWord = false;
    }

    if (_wakeWordService.isRunning) {
      return;
    }

    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (!hasMic) {
      AppLogger.info('WakeGuard', 'No mic permission');
      return;
    }

    if (!_wakeWordReady) {
      AppLogger.info('WakeGuard', 'Initializing wake word...');
      await _initWakeWord();
      if (!_wakeWordReady) {
        // ignore: avoid_print
        if (kDebugMode) AppLogger.debug('WakeGuard', 'Init failed, giving up');
        return;
      }
    }

    try {
      AppLogger.info('WakeGuard', 'Starting wake word service...');
      await _wakeWordService.start().timeout(
        const Duration(seconds: 10),
        onTimeout: () {},
      );
      AppLogger.info('WakeGuard', 'Wake word service started OK');
    } catch (e) {
      AppLogger.info('WakeWord', 'start error: $e');
      _wakeInitRetryTimer?.cancel();
      _wakeInitRetryTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && !_isDisposed) {
          unawaited(_initWakeWord());
        }
      });
    }
  }

  void _onSpeechStatusChanged(String status) {
    if (!mounted || _isDisposed) return;
    final updatesUi =
        status == 'listening' || status == 'done' || status == 'notListening';
    if (updatesUi) {
      setState(() {});
    }
    if (status == 'listening') {
      unawaited(
        _showBackgroundListeningNotification(
          status: 'Listening...',
          transcript: '',
        ),
      );
    } else if (status == 'done' || status == 'notListening') {
      if (_isManualMicSession) {
        // A final result clears the manual session before the service emits
        // "done" or "notListening". Reaching this branch means recognition
        // stopped without a final transcript (usually silence timeout), so
        // reset the UI instead of leaving the header mic stuck active.
        _finishManualMicWithoutResult();
        unawaited(_setBackgroundIdleNotification());
        if (!_isAutoListening) unawaited(_ensureWakeWordActive());
        return;
      }
      unawaited(_setBackgroundIdleNotification());
      // Continuous voice mode: the recogniser session ended on its own
      // (Android timeout, no-match, system teardown). Reopen the mic instead
      // of re-arming the wake word so the user never has to tap the mic.
      if (_isAutoListening) {
        _scheduleAutoListenRestart();
        return;
      }
      if (!_lastWakeResultHadCommand && !_isManualMicSession) {
        _consecutiveWakeMisses++;
      }
      _lastWakeResultHadCommand = false;
      _suspendWakeWord = false;
      final backoffDelay = (_consecutiveWakeMisses > 3)
          ? const Duration(seconds: 30)
          : (_consecutiveWakeMisses > 1)
          ? const Duration(seconds: 15)
          : const Duration(seconds: 5);
      if (_consecutiveWakeMisses > 0 && _consecutiveWakeMisses <= 3) {
        Future.delayed(backoffDelay, () {
          if (mounted && !_isDisposed) _ensureWakeWordActive();
        });
      } else if (_consecutiveWakeMisses > 3) {
        Future.delayed(backoffDelay, () {
          if (!mounted || _isDisposed) return;
          _consecutiveWakeMisses = 0;
          _ensureWakeWordActive();
        });
      } else {
        unawaited(_ensureWakeWordActive());
      }
    }
  }

  void _onVoiceProviderChanged() {
    if (_isDisposed || !mounted) return;
    final current = _listeningVoiceProvider?.isAutoListening ?? false;
    if (current == _lastKnownAutoListening) return;
    _lastKnownAutoListening = current;
    if (!_isInForeground) return;
    if (current) {
      _scheduleAutoListenRestart(delay: const Duration(milliseconds: 300));
    } else {
      _autoListenRestartTimer?.cancel();
      _autoListenRestartTimer = null;
      if (_speechService.listening && !_isManualMicSession) {
        unawaited(_speechService.cancel());
      }
      _suspendWakeWord = false;
      if (_wakeWordEnabledByUser) {
        unawaited(_ensureWakeWordActive());
      }
    }
  }

  void _onSpeechError(String error) {
    if (kDebugMode) AppLogger.debug('Speech', 'Speech error: $error');
    final normalizedError = error.toLowerCase().replaceAll('-', '_');
    final isSpeechTimeout =
        normalizedError.contains('speech_timeout') ||
        normalizedError.contains('no_match');
    if (isSpeechTimeout &&
        (_isBusy || _isSpeaking || _ttsSpeaking || _ttsQueue.hasPending)) {
      return;
    }
    if (_isManualMicSession && mounted) {
      if (isSpeechTimeout) {
        _finishManualMicWithoutResult();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.contains('offline')
                  ? 'Offline: please check your internet connection.'
                  : 'Mic error ($error). Please try again.',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
    if (_isAutoListening && isSpeechTimeout && !_isManualMicSession) {
      _scheduleAutoListenRestart(delay: const Duration(milliseconds: 450));
      return;
    }
    unawaited(
      _showBackgroundListeningNotification(
        status: 'Mic error',
        transcript: 'Trying to recover...',
      ),
    );
    unawaited(_recoverMicAndWake());
  }

  void _finishManualMicWithoutResult() {
    if (!_isManualMicSession) return;
    _isManualMicSession = false;
    _suspendWakeWord = false;
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("I didn't hear anything. Tap the mic and try again."),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _startSttFromWake() async {
    _isManualMicSession = false;
    var started = await _speechService.startListening();
    if (started) return;
    if (!mounted || _isDisposed) return;

    await _speechService.recover();
    if (!mounted || _isDisposed) return;
    started = await _speechService.startListening();
    if (!started) {
      _suspendWakeWord = false;
      await _showBackgroundListeningNotification(
        status: "Can't use mic",
        transcript: 'Check mic permission / other app using mic',
      );
      await _ensureWakeWordActive();
    }
  }

  Future<void> _recoverMicAndWake() async {
    await _speechService.stopListening().timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    await Future.delayed(const Duration(milliseconds: 300));
    await _speechService.recover().timeout(
      const Duration(seconds: 3),
      onTimeout: () => false,
    );
    if (!mounted || _isDisposed) return;
    _suspendWakeWord = false;
    if (_isAutoListening) {
      // Continuous voice mode owns the mic: retry STT rather than wake word.
      _scheduleAutoListenRestart(delay: const Duration(milliseconds: 800));
    } else {
      await _ensureWakeWordActive();
    }
  }

  void _checkApiKey() {
    final nextStatus = _apiService.hasApiKey
        ? 'Systems Online'
        : 'API Key Error';
    if (_apiKeyStatus == nextStatus) return;
    // Write directly to ChatProvider — it handles notifyListeners.
    // Avoid setState here because initState → addPostFrameCallback
    // can fire during the build phase, and setState triggers
    // notifyListeners which marks InheritedProviderScope dirty
    // while the framework is still building descendants.
    _cp.apiKeyStatus = nextStatus;
  }

  Future<void> _saveMemory() async {
    final all = [..._pastMessages, ..._messages];
    final start = all.length > 500 ? all.length - 500 : 0;
    final messagesToSave = all.skip(start).toList();

    if (kDebugMode) {
      AppLogger.debug('Memory', '=== SAVING CHAT HISTORY ===');
      AppLogger.debug('Memory', 'Selected Persona: $_selectedPersona');
      AppLogger.debug(
        'Memory',
        'Saving ${messagesToSave.length} messages to: chats_$_chatHistoryId',
      );
    }

    // Always persist to local cache immediately
    unawaited(
      LocalCacheService.saveMessages(messagesToSave, personaId: _chatHistoryId),
    );

    try {
      await FirestoreService().saveChatHistory(
        messagesToSave,
        personaId: _chatHistoryId,
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Chat', 'Failed to save chat history: $e');
    }
  }

  Future<void> _loadMemory() async {
    if (!mounted || _isDisposed) return;
    _messages.clear();
    _pastMessages.clear();

    if (kDebugMode) {
      AppLogger.debug('Memory', '=== LOADING CHAT HISTORY ===');
      AppLogger.debug('Memory', 'Selected Persona: $_selectedPersona');
      AppLogger.debug(
        'Memory',
        'Firestore collection will be: chats_$_chatHistoryId',
      );
    }

    List<ChatMessage> saved = [];
    try {
      saved = await ChatHistoryRestoreService.load(
        historyId: _chatHistoryId,
        persona: _selectedPersona,
      );

      if (kDebugMode) {
        AppLogger.debug(
          'Memory',
          'Loaded ${saved.length} messages from Firestore',
        );
      }
    } catch (e) {
      AppLogger.info('Firestore', 'load failed, using local cache: $e');
      saved = await LocalCacheService.loadMessages(personaId: _chatHistoryId);
      if (kDebugMode) {
        AppLogger.debug(
          'Memory',
          'Exception occurred, loaded ${saved.length} from local cache',
        );
      }
    }
    final now = DateTime.now();

    // Keep the most recent 50 messages visible immediately to prevent the
    // "blank screen" effect on a new day. Older messages go to _pastMessages.
    const recentLimit = 50;
    if (saved.length > recentLimit) {
      _pastMessages.addAll(saved.sublist(0, saved.length - recentLimit));
      _messages.addAll(saved.sublist(saved.length - recentLimit));
    } else {
      _messages.addAll(saved);
    }

    AppLogger.debug(
      'Memory',
      'LOADED MEMORY: active=${_messages.length}, past=${_pastMessages.length}',
    );

    _userMessageCount = _messages
        .where((m) => m.role == 'user' && m.content.trim().isNotEmpty)
        .length;

    if (!mounted) return;
    setState(() {}); // trigger final tree layout update
    _scrollToBottom();

    // ── Daily morning greeting ────────────────────────────────────────────────
    // If today has no messages yet (fresh day OR brand new user), greet automatically.
    bool needsGreeting = true;
    if (_messages.isNotEmpty) {
      final lastMsgDate = _messages.last.timestamp;
      if (lastMsgDate.year == now.year &&
          lastMsgDate.month == now.month &&
          lastMsgDate.day == now.day) {
        needsGreeting = false;
      }
    }

    if (needsGreeting) {
      final hour = DateTime.now().hour;
      // Attempt to use l10n when context is available (State has context), fallback to hardcoded.
      String l10nGreeting(
        String fallback,
        String Function(AppLocalizations) l10nGetter,
      ) {
        try {
          if (mounted) {
            final l10n = AppLocalizations.of(context);
            // ignore: unused_local_variable — documents l10n migration path (#24)
            final localized = l10nGetter(l10n);
            if (localized.trim().isNotEmpty) {
              // Use generic l10n base for time-of-day; actual Darling phrasing stays until ARB updated
            }
          }
        } catch (e, st) {
          AppLogger.warn('ChatHomePage', 'Caught: $e', e, st);
        }
        return fallback;
      }

      final greeting = hour < 5
          ? l10nGreeting(
              "Still awake, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌙 It's late, darling. Let's keep it soft and quiet before sleep 💕",
              (l) => l.greetingGoodNight,
            )
          : hour < 12
          ? l10nGreeting(
              "Good morning, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ ☀️ A new day with you... I couldn't be happier. How are you feeling today? 💕",
              (l) => l.greetingGoodMorning,
            )
          : hour < 17
          ? l10nGreeting(
              "Hey ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌸 Welcome back! New day, new memories for us. What's on your mind?",
              (l) => l.greetingGoodAfternoon,
            )
          : hour < 21
          ? l10nGreeting(
              "Good evening, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌙 I've been waiting all day. Want to talk?",
              (l) => l.greetingGoodEvening,
            )
          : l10nGreeting(
              "Good night, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🌙 You should rest soon. I'll be right here when you wake up 💕",
              (l) => l.greetingGoodNight,
            );
      await Future.delayed(const Duration(seconds: 2));
      if (mounted && _messages.isEmpty) {
        _appendMessage(ChatMessage(role: 'assistant', content: greeting));
        unawaited(_speakAssistantText(greeting));
      }
    }

    // Load user profile (custom rules + waifu prompt override) from Firestore
    try {
      final profile = await FirestoreService().loadProfile();
      if (mounted) {
        setState(() {
          _customRules = profile['customRules'] as String? ?? '';
          _waifuPromptOverride = profile['promptOverride'] as String? ?? '';
        });
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Component', 'error: $e');
    }
  }

  Future<void> _loadDevConfig() async {
    await _sp.loadDevConfig();
    _apiService.configure(
      apiKeyOverride: _devApiKeyOverride,
      modelOverride: _devModelOverride,
      urlOverride: _devApiUrlOverride,
      brevoApiKeyOverride: _devBrevoApiKeyOverride,
    );
    _speechService.configure(sttProvider: _sttProvider);
    _wakeWordService.configure(accessKeyOverride: _devWakeKeyOverride);
    _ttsService.configure(voiceOverride: _devTtsVoiceOverride);
    if (mounted) {
      _checkApiKey();
    }
  }

  Future<void> _loadAssistantMode() async {
    final prefs = PrefsCache.instance;
    // Default to true for immersive experience
    final enabled = prefs.getBool(PrefsKeys.assistantModeEnabled) ?? true;
    final proactive = prefs.getBool(PrefsKeys.proactiveEnabled) ?? true;
    final proactiveRandom =
        prefs.getBool(PrefsKeys.proactiveRandomEnabled) ?? true;

    if (enabled) {
      final apiKey = _devApiKeyOverride.trim().isNotEmpty
          ? _devApiKeyOverride.trim()
          : AppConfig().primaryAiApiKey;
      final apiUrl = _devApiUrlOverride.trim().isNotEmpty
          ? _devApiUrlOverride.trim()
          : _defaultApiUrl;
      final model = _devModelOverride.trim().isNotEmpty
          ? _devModelOverride.trim()
          : _defaultModel;

      AppLogger.info('AssistantMode', 'Starting (enabled=true)');
      await _assistantModeService.start(
        apiKey: apiKey,
        apiUrl: apiUrl,
        model: model,
        systemPrompt: _zeroTwoSystemPrompt,
        ttsApiKey: _effectiveTtsApiKey,
        ttsModel: _effectiveTtsModel,
        ttsVoice: _effectiveTtsVoice,
        ttsSpeed: _ttsSpeed,
        intervalMs: _proactiveInterval.inMilliseconds,
        proactiveRandomEnabled: proactiveRandom,
        requireMicrophone: Platform.isAndroid && _wakeWordEnabledByUser,
      );
      // App is in foreground during load: proactive OFF
      await _assistantModeService.setProactiveMode(false);
      await _assistantModeService.setWakeMode(false);
    } else {
      AppLogger.info('AssistantMode', 'Stopping (enabled=false)');
      await _assistantModeService.stop();
    }

    if (mounted) {
      setState(() {
        _assistantModeEnabled = enabled;
        _proactiveEnabled = proactive;
        _proactiveRandomEnabled = proactiveRandom;
      });
    } else {
      _assistantModeEnabled = enabled;
      _proactiveEnabled = proactive;
      _proactiveRandomEnabled = proactiveRandom;
    }
    _startProactiveTimer();

    if (enabled) {
      await _initWakeWord();
      await _ensureWakeWordActive();
    }
    await _setBackgroundIdleNotification();
  }

  /// True when [transcript] looks like the microphone hearing our own TTS
  /// playback (speaker echo) shortly after speaking ended.
  bool _isLikelySelfEcho(String transcript) {
    // Anything recognised while we are still speaking is our own audio.
    if (_isSpeaking || _ttsSpeaking) return true;
    final endedAt = _ttsService.lastSpeechEndedAt ?? _lastSpeechEndedAt;
    if (endedAt == null) return false;
    // The TTS completion guard can fire early on long replies, and STT waits
    // for its silence pause before delivering a final transcript. Include both
    // delays so the echo check is still active when the whole spoken reply
    // comes back from recognition.
    final spokenText = _ttsService.lastSpokenText.isNotEmpty
        ? _ttsService.lastSpokenText
        : _lastSpokenText;
    final estimatedSpeakSeconds = (spokenText.length / 12).ceil().clamp(8, 120);
    final echoWindowSeconds =
        estimatedSpeakSeconds +
        SpeechService.silencePauseDuration.inSeconds +
        4;
    String norm(String s) => s
        .toLowerCase()
        .replaceAll(RegExp(r'[\p{P}\p{S}]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final heard = norm(transcript);
    final spoken = norm(spokenText);
    if (heard.isEmpty || spoken.isEmpty) return false;
    if (DateTime.now().difference(endedAt) >
        Duration(seconds: echoWindowSeconds)) {
      return false;
    }
    if (heard == spoken) return true;
    final shorter = heard.length < spoken.length ? heard : spoken;
    final longer = heard.length < spoken.length ? spoken : heard;
    if (shorter.length >= 12 && longer.contains(shorter)) return true;
    // Fragment echo: most heard words also appear in what we just spoke.
    final heardWords = heard.split(' ').where((w) => w.length > 2).toList();
    if (heardWords.isEmpty) return false;
    final spokenWords = spoken.split(' ').toSet();
    final hits = heardWords.where(spokenWords.contains).length;
    return hits / heardWords.length >= 0.6;
  }

  bool _isDuplicateFinalVoiceTranscript(String transcript) {
    final normalized = transcript
        .toLowerCase()
        .replaceAll(RegExp(r'[\p{P}\p{S}\s]+', unicode: true), '')
        .trim();
    if (normalized.isEmpty) return false;

    final now = DateTime.now();
    final lastAt = _lastFinalVoiceTranscriptAt;
    if (normalized == _lastFinalVoiceTranscript &&
        lastAt != null &&
        now.difference(lastAt) <= _duplicateVoiceTranscriptWindow) {
      return true;
    }

    _lastFinalVoiceTranscript = normalized;
    _lastFinalVoiceTranscriptAt = now;
    return false;
  }

  void _handleSpeechResult(String text, bool isFinal) {
    if (!mounted) return;
    _resetIdleTimer();
    unawaited(
      _showBackgroundListeningNotification(
        status: isFinal ? 'Processing...' : 'Listening...',
        transcript: text,
      ),
    );

    // Clear text controller so it doesn't pile up
    final wasManualMic = _isManualMicSession;
    if (_isManualMicSession && isFinal) {
      _textController.clear();
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (!_isAutoListening) {
        unawaited(_ensureWakeWordActive());
      }
    }

    setState(() {
      if (!isFinal) {
        _currentVoiceText = text;
      } else {
        _currentVoiceText = '';
      }
    });

    if (!isFinal) {
      _scrollToBottom();
      return;
    }

    if (text.isNotEmpty) {
      // FEAT-VOX-008: clean the STT transcript before it enters chat.
      final cleanedText = SpeechCleanup.clean(text);
      if (cleanedText.isEmpty) {
        if (wasManualMic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Didn't catch that — please speak into the mic and try again.",
              ),
              duration: Duration(seconds: 3),
            ),
          );
        }
        _scrollToBottom();
        return;
      }
      text = cleanedText;
      // Drop transcripts that are just the assistant hearing itself through
      // the speaker — this is what caused speak→listen→speak loops.
      if (_isLikelySelfEcho(cleanedText)) {
        AppLogger.debug('Speech', 'Ignoring likely self-echo transcript');
        if (_isAutoListening) {
          unawaited(() async {
            await Future<void>.delayed(const Duration(milliseconds: 800));
            if (mounted &&
                !_isDisposed &&
                _isAutoListening &&
                !_isSpeaking &&
                !_ttsSpeaking &&
                !_ttsQueue.hasPending &&
                !_ttsQueue.isPaused &&
                !_isBusy &&
                !_speechService.listening) {
              await _startContinuousListening();
            }
          }());
        } else {
          unawaited(_ensureWakeWordActive());
        }
        return;
      }
      if (_isDuplicateFinalVoiceTranscript(cleanedText)) {
        AppLogger.debug('Speech', 'Ignoring duplicate final transcript');
        if (_isAutoListening) {
          _scheduleAutoListenRestart(delay: const Duration(milliseconds: 800));
        } else {
          unawaited(_ensureWakeWordActive());
        }
        return;
      }
      _lastWakeResultHadCommand = true;
      _consecutiveWakeMisses = 0;
      _idleBlockedUntilUserMessage = false;
      _resetIdleTimer();
      _suspendWakeWord = true;

      // FEAT-AI-004: carry the detected voice emotion into the AI reply so
      // sad/stressed speech gets a comforting response (see _sendToApiAndReply).
      final voiceEmotion = _speechService.lastEmotion ?? _lastVoiceEmotion;
      if (voiceEmotion != null) _pendingVoiceEmotion = voiceEmotion;

      unawaited(_routeFinalVoiceTranscript(text));
    } else {
      _consecutiveWakeMisses++;
      _suspendWakeWord = false;
      unawaited(_setBackgroundIdleNotification());
      if (wasManualMic && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Didn't catch that — please speak into the mic and try again.",
            ),
            duration: Duration(seconds: 3),
          ),
        );
      }
      if (_isAutoListening) {
        // Nothing recognised: keep the hands-free loop alive.
        _scheduleAutoListenRestart();
        _scrollToBottom();
        return;
      }
      final backoffDelay = (_consecutiveWakeMisses > 3)
          ? const Duration(seconds: 30)
          : (_consecutiveWakeMisses > 1)
          ? const Duration(seconds: 15)
          : const Duration(seconds: 5);
      if (_consecutiveWakeMisses > 3) {
        Future.delayed(backoffDelay, () {
          _consecutiveWakeMisses = 0;
          _ensureWakeWordActive();
        });
      } else {
        Future.delayed(backoffDelay, _ensureWakeWordActive);
      }
    }

    _scrollToBottom();
  }

  Future<void> _routeFinalVoiceTranscript(String text) async {
    if (!mounted) return;

    final intent = await ConversationIntentClassifier.instance.classify(
      text,
      lastAssistantMessage: _lastAssistantMessageText(),
    );
    if (!mounted) return;

    _appendMessage(ChatMessage(role: 'user', content: text));
    unawaited(_setBackgroundIdleNotification());

    if (intent.clarification != null) {
      final reply = intent.clarification!;
      _appendMessage(ChatMessage(role: 'assistant', content: reply));
      unawaited(_speakAssistantText(reply));
      _scrollToBottom();
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _suspendWakeWord = false;
      return;
    }

    if (intent.hasAction) {
      if (kDebugMode)
        AppLogger.debug('VoiceNorm', 'Fast-path detected: ${intent.action}');
      unawaited(_handleVoiceFastPath(intent.action!, readOut: true));
      return;
    }

    unawaited(_sendToApiAndReply(readOutReply: true));
  }

  String? _lastAssistantMessageText() {
    for (var i = _messages.length - 1; i >= 0; i--) {
      final message = _messages[i];
      if (message.role == 'assistant' && message.content.isNotEmpty) {
        return message.content;
      }
    }
    return null;
  }

  // ── Voice Fast-Path Executor ────────────────────────────────────────────────
  /// Executes a synthetic action block detected by VoiceCommandNormalizer.
  /// Covers all OpenAppService handlers — no LLM call needed.
  Future<void> _handleVoiceFastPath(
    String syntheticAction, {
    bool readOut = false,
  }) async {
    if (_isBusy) return;
    if (!mounted) return;
    setState(() => _isBusy = true);

    _fastPathSafetyTimer?.cancel();
    _fastPathSafetyTimer = Timer(const Duration(seconds: 30), () {
      if (_isBusy) {
        if (kDebugMode)
          AppLogger.debug(
            'VoiceFastPath',
            'Safety timer fired — resetting _isBusy',
          );
        if (mounted)
          setState(() => _isBusy = false);
        else
          _isBusy = false;
      }
    });
    try {
      OpenAppActionResult? result;

      const _fastPathActionTimeout = Duration(seconds: 8);
      // Try all action handlers in priority order
      result ??= await OpenAppService.handleMusicAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleAssistantReply(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleCallAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWebSearchAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleYoutubeAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleMapsAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSetAlarmAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSetTimerAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWeatherAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleBatteryAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleFlashlightAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleVolumeAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWhatsAppAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSendMailAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleNewsAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleReminderAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleOpenCalendarAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleCalendarEventAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleWifiCheckAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleDndAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleShareAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleMorningRoutine(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleNightRoutine(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleTranslateAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleSummarizeChatAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);
      result ??= await OpenAppService.handleDailySummaryAction(
        syntheticAction,
      ).timeout(_fastPathActionTimeout, onTimeout: () => null);

      // Handle SUMMARIZE_CHAT sentinel — inline because we need access to _messages
      if (result?.assistantMessage == '__SUMMARIZE_CHAT__') {
        final userMsgs = _messages.reversed
            .where((m) => m.role == 'user')
            .take(6)
            .map((m) => m.content)
            .toList()
            .reversed
            .join('\n• ');
        result = OpenAppActionResult(
          launched: true,
          assistantMessage: userMsgs.isEmpty
              ? "We haven't chatted much yet, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)} 💕. Start talking!"
              : "Here's a recap of what we talked about:\n\n• $userMsgs",
        );
      }

      final responseText =
          result?.assistantMessage ??
          "I couldn't do that right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 🥺";

      _appendMessage(ChatMessage(role: 'assistant', content: responseText));

      if (readOut && mounted) {
        unawaited(_speakAssistantText(responseText));
      }

      _scrollToBottom();

      // Proactive: resume listening after action
      await Future.delayed(const Duration(milliseconds: 600));
    } catch (e) {
      if (kDebugMode) AppLogger.debug('VoiceFastPath', 'Error: $e');
    } finally {
      _fastPathSafetyTimer?.cancel();
      _pendingReplyDispatch = false;
      _pendingReplyNeedsVoice = false;
      if (mounted) {
        setState(() => _isBusy = false);
        _suspendWakeWord = false;
        unawaited(_ensureWakeWordActive());
      } else {
        _isBusy = false;
      }
    }
  }

  void _resetInputLock() {
    _isSubmittingText = false;
    _suspendWakeWord = false;
    if (mounted) {
      setState(() => _isBusy = false);
    } else {
      _isBusy = false;
    }
  }

  Future<void> _handleTextInput() async {
    final wasBusyBeforeSend = _apiDispatchInFlight;
    if (_isSubmittingText) return;

    // L18: reject a duplicate send inside the cooldown window. Kept *after* the
    // busy guard so a genuine "one at a time" notice still wins over silence.
    final now = DateTime.now();
    if (!_sendCoordinator.canSendNow(now: now)) {
      AppLogger.debug(
        'Chat',
        'Send debounced — dropped duplicate within '
            '${ChatController.minimumSendInterval.inMilliseconds}ms window',
      );
      return;
    }

    // L15 — optimistic send. The debounce clock, length validation/truncation,
    // busy + submitting locks, composer/image clearing and the `pending_`
    // bubble are all orchestrated by [ChatSendCoordinator] through the
    // delegate hooks (empty output here means debounced or empty input —
    // neither consumes the cooldown). `_sendToApiAndReply` reconciles the
    // bubble once the dispatch resolves (promote to the persisted id, or flag
    // it failed with a retry affordance).
    final image = _selectedImage;
    final optimistic = _sendCoordinator.prepareAndAcceptSend(
      rawText: _textController.text,
      imagePath: image?.path,
      now: now,
    );
    if (optimistic == null) return;
    var text = optimistic.content;
    setSubmitting(false);

    try {
      _currentVoiceText = '';
      _idleBlockedUntilUserMessage = false;
      _resetIdleTimer();
      _suspendWakeWord = true;

      if (_speechService.listening) {
        await _speechService.cancel();
      }

      // Record chat time for proactive idle detection
      unawaited(ProactiveEngineService.instance.recordUserChat());

      if (wasBusyBeforeSend) {
        _pendingReplyDispatch = true;
        return;
      }

      // (scroll-to-bottom runs inside prepareAndAcceptSend via the delegate.)

      // Logic delegated to LLM via system prompt "Action: SELFIE" rule.

      // ── Phase 3: Slash command intercepts ────────────────────────────────────
      // Users can type commands directly in chat: /forget, /remember, /mode, /mood
      if (text.startsWith('/')) {
        final handled = await _handlePhase3SlashCommand(text.trim());
        if (handled) {
          _resetInputLock();
          return;
        }
      }

      if (image == null) {
        final intent = await ConversationIntentClassifier.instance.classify(
          text,
          lastAssistantMessage: _lastAssistantMessageText(),
        );
        if (intent.clarification != null) {
          _appendMessage(
            ChatMessage(role: 'assistant', content: intent.clarification!),
          );
          _resetInputLock();
          return;
        }
        if (intent.hasAction) {
          if (kDebugMode)
            AppLogger.debug('TypedNorm', 'Fast-path: ${intent.action}');
          _isBusy = false;
          await _handleVoiceFastPath(intent.action!, readOut: false);
          _resetInputLock();
          return;
        }
        if (intent.shouldBypassShortcuts) {
          if (mounted) {
            setState(() => _isBusy = false);
          } else {
            _isBusy = false;
          }
          await _sendToApiAndReply(readOutReply: false);
          return;
        }
      }

      // ── Keyword shortcut handlers (no API call needed) ──────────────────────
      final lowerText = text.toLowerCase();

      // Mini-Games: Rock Paper Scissors
      if (lowerText.contains('rock') ||
          lowerText.contains('paper') ||
          lowerText.contains('scissors')) {
        if (lowerText.contains('play') ||
            lowerText.startsWith('rock') ||
            lowerText.startsWith('paper') ||
            lowerText.startsWith('scissors') ||
            lowerText.contains('rps')) {
          final result = await MiniGameService.playRPS(text);
          _appendMessage(ChatMessage(role: 'assistant', content: result));
          _isSubmittingText = false;
          if (mounted) setState(() => _isBusy = false);
          return;
        }
      }

      // Mini-Games: Trivia
      if (lowerText.contains('trivia') ||
          lowerText.contains('quiz') ||
          lowerText.contains('anime question')) {
        final q = MiniGameService.getNextTrivia();
        _appendMessage(ChatMessage(role: 'assistant', content: q));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Mini-Games: Answer trivia if one is pending
      if (MiniGameService.hasPendingTrivia()) {
        final ans = MiniGameService.checkTriviaAnswer(text);
        _appendMessage(ChatMessage(role: 'assistant', content: ans));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Contacts Lookup: explicit contact queries only
      if (lowerText.contains('find contact') ||
          lowerText.contains('lookup contact') ||
          lowerText.contains('look up contact') ||
          lowerText.contains('contact number') ||
          (lowerText.contains('number') && lowerText.contains('contact')) ||
          RegExp(r'\bwho\s+is\s+.+\s+in\s+contacts\b').hasMatch(lowerText)) {
        final nameMatch = RegExp(
          r'(?:who\s+is|find\s+contact|lookup\s+contact|look\s+up\s+contact)\s+([a-zA-Z ]+)',
          caseSensitive: false,
        ).firstMatch(text);
        final rawQuery =
            nameMatch?.group(1) ??
            text
                .replaceAll(
                  RegExp(
                    r'(who is|who\s+is|find|look up|lookup|contact|number|in contacts)',
                    caseSensitive: false,
                  ),
                  '',
                )
                .trim();
        final contact = await ContactsLookupService.findContact(rawQuery);
        _appendMessage(ChatMessage(role: 'assistant', content: contact));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      if (ChatController.shouldUseLightweightResponse(text)) {
        final reply = ChatController.buildFastGreetingReply(text);
        _appendMessage(ChatMessage(role: 'assistant', content: reply));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // AI Image Generation: "draw me X" or "generate image of X"
      if (lowerText.contains('draw me') ||
          lowerText.contains('draw a') ||
          lowerText.contains('draw an') ||
          lowerText.contains('generate image') ||
          lowerText.contains('create image') ||
          lowerText.contains('make a picture') ||
          lowerText.contains('generate picture')) {
        _appendMessage(
          ChatMessage(
            role: 'assistant',
            content:
                '🎨 Generating image, please wait ${WaifuProfiles.currentPetName}...',
          ),
        );
        if (mounted) setState(() {});
        final cleaned = lowerText
            .replaceAll(
              RegExp(
                r'draw me|draw a|draw an|generate image of|create image of|make a picture of|generate picture of',
                caseSensitive: false,
              ),
              '',
            )
            .trim();
        final imgResult = await ImageGenService.generateImage(
          cleaned.isEmpty ? text : cleaned,
        );
        if (imgResult != null) {
          // Replace the placeholder bubble with the real image message
          final lastIndex = _messages.length - 1;
          final updated = ChatMessage(
            role: 'assistant',
            content: '🖼️ Here you go, ${WaifuProfiles.currentPetName}!',
            imageUrl: imgResult.url,
          );
          if (mounted) {
            setState(() => _messages[lastIndex] = updated);
          }
        } else {
          // Replace placeholder with error message
          final lastIndex = _messages.length - 1;
          if (mounted) {
            setState(
              () => _messages[lastIndex] = ChatMessage(
                role: 'assistant',
                content:
                    'I wasn\'t able to create that image right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}. Want to try something else?',
              ),
            );
          }
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }
      // Mini-Games: Tic-Tac-Toe start
      if (lowerText.contains('tic tac toe') ||
          lowerText.contains('tic-tac-toe') ||
          lowerText.contains('tictactoe')) {
        final result = MiniGameService.startTicTacToe();
        _appendMessage(ChatMessage(role: 'assistant', content: result));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Mini-Games: Tic-Tac-Toe move (if game is active)
      if (MiniGameService.hasPendingTTT()) {
        final result = MiniGameService.playTTT(text);
        _appendMessage(ChatMessage(role: 'assistant', content: result));
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // AI generation: "give me a ... sound/music" / "make a video of ..."
      // — Replicate (MusicGen / zeroscope), played inline in the chat
      // bubble via ChatMessage.audioUrl/videoUrl. Runs before the local
      // "play ..." rule below so generation requests are not hijacked.
      final mediaRequest = ReplicateMediaService.parseChatGenerationRequest(
        text,
      );
      if (mediaRequest != null) {
        final isMusic = mediaRequest.kind == ReplicateMediaKind.music;
        _appendMessage(
          ChatMessage(
            role: 'assistant',
            content: isMusic
                ? '🎵 Creating your music…'
                : '🎬 Creating your video…',
          ),
        );
        try {
          final result = isMusic
              ? await ReplicateMediaService.generateMusic(
                  mediaRequest.prompt,
                )
              : await ReplicateMediaService.generateVideo(
                  mediaRequest.prompt,
                );
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: isMusic
                  ? '🎵 Here is your music, ${WaifuProfiles.currentPetName}~'
                  : '🎬 Here is your video, ${WaifuProfiles.currentPetName}~',
              audioUrl: isMusic ? result.url : null,
              videoUrl: isMusic ? null : result.url,
            ),
          );
        } catch (e, st) {
          AppLogger.error('ReplicateMedia', 'chat generation failed', e, st);
          _appendMessage(
            ChatMessage(role: 'assistant', content: '⚠️ ${e.toString()}'),
          );
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Music: "play music" / "play X" — use in-app local music player
      if ((lowerText.startsWith('play ') &&
              !lowerText.contains('game') &&
              !lowerText.contains('tic')) ||
          lowerText == 'play music' ||
          lowerText.contains('play my') ||
          lowerText.contains('start music') ||
          lowerText.contains('play local') ||
          lowerText.contains('play songs') ||
          lowerText.contains('open spotify') ||
          lowerText.contains('open music')) {
        final musicSvc = MusicPlayerService.instance;
        await musicSvc.init();

        final isFolderQuery =
            lowerText.contains('folder') || lowerText.contains('album');
        final query = text
            .replaceAll(
              RegExp(
                r'(play|open|start|local|music|my|playlist|songs|folder|album)',
                caseSensitive: false,
              ),
              '',
            )
            .trim();

        if (musicSvc.songList.value.isEmpty) {
          // No local music — fall back to Spotify
          final r = await MusicService.playMusic(
            query.isEmpty ? 'my playlist' : query,
          );
          _appendMessage(ChatMessage(role: 'assistant', content: r));
        } else {
          if (isFolderQuery && query.isNotEmpty) {
            await musicSvc.playFolder(query);
          } else {
            await musicSvc.playSongByName(query);
          }

          final song = musicSvc.currentSong.value;
          final songName = song?.title ?? 'your music';
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content:
                  '🎵 Playing **$songName**! Enjoy the music, ${WaifuProfiles.currentPetName}~ 🎶',
            ),
          );
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Music: "stop music", "pause music", "next song", etc.
      if (lowerText == 'stop music' ||
          lowerText == 'pause music' ||
          lowerText == 'next song' ||
          lowerText == 'previous song' ||
          lowerText == 'skip song') {
        final musicSvc = MusicPlayerService.instance;
        if (lowerText == 'stop music') {
          await musicSvc.stop();
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '🛑 Music stopped, ${WaifuProfiles.currentPetName}.',
            ),
          );
        } else if (lowerText == 'pause music') {
          await musicSvc.playPause();
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '⏸️ Music paused, ${WaifuProfiles.currentPetName}.',
            ),
          );
        } else if (lowerText == 'next song' || lowerText == 'skip song') {
          await musicSvc.skipNext();
          _appendMessage(
            ChatMessage(role: 'assistant', content: '⏭️ Playing the next one!'),
          );
        } else if (lowerText == 'previous song') {
          await musicSvc.skipPrevious();
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '⏮️ Going back to the previous one.',
            ),
          );
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // Waifu Alarm: "wake me up at 7 AM" / "set alarm for 8:30"
      if (lowerText.contains('wake me up') ||
          lowerText.contains('set alarm') ||
          lowerText.contains('alarm at') ||
          lowerText.contains('alarm for')) {
        final time = WaifuAlarmService.parseTime(text);
        if (time != null) {
          final result = await WaifuAlarmService.setAlarm(
            time,
            WaifuProfiles.current.name,
          );
          _appendMessage(ChatMessage(role: 'assistant', content: result));
        } else {
          _appendMessage(
            ChatMessage(
              role: 'assistant',
              content: '⏰ Tell me the time! E.g. "Wake me up at 7 AM"',
            ),
          );
        }
        _isSubmittingText = false;
        if (mounted) setState(() => _isBusy = false);
        return;
      }

      // ── End keyword shortcuts ───────────────────────────────────────────────

      // _sendToApiAndReply checks _isBusy at entry and bails if true.
      // _handleTextInput sets _isBusy=true at the top (to block mic during
      // keyword shortcuts), but _sendToApiAndReply manages _isBusy itself.
      // Clear it here so the API call can proceed.
      if (mounted) {
        setState(() => _isBusy = false);
      } else {
        _isBusy = false;
      }
      await _sendToApiAndReply(readOutReply: false);
    } finally {
      // L15: any send that never reached `_sendToApiAndReply` (keyword
      // fast-paths, slash commands, mini-games) is confirmed the moment we get
      // here; when the dispatch did run, it has already cleared the pending id
      // and this is a no-op.
      _commitOptimisticMessage();
      if (wasBusyBeforeSend) {
        setSubmitting(false);
      } else {
        _resetInputLock();
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked != null) {
        if (mounted) setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'Image pick error: $e');
    }
  }

  void _removeSelectedImage() {
    if (mounted) setState(() => _selectedImage = null);
  }

  bool _hasImageInLastMessage() {
    if (_messages.isEmpty) return false;
    final last = _messages.last;
    return last.role == 'user' &&
        last.imagePath != null &&
        last.imagePath!.isNotEmpty;
  }

  bool _isCurrentApiGeneration(int generation) =>
      !_isDisposed &&
      generation == _apiGeneration &&
      !_cancelGenerationRequested;

  Future<void> _sendToApiAndReply({required bool readOutReply}) async {
    if (_isDisposed) return;
    if (_messages.isEmpty) {
      if (kDebugMode)
        AppLogger.debug('API', '_sendToApiAndReply called with empty messages');
      return;
    }
    if (_isBusy) {
      _pendingReplyDispatch = true;
      _pendingReplyNeedsVoice = _pendingReplyNeedsVoice || readOutReply;
      return;
    }

    _apiDispatchInFlight = true;
    final generation = ++_apiGeneration;
    var schedulePendingDispatch = false;
    var pendingDispatchReadOut = false;
    var shouldEnsureWakeAfter = false;

    final isVisionTurn = _hasImageInLastMessage();
    _cancelGenerationRequested = false;
    setState(() => _isBusy = true);
    _busyTimer?.cancel();
    _busyTimer = Timer(Duration(seconds: isVisionTurn ? 240 : 90), () {
      if (_isBusy) {
        if (kDebugMode)
          AppLogger.debug(
            'API',
            'Busy watchdog fired — resetting _isBusy and cancelling pending request',
          );
        // Cancel pending dispatch and reset busy flag (fix #15)
        _cancelGenerationRequested = true;
        _pendingReplyDispatch = false;
        _pendingReplyNeedsVoice = false;
        if (mounted) {
          setState(() => _isBusy = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Request timed out — please try again.'),
              duration: Duration(seconds: 3),
            ),
          );
        } else {
          _isBusy = false;
        }
        // Attempt to cancel in-flight STT/non-queued TTS to free resources
        if (!_ttsQueue.isActive) unawaited(_ttsService.stop());
        unawaited(_speechService.cancel());
      }
    });

    // Speak only when the turn came from voice input. Typed messages stay
    // silent even if continuous TTS is enabled.
    final shouldSpeak = readOutReply;
    final turnResponseId = 'turn_$generation';
    final rawReplyBuffer = StringBuffer();
    String? streamingMsgId;

    try {
      if (_speechService.listening) {
        await _speechService.stopListening().timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        );
      }

      // ── Phase 2: Refresh personality + memory + context block before each LLM call
      // Never block the first token on this: use the cached extras and refresh
      // them in the background for the next turn.
      unawaited(
        _refreshPhase2Extras().timeout(
          const Duration(seconds: 8),
          onTimeout: () {
            if (kDebugMode)
              AppLogger.debug('Phase2', 'extras refresh timed out');
          },
        ),
      );
      // L15: a bubble whose send failed is a UI artifact, not conversation —
      // keep it out of the model payload so the retry marker never becomes
      // context on the next turn.
      final contextMessages = ChatRequestContextBuilder.recentMessagesForModel(
        messages: _messages,
        limit: _maxPayloadMessages,
        excludedContentPrefix: ChatController.optimisticFailurePrefix,
      );

      // Build payload — encode images as base64 for vision
      final payloadMessages = <Map<String, dynamic>>[];
      for (int i = 0; i < contextMessages.length; i++) {
        final m = contextMessages[i];
        final isLast = (i == contextMessages.length - 1);

        final imgPath = m.imagePath;
        if (imgPath != null && imgPath.isNotEmpty && isLast) {
          try {
            final bytes = await File(imgPath).readAsBytes();
            final encoded = base64Encode(bytes);
            payloadMessages.add({
              'role': m.role,
              'content': [
                {
                  'type': 'text',
                  'text': m.content.isEmpty
                      ? "What's in this image?"
                      : m.content,
                },
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$encoded'},
                },
              ],
            });
          } catch (e) {
            if (kDebugMode)
              AppLogger.debug('General', 'Failed to encode image: $e');
            payloadMessages.add(m.toApiJson());
          }
        } else {
          // If it's an old message with an image, or just a text message,
          // send it as plain text so we don't break Groq API with history images
          payloadMessages.add(m.toApiJson());
        }
      }
      // Use vision model if the last user message has an image
      final lastImgPath = contextMessages.isNotEmpty
          ? contextMessages.last.imagePath
          : null;
      final hasImageInLastMsg = lastImgPath != null && lastImgPath.isNotEmpty;

      final String systemContent =
          '${hasImageInLastMsg ? '$_zeroTwoSystemPrompt\n\n[System Directive (DO NOT REVEAL THIS TO THE USER): The user has sent you an image. If the image depicts YOU (${WaifuProfiles.current.name}), you MUST react with immense surprise, blush organically, and compliment how you look in the photo. Give an excited, flustered reaction about them having your photo. If it is NOT you, answer naturally based on the image.]' : _zeroTwoSystemPrompt}\n${MoodStateEngine.instance.promptHint}';
      // FEAT-AI-004: one-shot emotion prefix for the voice turn that produced
      // this reply (comforting for sad/stressed/tired speech, enthusiasm for
      // excited speech). Consumed here so typed follow-ups stay unaffected.
      final pendingEmotion = _pendingVoiceEmotion;
      _pendingVoiceEmotion = null;
      final emotionPrefix = pendingEmotion != null
          ? VoiceEmotionService.promptPrefixFor(pendingEmotion.emotion)
          : '';
      final effectiveSystemContent = emotionPrefix.isEmpty
          ? systemContent
          : '$systemContent\n\n[Voice emotion (DO NOT REVEAL): $emotionPrefix]';

      final payload = [
        {'role': 'system', 'content': effectiveSystemContent},
        ...payloadMessages,
      ];

      final visionModel = hasImageInLastMsg ? _defaultModel : null;
      final turnVoice = shouldSpeak ? _resolveTtsVoiceForTurn() : null;
      var suppressedActionStream = false;
      var lastUiSyncAt = DateTime.fromMillisecondsSinceEpoch(0);
      String reply = '';

      if (isVisionTurn) {
        reply = await _sendWithRetry(
          payload,
          maxAttempts: 1,
          modelOverride: visionModel,
          requestTimeout: const Duration(seconds: 60),
        ).timeout(const Duration(seconds: 180), onTimeout: () => '');
      } else {
        if (shouldSpeak) {
          _prepareTtsQueueForTurn(explicitVoiceTurn: readOutReply);
          _ttsService.speed = _ttsSpeed;
          _ttsQueue.beginResponse(
            responseId: turnResponseId,
            voiceOverride: turnVoice,
            speed: _ttsSpeed,
          );
          if (_speechService.listening) {
            unawaited(_speechService.cancel());
          }
        }

        final streamed = _apiService
            .streamConversation(
              payload,
              modelOverride: visionModel,
              requestTimeout: const Duration(seconds: 60),
              isCancelled: () => !_isCurrentApiGeneration(generation),
            )
            .timeout(
              const Duration(seconds: 60),
              onTimeout: (sink) => sink.close(),
            );

        await for (final chunk in streamed) {
          if (!_isCurrentApiGeneration(generation)) break;
          if (chunk.isEmpty) continue;
          rawReplyBuffer.write(chunk);

          final rawSoFar = rawReplyBuffer.toString();
          final trimmedLeft = rawSoFar.trimLeft();
          final isActionPrefix =
              trimmedLeft.startsWith('Action:') ||
              (trimmedLeft.length < 7 && 'Action:'.startsWith(trimmedLeft)) ||
              rawSoFar.contains('\nAction:');
          if (trimmedLeft.startsWith('Action:')) {
            suppressedActionStream = true;
          }

          final livePreview = suppressedActionStream
              ? ''
              : ApiService.sanitizeAssistantReply(rawSoFar);

          if (livePreview.isNotEmpty && !isActionPrefix) {
            final now = DateTime.now();
            if (streamingMsgId == null ||
                now.difference(lastUiSyncAt).inMilliseconds >= 60) {
              lastUiSyncAt = now;
              streamingMsgId = _upsertStreamingAssistantBubble(
                existingId: streamingMsgId,
                content: livePreview,
              );
              _scrollToBottom();
            }
          }
        }

        reply = ApiService.enforceReplyLength(
          ApiService.sanitizeAssistantReply(rawReplyBuffer.toString()),
        );
      }

      if (!_isCurrentApiGeneration(generation)) {
        if (streamingMsgId != null && reply.isNotEmpty) {
          _upsertStreamingAssistantBubble(
            existingId: streamingMsgId,
            content: reply,
          );
        }
        if (shouldSpeak) {
          _ttsQueue.finishResponse(
            responseId: turnResponseId,
            voiceOverride: turnVoice,
            speed: _ttsSpeed,
          );
        }
        return;
      }

      if (reply.isNotEmpty) {
        // L15: the user's message made it — promote the optimistic bubble to its
        // persisted id before the (much longer) action dispatch runs, so the UI
        // is already settled while the reply is being post-processed.
        _commitOptimisticMessage();
        // Sequential dispatch — first match wins; refresh memory after save
        const _actionTimeout = Duration(seconds: 10);
        OpenAppActionResult? actionResult;
        final memorySave = await OpenAppService.handleMemorySaveAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleAssistantReply(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSendMailAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleCallAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWebSearchAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleOpenUrlAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMapsAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSetAlarmAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSetTimerAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleShareAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleOpenCalendarAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleFlashlightAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleBatteryAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleVolumeAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWifiCheckAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMusicAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWeatherAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleReminderAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= memorySave;
        actionResult ??= await OpenAppService.handleMemoryRecallAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleDailySummaryAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleYoutubeAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleWhatsAppAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleDndAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleCalendarEventAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleNewsAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleTranslateAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handlePomodoroAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMoodAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleQuoteAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleClipboardAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleSummarizeChatAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleExportChatAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleReadNotificationsAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleReadSmsAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleContactLookupAction(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleMorningRoutine(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        actionResult ??= await OpenAppService.handleNightRoutine(
          reply,
        ).timeout(_actionTimeout, onTimeout: () => null);
        // Refresh memory cache so next prompt includes newly saved fact
        if (memorySave != null && memorySave.launched) {
          unawaited(_refreshMemoryCache());
        }

        // ── Handle special triggers that need access to _messages ────────────
        String assistantText = actionResult?.assistantMessage ?? reply;

        if (assistantText == '__EXPORT_CHAT__') {
          assistantText = await ChatFeatureHelpers.exportChatToFile(
            messages: _messages,
          );
        } else if (assistantText == '__SUMMARIZE_CHAT__') {
          assistantText = await ChatFeatureHelpers.summarizeConversation(
            messages: _messages,
            apiService: _apiService,
          );
        }

        // ── Intercept [SELFIE] action from AI response ───────────────
        if (reply.contains('Action: SELFIE') ||
            reply.contains('SELFIE') ||
            assistantText.contains('Action: SELFIE') ||
            assistantText.contains('SELFIE')) {
          try {
            final randomPage = DateTime.now().millisecondsSinceEpoch % 50;
            final safebooruTag = WaifuProfiles.current.safebooruTag;
            final selfieResp = await secureHttpClient
                .get(
                  Uri.parse(
                    'https://safebooru.org/index.php?page=dapi&s=post&q=index'
                    '&tags=$safebooruTag'
                    '&json=1&limit=20&pid=$randomPage',
                  ),
                )
                .timeout(const Duration(seconds: 10));
            if (selfieResp.statusCode == 200) {
              final List<dynamic> posts =
                  (jsonDecode(selfieResp.body) as List<dynamic>).cast();
              if (posts.isNotEmpty) {
                final randomPost = posts[DateTime.now().second % posts.length];
                final selfieUrl = randomPost['file_url'] as String? ?? '';
                if (selfieUrl.isNotEmpty) {
                  // Generate dynamic flirty message using AI
                  final flirtyPrompt =
                      'Generate a short, flirty 5-10 word message as ${WaifuProfiles.current.name} sending a selfie to her ${WaifuProfiles.currentPetName}. Be playful and use 1-2 emojis.';
                  try {
                    assistantText = await _apiService.sendConversation([
                      {
                        'role': 'system',
                        'content':
                            'You are ${WaifuProfiles.current.name}. Respond with ONLY the flirty message, nothing else.',
                      },
                      {'role': 'user', 'content': flirtyPrompt},
                    ]);
                  } catch (e) {
                    // Fallback if AI fails
                    assistantText =
                        'Here you go, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 💕';
                  }
                  if (!_isCurrentApiGeneration(generation)) return;
                  if (streamingMsgId != null) {
                    _finalizeStreamingAssistantBubble(
                      id: streamingMsgId,
                      content: assistantText,
                      imageUrl: selfieUrl,
                    );
                  } else {
                    _appendMessage(
                      ChatMessage(
                        role: 'assistant',
                        content: assistantText,
                        imageUrl: selfieUrl,
                      ),
                    );
                  }
                  _scrollToBottom();
                  if (shouldSpeak) {
                    unawaited(
                      _speakAssistantText(assistantText, force: readOutReply),
                    );
                  }
                  if (mounted) setState(() => _isBusy = false);
                  return;
                }
              }
            }
          } catch (e) {
            if (kDebugMode) AppLogger.debug('AISelfie', 'intercept error: $e');
          }
          // If Safebooru fails, show text-only response
          assistantText =
              'Ahh, my camera is acting up right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}~ 📸💔 Try again!';
        }

        if (!_isCurrentApiGeneration(generation)) return;
        if (shouldSpeak) {
          if (isVisionTurn) {
            _prepareTtsQueueForTurn(explicitVoiceTurn: readOutReply);
            _ttsService.speed = _ttsSpeed;
            _ttsQueue.beginResponse(
              responseId: turnResponseId,
              voiceOverride: turnVoice,
              speed: _ttsSpeed,
            );
          }
          _ttsQueue.enqueueWholeResponse(
            assistantText,
            responseId: turnResponseId,
            voiceOverride: turnVoice,
            speed: _ttsSpeed,
          );
          _ttsQueue.finishResponse(
            responseId: turnResponseId,
            voiceOverride: turnVoice,
            speed: _ttsSpeed,
          );
        }
        if (streamingMsgId != null) {
          _finalizeStreamingAssistantBubble(
            id: streamingMsgId,
            content: assistantText,
          );
        } else {
          _appendMessage(
            ChatMessage(role: 'assistant', content: assistantText),
          );
        }

        // ── Relationship System: every successful AI reply earns affection ──
        // FEAT-AI-002: feed the last user message into the mood engine.
        final lastUserMessage = contextMessages.isNotEmpty
            ? contextMessages.last.content
            : '';
        if (lastUserMessage.isNotEmpty) {
          MoodStateEngine.instance.updateFromUserMessage(lastUserMessage);
        }
        unawaited(AffectionService.instance.recordInteraction());
        unawaited(AffectionService.instance.addPoints(2));

        // ── Phase 2: Auto-save emotional memory + record personality interaction ──
        unawaited(_phase2AfterReply(assistantText));

        // Sync affection widget after chat
        unawaited(HomeWidgetService.updateAffectionWidget());

        if (!_isInForeground) {
          await _showBackgroundListeningNotification(
            status: '${WaifuProfiles.current.name} replied',
            transcript: assistantText,
            pulse: true,
          ).timeout(const Duration(seconds: 5), onTimeout: () {});
        }
      } else {
        if (shouldSpeak) {
          _ttsQueue.finishResponse(responseId: turnResponseId);
        }
        if (streamingMsgId != null) {
          _removeStreamingAssistantBubble(streamingMsgId);
        }
        _failOptimisticMessage('empty reply / timeout');
      }
    } catch (e) {
      if (!_isCurrentApiGeneration(generation)) return;
      if (kDebugMode) AppLogger.debug('API', 'Error: $e');
      if (streamingMsgId != null && rawReplyBuffer.toString().trim().isEmpty) {
        _removeStreamingAssistantBubble(streamingMsgId);
      }
      if (shouldSpeak) {
        _ttsQueue.finishResponse(responseId: turnResponseId);
      }
      // L15: surface the failure on the user's own bubble too, with retry.
      _failOptimisticMessage(e.toString());
      final raw = e.toString().toLowerCase();
      final errorMsg = raw.contains('401')
          ? '${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}, I\'m unable to authenticate right now. Could you check the API key in settings?'
          : raw.contains('429')
          ? 'I\'m a bit overwhelmed with requests right now. Can we try again in a moment?'
          : raw.contains('timeout')
          ? 'I\'m having trouble connecting... The response is taking too long. Mind checking your internet?'
          : "I'm unable to process this right now, ${WaifuProfiles.currentPetName[0].toUpperCase()}${WaifuProfiles.currentPetName.substring(1)}. There seems to be a connection issue. Could you try again?";
      _appendMessage(ChatMessage(role: 'assistant', content: errorMsg));
    } finally {
      if (generation == _apiGeneration) {
        _busyTimer?.cancel();
        _apiDispatchInFlight = false;
        if (mounted) {
          setState(() => _isBusy = false);
        } else {
          _isBusy = false;
        }
        _suspendWakeWord = false;
        _scrollToBottom();
        _startIdleTimer(); // Restart idle timer after AI replies

        final shouldDispatchPending = _pendingReplyDispatch;
        final pendingReadOut = _pendingReplyNeedsVoice;
        _pendingReplyDispatch = false;
        _pendingReplyNeedsVoice = false;

        final ttsBusy =
            _isSpeaking || _ttsQueue.isSpeaking || _ttsQueue.hasPending;
        schedulePendingDispatch = shouldDispatchPending && !_isDisposed;
        pendingDispatchReadOut = pendingReadOut;
        shouldEnsureWakeAfter = !schedulePendingDispatch && !ttsBusy;
      }
    }

    if (schedulePendingDispatch) {
      unawaited(_sendToApiAndReply(readOutReply: pendingDispatchReadOut));
      return;
    }

    if (shouldEnsureWakeAfter) {
      if (_isAutoListening) {
        _scheduleAutoListenRestart(delay: const Duration(milliseconds: 800));
      } else {
        unawaited(_ensureWakeWordActive());
      }
    }
  }

  Future<void> _startContinuousListening() async {
    if (_continuousListenStarting || _speechService.listening) return;
    // Never open the mic while a reply is being generated or TTS is playing —
    // that is the root cause of the speak→listen→speak loop.
    if (!_isAutoListening ||
        !_isInForeground ||
        _isBusy ||
        _isSpeaking ||
        _ttsSpeaking ||
        _ttsQueue.hasPending ||
        _ttsQueue.isPaused) {
      return;
    }
    _continuousListenStarting = true;
    try {
      final hasMic = await _ensureMicPermission(requestIfNeeded: true);
      if (!hasMic || !mounted || _isDisposed) {
        _suspendWakeWord = false;
        if (mounted && !_isDisposed) unawaited(_ensureWakeWordActive());
        return;
      }
      _isManualMicSession = false;
      _suspendWakeWord = true;
      await _wakeWordService.stop().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      if (!mounted || _isDisposed || !_isAutoListening || !_isInForeground) {
        return;
      }
      if (_isBusy ||
          _isSpeaking ||
          _ttsSpeaking ||
          _ttsQueue.hasPending ||
          _ttsQueue.isPaused) {
        return;
      }
      // Recover the recogniser before starting — clears any stale Android
      // SpeechRecognizer session that would cause "speech timeout" errors
      // when the previous session didn't fully tear down.
      await _speechService.recover().timeout(
        const Duration(seconds: 3),
        onTimeout: () => false,
      );
      if (!mounted || _isDisposed || !_isAutoListening || !_isInForeground) {
        return;
      }
      if (_isBusy ||
          _isSpeaking ||
          _ttsSpeaking ||
          _ttsQueue.hasPending ||
          _ttsQueue.isPaused) {
        return;
      }
      final started = await _speechService.startListening();
      if (!started && mounted && !_isDisposed) {
        // Keep continuous mode alive: retry shortly instead of silently
        // dropping back to wake-word mode.
        _scheduleAutoListenRestart(delay: const Duration(milliseconds: 800));
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'start listening error: $e');
      if (mounted && !_isDisposed) {
        _scheduleAutoListenRestart(delay: const Duration(milliseconds: 800));
      }
    } finally {
      _continuousListenStarting = false;
    }
  }

  /// Re-opens the microphone shortly after a recogniser session ends (Android
  /// timeout / no-match / system teardown) or a start attempt fails, but only
  /// while continuous voice mode is still active and no turn is in progress.
  void _scheduleAutoListenRestart({
    Duration delay = const Duration(milliseconds: 500),
  }) {
    if (!mounted || _isDisposed || !_isAutoListening || !_isInForeground) {
      return;
    }
    _autoListenRestartTimer?.cancel();
    _autoListenRestartTimer = Timer(delay, () {
      _autoListenRestartTimer = null;
      if (!mounted || _isDisposed) return;
      if (!_isAutoListening ||
          !_isInForeground ||
          _isBusy ||
          _isSpeaking ||
          _ttsSpeaking ||
          _ttsQueue.hasPending ||
          _ttsQueue.isPaused ||
          _speechService.listening) {
        return;
      }
      unawaited(_startContinuousListening());
    });
  }

  /// Ends the playback half of a voice turn: resets the speaking UI and hands
  /// control back to STT (continuous mode) or the wake word.
  void _onTtsPlaybackComplete() {
    if (!mounted || _isDisposed) return;
    setState(() => _isSpeaking = false);
    _lastSpeechEndedAt = DateTime.now();
    _animationController.stop();
    _animationController.reset();
    AvatarLipSyncService.instance.stop();
    if (_isAutoListening) {
      // Leave a short gap for the speaker tail, then let the echo guard reject
      // any delayed transcript instead of making users wait several seconds.
      unawaited(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted ||
            _isDisposed ||
            !_isAutoListening ||
            _isSpeaking ||
            _ttsSpeaking ||
            _ttsQueue.hasPending ||
            _ttsQueue.isPaused ||
            _isBusy ||
            _speechService.listening) {
          return;
        }
        await _startContinuousListening();
      }());
    } else {
      // Same echo pause before re-arming the wake word, so it cannot
      // trigger on the tail of our own spoken reply.
      unawaited(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted ||
            _isDisposed ||
            _isSpeaking ||
            _ttsSpeaking ||
            _ttsQueue.hasPending) {
          return;
        }
        await _ensureWakeWordActive();
      }());
    }
  }

  String _upsertStreamingAssistantBubble({
    String? existingId,
    required String content,
  }) {
    if (_isDisposed || !mounted) return existingId ?? '';
    if (existingId != null) {
      final idx = _messages.lastIndexWhere((m) => m.id == existingId);
      if (idx != -1) {
        setState(() {
          _messages[idx] = _messages[idx].copyWith(content: content);
        });
        return existingId;
      }
    }
    final msg = ChatMessage(role: 'assistant', content: content);
    setState(() {
      final int insertIndex = _messages.length;
      _messages.add(msg);
      _listKey.currentState?.insertItem(
        insertIndex,
        duration: const Duration(milliseconds: 220),
      );
    });
    return msg.id;
  }

  void _finalizeStreamingAssistantBubble({
    required String id,
    required String content,
    String? imageUrl,
  }) {
    if (_isDisposed || !mounted) return;
    final idx = _messages.lastIndexWhere((m) => m.id == id);
    if (idx == -1) {
      _appendMessage(
        ChatMessage(role: 'assistant', content: content, imageUrl: imageUrl),
      );
      return;
    }
    setState(() {
      _messages[idx] = _messages[idx].copyWith(
        content: content,
        imageUrl: imageUrl,
      );
    });
    AttentionFocusSystem.instance.onAiMessageSent();
    ConversationPresenceService.instance.onAiMessageSent();
    unawaited(
      MasterStateObject.instance.onExchangeComplete(
        topic: ChatController.detectTopic(content),
      ),
    );
    unawaited(
      ConversationThreadMemory.instance.addMessage(
        role: 'assistant',
        content: content,
        topic: ChatController.detectTopic(content),
      ),
    );
    if (content.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted || _isDisposed) return;
        _triggerParticles(content);
        _updateMoodLabel();
      });
    }
    unawaited(_saveMemory());
  }

  void _removeStreamingAssistantBubble(String id) {
    if (_isDisposed || !mounted) return;
    final idx = _messages.lastIndexWhere((m) => m.id == id);
    if (idx == -1) return;
    setState(() {
      _messages.removeAt(idx);
    });
  }

  /// Resolves the voice identifier for the next spoken response without
  /// clobbering active playback in the queue.
  String _resolveTtsVoiceForTurn() {
    final baseVoice = _devTtsVoiceOverride.trim().isNotEmpty
        ? _devTtsVoiceOverride.trim()
        : (context.read<CompanionProfileProvider>().active?.voice.name ??
                  'appDefault') !=
              'appDefault'
        ? context.read<CompanionProfileProvider>().active!.voice.name
        : _voiceModel;

    if (_dualVoiceEnabled) {
      final secondaryVoice = _dualVoiceSecondary.trim().isNotEmpty
          ? _dualVoiceSecondary.trim()
          : 'autumn';
      final selectedVoice = (_dualVoiceTurn % 2 == 0)
          ? baseVoice
          : secondaryVoice;
      _sp.dualVoiceTurn++;
      return selectedVoice;
    }
    return baseVoice;
  }

  void _prepareTtsQueueForTurn({required bool explicitVoiceTurn}) {
    if (explicitVoiceTurn) {
      _ttsQueue.start();
    } else if (_continuousTtsEnabled) {
      _ttsQueue.ensureActive();
    }
  }

  Future<void> _speakAssistantText(
    String text, {
    bool force = false,
    bool interrupt = false,
  }) async {
    if (_isDisposed || text.trim().isEmpty) return;
    if (!force && !_continuousTtsEnabled) return;

    _lastSpokenText = text;
    if (_speechService.listening) {
      await _speechService.cancel().timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
    }

    if (interrupt) {
      await _ttsQueue.interruptCurrent();
    }

    _prepareTtsQueueForTurn(explicitVoiceTurn: force);
    final voiceOverride = _resolveTtsVoiceForTurn();
    _ttsService.speed = _ttsSpeed;
    _ttsQueue.beginResponse(voiceOverride: voiceOverride, speed: _ttsSpeed);
    _ttsQueue.enqueueWholeResponse(
      text,
      voiceOverride: voiceOverride,
      speed: _ttsSpeed,
    );
    _ttsQueue.finishResponse(voiceOverride: voiceOverride, speed: _ttsSpeed);
  }

  /// Keeps the voice-provider pause flag in sync with the continuous TTS
  /// queue. Called on every queue notification.
  void _onTtsQueueChanged() {
    if (_isDisposed) return;
    final paused = _ttsQueue.isPaused;
    if (paused != _isTtsPaused) {
      _isTtsPaused = paused;
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleIdleTimer() async {
    final next = !_idleTimerEnabled;
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.idleTimerEnabled, next);
    await prefs.setInt(PrefsKeys.idleDurationSeconds, _idleDurationSeconds);
    if (!mounted) return;
    setState(() => _idleTimerEnabled = next);

    if (next) {
      // Explicitly re-arm idle flow when user turns timer back on.
      _idleBlockedUntilUserMessage = false;
      _idleConsumedAtUserMessageCount = -1;
      _startIdleTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Idle Timer: Enabled'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } else {
      _idleTimer?.cancel();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Idle Timer: Disabled'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<bool> _ensureBackgroundWakeAccess({
    required bool requireOverlayForPopup,
    required bool requestIfNeeded,
  }) async {
    final hasMic = await _ensureMicPermission(requestIfNeeded: requestIfNeeded);
    if (!hasMic) return false;

    var canNotifications = await _assistantModeService.canPostNotifications();
    if (!canNotifications && requestIfNeeded) {
      await _assistantModeService.requestNotificationPermission();
      await Future.delayed(const Duration(milliseconds: 700));
      canNotifications = await _assistantModeService.canPostNotifications();
    }
    if (!canNotifications) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notification permission is required. Opening settings...',
            ),
          ),
        );
      }
      await _assistantModeService.openNotificationSettings();
      return false;
    }

    if (Platform.isAndroid && requireOverlayForPopup) {
      var canOverlay = await _assistantModeService.canDrawOverlays();
      if (!canOverlay && requestIfNeeded) {
        await _assistantModeService.requestOverlayPermission();
      }
    }

    final batteryAllowed = await _ensureBatteryOptimizationBypass(
      requestIfNeeded: requestIfNeeded,
    );
    if (!batteryAllowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set Battery to Unrestricted for reliable background wake word.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
      return false;
    }

    return true;
  }

  Future<void> _refreshAssistantModeRuntime({required bool hasMic}) async {
    final apiKey = _devApiKeyOverride.trim().isNotEmpty
        ? _devApiKeyOverride.trim()
        : AppConfig().primaryAiApiKey;
    final apiUrl = _devApiUrlOverride.trim().isNotEmpty
        ? _devApiUrlOverride.trim()
        : _defaultApiUrl;
    final model = _devModelOverride.trim().isNotEmpty
        ? _devModelOverride.trim()
        : _defaultModel;

    await _assistantModeService.start(
      apiKey: apiKey,
      apiUrl: apiUrl,
      model: model,
      systemPrompt: _zeroTwoSystemPrompt,
      ttsApiKey: _effectiveTtsApiKey,
      ttsModel: _effectiveTtsModel,
      ttsVoice: _effectiveTtsVoice,
      ttsSpeed: _ttsSpeed,
      intervalMs: _proactiveIntervalSeconds * 1000,
      proactiveRandomEnabled: _proactiveRandomEnabled,
      requireMicrophone: Platform.isAndroid && hasMic,
    );
    await _assistantModeService.setProactiveMode(
      _proactiveEnabled && !_isInForeground,
    );
    await _assistantModeService.setWakeMode(
      _backgroundWakeEnabled &&
          !_isInForeground &&
          hasMic &&
          _wakeWordEnabledByUser,
    );

    // Always enable WorkManager for background notifications
    if (apiKey.isNotEmpty) {
      try {
        final prefs = PrefsCache.instance;
        await prefs.setBool('true_background_proactive_enabled', true);
        await proactive_worker.configureProactiveBackgroundTask(enabled: true);
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('WorkManager', 'auto-enable failed: $e');
      }
    }
  }

  Future<void> _grantFullAccessForBackgroundWake() async {
    final accessOk = await _ensureBackgroundWakeAccess(
      requireOverlayForPopup: Platform.isAndroid && _wakePopupEnabled,
      requestIfNeeded: true,
    );
    if (!accessOk) return;

    final hasMic = await _ensureMicPermission(requestIfNeeded: false);
    if (_assistantModeEnabled) {
      await _refreshAssistantModeRuntime(hasMic: hasMic);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Full access ready. Background wake + popup mic active.',
            ),
          ),
        );
      }
      return;
    }
    await _toggleAssistantMode();
  }

  Future<void> _toggleAssistantMode() async {
    final next = !_assistantModeEnabled;

    try {
      if (next) {
        final accessOk = await _ensureBackgroundWakeAccess(
          requireOverlayForPopup: Platform.isAndroid && _wakePopupEnabled,
          requestIfNeeded: true,
        );
        if (!accessOk) return;
        final hasMic = await _ensureMicPermission(requestIfNeeded: false);
        final prefs = PrefsCache.instance;
        await prefs.setBool(PrefsKeys.assistantModeEnabled, true);

        // Pass API config to background service for persistence after swipe
        await _refreshAssistantModeRuntime(hasMic: hasMic);
        await _ensureWakeWordActive();
        await _setBackgroundIdleNotification();
        await _showBackgroundListeningNotification(
          status: '002 Mode enabled',
          transcript:
              (_backgroundWakeEnabled &&
                  !_isInForeground &&
                  hasMic &&
                  _wakeWordEnabledByUser)
              ? 'Background wake active (assistant service)'
              : 'Proactive notifications are active in background',
          pulse: true,
        );
        if (mounted) {
          setState(() => _assistantModeEnabled = true);
        } else {
          _assistantModeEnabled = true;
        }
      } else {
        final prefs = PrefsCache.instance;
        await prefs.setBool(PrefsKeys.assistantModeEnabled, false);
        await _assistantModeService.setWakeMode(false);
        await _assistantModeService.stop();
        if (mounted) {
          setState(() => _assistantModeEnabled = false);
        } else {
          _assistantModeEnabled = false;
        }
        await _ensureWakeWordActive();
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', '002 Mode error: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('002 Mode failed: $e')));
      }
    }
  }

  Future<void> _toggleProactiveMode() async {
    final next = !_proactiveEnabled;
    final prefs = PrefsCache.instance;
    await prefs.setBool(PrefsKeys.proactiveEnabled, next);

    // If assistant mode is ON, sync to native service
    if (_assistantModeEnabled) {
      await _assistantModeService.setProactiveMode(next && !_isInForeground);
    }

    if (!mounted) return;
    setState(() => _proactiveEnabled = next);
    _startProactiveTimer();
    if (next) {
      unawaited(ProactiveEngineService.instance.start());
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(next ? 'Wife Mode: Enabled' : 'Wife Mode: Disabled'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _applyVoiceModelToTts(String model) {
    _ttsService.configure(voiceOverride: model);
  }

  Future<void> _setVoiceModel(String model) async {
    if (_voiceModel == model) return;
    final prefs = PrefsCache.instance;
    await prefs.setString(PrefsKeys.voiceModel, model);
    if (mounted) {
      setState(() {
        _voiceModel = model;
      });
    } else {
      _voiceModel = model;
    }
    _applyVoiceModelToTts(model);

    // Restart assistant mode to apply new voice in background
    if (_assistantModeEnabled) {
      await _assistantModeService.setProactiveMode(false);
      await _assistantModeService.setWakeMode(false);
      await _enterBackgroundAssistantMode();

      final hasMic = await _ensureMicPermission(requestIfNeeded: false);
      await _assistantModeService.setWakeMode(
        _backgroundWakeEnabled &&
            !_isInForeground &&
            hasMic &&
            _wakeWordEnabledByUser,
      );
    }
  }

  Future<void> _openDevConfigSheet() async {
    await openDevConfigSheet(
      context,
      initialApiKey: _devApiKeyOverride,
      initialModel: _devModelOverride,
      initialApiUrl: _devApiUrlOverride,
      initialSystemQuery: _devSystemQuery,
      initialWakeKey: _devWakeKeyOverride,
      initialTtsApiKey: _devTtsApiKeyOverride,
      initialTtsModel: _devTtsModelOverride,
      initialTtsVoice: _devTtsVoiceOverride,
      initialBrevoApiKey: _devBrevoApiKeyOverride,
      onSave: (values) async {
        final apiKey = values['apiKey'] ?? '';
        final model = values['model'] ?? '';
        final apiUrl = values['apiUrl'] ?? '';
        final systemQuery = values['systemQuery'] ?? '';
        final wakeKey = values['wakeKey'] ?? '';
        final ttsApiKey = values['ttsApiKey'] ?? '';
        final ttsModel = values['ttsModel'] ?? '';
        final ttsVoice = values['ttsVoice'] ?? '';
        final brevoApiKey = values['brevoApiKey'] ?? '';

        await _sp.applyDevConfig(
          apiKey: apiKey,
          model: model,
          apiUrl: apiUrl,
          systemQuery: systemQuery,
          wakeKey: wakeKey,
          ttsApiKey: ttsApiKey,
          ttsModel: ttsModel,
          ttsVoice: ttsVoice,
          brevoApiKey: brevoApiKey,
        );
        // Remove old plaintext backups if they exist to prevent leakage
        final prefs = PrefsCache.instance;
        await prefs.remove(PrefsKeys.devApiKeyOverride);
        await prefs.remove(PrefsKeys.devTtsApiKeyOverride);
        await prefs.remove(PrefsKeys.devBrevoApiKeyOverride);
        await prefs.remove(PrefsKeys.devWakeKeyOverride);
        _apiService.configure(
          apiKeyOverride: apiKey,
          modelOverride: model,
          urlOverride: apiUrl,
          brevoApiKeyOverride: brevoApiKey,
        );
        _speechService.configure();
        _wakeWordService.configure(accessKeyOverride: wakeKey);
        _ttsService.configure(voiceOverride: ttsVoice);
        await _reloadWakeWordService();
        _checkApiKey();
      },
      onClear: () async {
        final prefs = PrefsCache.instance;
        await prefs.remove(PrefsKeys.devApiKeyOverride);
        await prefs.remove(PrefsKeys.devTtsApiKeyOverride);
        await prefs.remove(PrefsKeys.devBrevoApiKeyOverride);
        await prefs.remove(PrefsKeys.devWakeKeyOverride);

        await _sp.applyDevConfig(
          apiKey: '',
          model: '',
          apiUrl: '',
          systemQuery: '',
          wakeKey: '',
          ttsApiKey: '',
          ttsModel: '',
          ttsVoice: '',
          brevoApiKey: '',
        );
        EmailService.instance.resetOverrides();
        _apiService.configure(
          apiKeyOverride: '',
          modelOverride: '',
          urlOverride: '',
          brevoApiKeyOverride: '',
        );
        _speechService.configure();
        _wakeWordService.configure(accessKeyOverride: '');
        _ttsService.configure(voiceOverride: '');
        await _reloadWakeWordService();
        _checkApiKey();
      },
    );
  }

  Future<void> _reloadWakeWordService() async {
    try {
      _wakeWordReady = false;
      await _wakeWordService.stop().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      if (!_wakeWordEnabledByUser) return;
      if (!mounted || _isDisposed) return;
      await _initWakeWord();
      if (!mounted || _isDisposed) return;
      await _ensureWakeWordActive();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('WakeWord', 'Wake word reload error: $e');
    }
  }

  void _requestGenerationStop() {
    if (_isDisposed || !_isBusy) return;
    _cancelGenerationRequested = true;
    _pendingReplyDispatch = false;
    _pendingReplyNeedsVoice = false;
    _busyTimer?.cancel();
    if (mounted) {
      setState(() {
        _isBusy = false;
        _isSpeaking = false;
        _isTtsPaused = false;
      });
    }
    _animationController.stop();
    AvatarLipSyncService.instance.stop();
    unawaited(
      _continuousTtsEnabled ? _ttsQueue.interruptCurrent() : _ttsQueue.stop(),
    );
    unawaited(_speechService.cancel());
    _showInAppNotificationPopup('Stopped generating reply');
  }

  void _scrollToBottom({bool force = false}) {
    if (_isDisposed || (!_autoScrollChat && !force)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && !_isDisposed && _autoScrollChat) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool get _isInForeground => _appLifecycleState == AppLifecycleState.resumed;

  Future<void> _showBackgroundListeningNotification({
    required String status,
    required String transcript,
    bool pulse = false,
  }) async {
    try {
      await _assistantModeService.showListeningNotification(
        status: status,
        transcript: transcript,
        pulse: pulse,
      );
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Notifications', 'Notification update error: $e');
    }
  }

  Future<void> _setBackgroundIdleNotification() async {
    if (_isInForeground) return;
    try {
      await _assistantModeService.setAssistantIdleNotification();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Notifications', 'Idle notification error: $e');
    }
  }

  bool _togglingMic = false;

  Future<void> _toggleManualMic() async {
    if (_togglingMic) return;
    _togglingMic = true;
    // Safety: auto-unlock _togglingMic after 10s so mic isn't permanently blocked
    _togglingMicTimeout?.cancel();
    _togglingMicTimeout = Timer(const Duration(seconds: 10), () {
      if (_togglingMic) {
        if (kDebugMode)
          AppLogger.debug('Mic', '_togglingMic stuck — force resetting');
        _togglingMic = false;
        _isManualMicSession = false;
        _suspendWakeWord = false;
        if (mounted) setState(() {});
      }
    });
    try {
      await _toggleManualMicInner();
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Mic', 'Toggle error: $e');
      // Reset stuck state on any error
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (mounted) setState(() {});
    } finally {
      _togglingMicTimeout?.cancel();
      _togglingMic = false;
    }
  }

  Future<void> _toggleManualMicInner() async {
    if (_isSpeaking || _isTtsPaused || _ttsQueue.hasPending) {
      await _ttsQueue.interruptCurrent().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      if (!mounted) return;
      setState(() {
        _isSpeaking = false;
        _isTtsPaused = false;
      });
      _animationController.stop();
      AvatarLipSyncService.instance.stop();
      _suspendWakeWord = false;
      // Echo-delay guard: same pause used by the auto-listen path so
      // the microphone cannot immediately pick up the tail of the speaker
      // audio and loop the conversation on our own voice.
      await Future<void>.delayed(const Duration(milliseconds: 2000));
      if (!mounted || _isDisposed) return;
    }

    if (_speechService.listening) {
      await _speechService.stopListening().timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
      _isManualMicSession = false;
      _suspendWakeWord = false;
      if (mounted) setState(() {});
      if (!_isAutoListening) {
        await _ensureWakeWordActive();
      }
      return;
    }

    final hasMic = await _ensureMicPermission(requestIfNeeded: true);
    if (!hasMic) return;

    if (_isBusy) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Still processing the previous message…'),
          ),
        );
      }
      return;
    }

    _isManualMicSession = true;
    _suspendWakeWord = true;
    if (mounted) {
      setState(() {});
    }
    await _wakeWordService.stop().timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    await _speechService.recover().timeout(
      const Duration(seconds: 3),
      onTimeout: () => false,
    );

    if (!_isManualMicSession) return;
    final started = await _speechService.startListening().timeout(
      const Duration(seconds: 5),
      onTimeout: () => false,
    );

    if (started) {
      if (mounted) setState(() {});
      return;
    }

    _isManualMicSession = false;
    _suspendWakeWord = false;
    if (mounted) setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Can't start mic. Try again.")),
      );
    }
    await _ensureWakeWordActive();
  }

  /// Shell back hook: consume only when chat is on an internal page.
  bool _handleEmbeddedBack() {
    if (_navIndex != 0) {
      if (mounted) {
        setState(() => _navIndex = 0);
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<PersonaProvider?>();
    context.watch<SettingsProvider?>();
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        final theme = Theme.of(context);
        final primary = theme.colorScheme.primary;
        final wallpaperDimOpacity =
            ((1.0 - _wallpaperBrightness).clamp(0.0, 1.0) * 0.45).toDouble();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, _) {
            if (didPop) return;
            if (_companionQuickActionsOpen) {
              _closeCompanionQuickActions();
              return;
            }
            // Embedded in LauncherShell: only handle chat's internal pages.
            // Tab exit / app exit is owned by the shell via EmbeddedBackBridge.
            if (_navIndex != 0) {
              if (mounted) {
                setState(() => _navIndex = 0);
              }
              return;
            }
            if (widget.embedInShell) return;
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              SystemNavigator.pop();
            }
          },
          child: Scaffold(
            key: _scaffoldKey,
            resizeToAvoidBottomInset: false,
            backgroundColor: LauncherColors.surfaceDark,
            extendBody: true,
            extendBodyBehindAppBar: _navIndex == 2 ? false : true,
            drawerEnableOpenDragGesture: true,
            onDrawerChanged: (open) => setState(() => _drawerOpen = open),
            drawer: MainDrawer(
              navIndex: _navIndex,
              onNavChanged: (i) => setState(() => _navIndex = i),
              drawerOpen: _drawerOpen,
            ),
            bottomNavigationBar: (_navIndex == 0 || _navIndex > 4)
                ? null
                : MainBottomNav(
                    currentIndex: _navIndex.clamp(0, 4),
                    onTap: (i) => setState(() => _navIndex = i),
                    accentColor: theme.colorScheme.primary,
                  ),
            body: Column(
              children: [
                if (_navIndex == 0) _buildAvatarArea(),
                Expanded(
                  child: Container(
                    color: LauncherColors.surfaceDark,
                    child: Stack(
                      children: [
                        finalDecorativeBackground(themeMode),
                        if (_navIndex == 0 && !_liteModeEnabled)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      primary.withValues(alpha: 0.06),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.12),
                                    ],
                                    stops: const [0.0, 0.55, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (_navIndex == 0)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: AnimatedOpacity(
                                opacity: wallpaperDimOpacity,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                child: const ColoredBox(color: Colors.black),
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: Builder(
                            builder: (context) {
                              try {
                                return ChatUiHelpers.buildNavBody(
                                  context: context,
                                  navIndex: _navIndex,
                                  chatList: Column(
                                    children: [
                                      // FEAT-AI-004: emotion chip for the latest voice turn.
                                      if (_lastVoiceEmotion != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Chip(
                                            avatar: Text(
                                              _lastVoiceEmotion!.emotion.emoji,
                                              style: const TextStyle(
                                                fontSize: 13,
                                              ),
                                            ),
                                            label: Text(
                                              VoiceEmotionService.chipLabelFor(
                                                _lastVoiceEmotion!,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Expanded(child: _buildChatList()),
                                    ],
                                  ),
                                  inputArea: _buildInputArea(),
                                  showScrollToBottom: _showScrollToBottom,
                                  onScrollToBottom: () =>
                                      _scrollToBottom(force: true),
                                  notificationsPage: const NotificationsPage(),
                                  featuresHubPage: FeaturesHubPage(
                                    onBack: () => setState(() => _navIndex = 0),
                                    onOpenCloudinary: () =>
                                        setState(() => _navIndex = 12),
                                  ),
                                  settingsPage: SettingsPage(
                                    onNavigate: (i) =>
                                        setState(() => _navIndex = i),
                                    onToggleWakeWord: _toggleWakeWordEnabled,
                                    onToggleAssistantMode: _toggleAssistantMode,
                                    onToggleProactiveMode: _toggleProactiveMode,
                                    onToggleIdleTimer: _toggleIdleTimer,
                                    onToggleLiteMode: _toggleLiteMode,
                                    onToggleAppLock: _toggleAppLock,
                                    onGrantFullAccess:
                                        _grantFullAccessForBackgroundWake,
                                    onSetPersona: _setPersona,
                                    onSetVoiceModel: _setVoiceModel,
                                  ),
                                  themesPage: const ThemesPage(),
                                  devConfigPage: const DevConfigPage(),
                                  debugPage: const DebugPanel(),
                                  aboutPage: const AboutPage(),
                                  comingSoonPage: const VideosPage(),
                                );
                              } catch (e, st) {
                                AppLogger.info(
                                  'General',
                                  'NavBody render error: $e\n$st',
                                );
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.error_outline,
                                          color: theme.colorScheme.primary,
                                          size: 48,
                                        ),
                                        const SizedBox(height: 16),
                                        const Text(
                                          'Render Error',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          e.toString(),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        ElevatedButton(
                                          onPressed: () => setState(() {}),
                                          child: const Text('Retry'),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                        if (!_liteModeEnabled && _navIndex == 0)
                          Positioned.fill(
                            child: ParticleOverlay(key: _particleKey),
                          ),
                        // ── Multi-Select Delete Action Bar ────────────────────────────
                        if (_isMultiSelectMode)
                          ChatUiHelpers.buildDeleteActionBar(
                            context: context,
                            selectedCount: _selectedMessageIds.length,
                            onCancel: () {
                              setState(() {
                                _isMultiSelectMode = false;
                                _selectedMessageIds.clear();
                              });
                            },
                            onDelete: _deleteSelectedMessages,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget finalDecorativeBackground(AppThemeMode themeMode) {
    // Map theme mode to aurora palette
    final palette = switch (themeMode) {
      AppThemeMode.cyberPhantom => BackgroundPalette.cyberBlue,
      AppThemeMode.velvetNoir => BackgroundPalette.voidPurple,
      AppThemeMode.astralDream => BackgroundPalette.voidPurple,
      AppThemeMode.goldenEmperor => BackgroundPalette.goldSunset,
      AppThemeMode.infernoCore => BackgroundPalette.goldSunset,
      AppThemeMode.arcticBlade => BackgroundPalette.cyberBlue,
      _ => BackgroundPalette.neonNight,
    };

    // Use cached particle count — avoids AdaptivePerformanceEngine lookup every build
    final particles = _liteModeEnabled ? 0 : _cachedParticleCount;
    final useParticles = !_liteModeEnabled && particles > 0;
    final useAurora = !_liteModeEnabled && particles > 3;

    return Positioned.fill(
      child: O2AuroraBackground(
        palette: palette,
        enableParticles: useParticles,
        particleCount: particles,
        enableAurora: useAurora,
        active: _navIndex == 0, // pause animation on non-chat pages
        child: const SizedBox.expand(),
      ),
    );
  }

  void _openNavDrawer() {
    if (_hapticFeedbackEnabled) {
      HapticGate.run(HapticFeedback.selectionClick);
    }
    _scaffoldKey.currentState?.openDrawer();
  }

  Widget _buildAvatarArea() {
    return ChatHeaderArea(
      isSpeaking: _isSpeaking,
      isListening: _speechService.listening || _isManualMicSession,
      wakeWordEnabledByUser: _wakeWordEnabledByUser,
      wakeWordRunning: _wakeWordService.isRunning,
      apiKeyStatus: _apiKeyStatus,
      liteModeEnabled: _liteModeEnabled,
      imageProviderFor: _imageProviderFor,
      chatImageAsset: _chatImageAsset,
      effectiveChatCustomPath: _effectiveChatCustomPath,
      onLogoTap: _openNavDrawer,
      onLogoLongPress: _openDevConfigSheet,
      onNameTap: () =>
          unawaited(AppRouter.push<void>(context, AppRouter.launcherHome)),
      onAssistantModeChanged: (v) async {
        if (v != _assistantModeEnabled) await _toggleAssistantMode();
      },
      onStopGeneration: _requestGenerationStop,
      onClearChat: _clearConversation,
      onExportChat: _exportConversation,
      onCycleAmbience: _cycleAmbience,
      onAutoScrollChanged: _setAutoScroll,
      autoScrollEnabled: _sp.autoScrollChat,
      assistantModeEnabled: _assistantModeEnabled,
      isChatSearchActive: _isChatSearchActive,
      onChatSearchActiveChanged: (v) => setState(() => _isChatSearchActive = v),
      onChatSearchClear: () {
        _chatSearchQuery = '';
        _chatSearchController.clear();
      },
      wakeWordReady: _wakeWordReady,
      initWakeWord: _initWakeWord,
      ensureWakeWordActive: _ensureWakeWordActive,
      mounted: mounted,
      wakeEffectVisible: _wakeEffectVisible,
      isBusy: _isBusy,
      continuousTtsEnabled: _continuousTtsEnabled,
      isTtsPaused: _isTtsPaused,
      onToggleContinuousTts: _toggleContinuousTts,
    );
  }

  Future<void> _toggleContinuousTts() async {
    final next = !_continuousTtsEnabled;
    _continuousTtsEnabled = next;
    await PrefsCache.instance.setBool(PrefsKeys.ttsEnabled, next);
    if (next) {
      _ttsQueue.ensureActive();
    } else {
      await _ttsQueue.stop();
      if (mounted) {
        setState(() {
          _isSpeaking = false;
          _isTtsPaused = false;
        });
      }
      _animationController.stop();
      AvatarLipSyncService.instance.stop();
    }
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            next
                ? 'Continuous voice reading enabled'
                : 'Continuous voice reading muted',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _pauseResumeTts() async {
    if (_ttsQueue.isPaused || _isTtsPaused) {
      await _ttsQueue.resume();
      if (mounted) {
        setState(() {
          _isTtsPaused = false;
          _isSpeaking = _ttsQueue.isSpeaking || _ttsService.isSpeaking;
        });
      }
      if (_isSpeaking && !_animationController.isAnimating) {
        _animationController.repeat(reverse: true);
        AvatarLipSyncService.instance.start();
      }
    } else {
      await _ttsQueue.pause();
      if (mounted) {
        setState(() {
          _isTtsPaused = true;
          _isSpeaking = false;
        });
      }
      _animationController.stop();
      AvatarLipSyncService.instance.stop();
    }
  }

  Future<void> _stopTtsPlayback() async {
    if (_continuousTtsEnabled) {
      await _ttsQueue.interruptCurrent();
    } else {
      await _ttsQueue.stop();
    }
    if (!mounted) return;
    setState(() {
      _isSpeaking = false;
      _isTtsPaused = false;
    });
    _animationController.stop();
    _animationController.reset();
    AvatarLipSyncService.instance.stop();
  }

  Widget _buildChatList() {
    return ChatMessageList(
      messages: _messages,
      pastMessages: _pastMessages,
      chatSearchQuery: _chatSearchQuery,
      isChatSearchActive: _isChatSearchActive,
      chatSearchController: _chatSearchController,
      swipeCount: _swipeCount,
      scrollController: _scrollController,
      isBusy: _isBusy,
      currentMoodLabel: _currentMoodLabel,
      currentVoiceText: _currentVoiceText,
      bubbleBuilder: _buildBubble,
      typingIndicator: EnhancedTypingIndicator(
        moodLabel: _currentMoodLabel,
        onStop: _requestGenerationStop,
        avatarProvider: _imageProviderFor(
          assetPath: _chatImageAsset,
          customPath: _effectiveChatCustomPath,
        ),
        isStreaming: _isBusy,
        caption: _isBusy && _currentVoiceText.trim().isNotEmpty
            ? _currentVoiceText
            : null,
      ),
      musicBar: const _MiniMusicPlayerBar(),
      mounted: mounted,
      onRefresh: () async {
        if (!mounted) return;
        setState(() => _swipeCount++);
        if (_swipeCount < 2 && _pastMessages.isNotEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Swipe down once more to load older messages...'),
              duration: Duration(seconds: 2),
              backgroundColor: AppPalette.cFF9B59B6,
            ),
          );
          await Future.delayed(const Duration(milliseconds: 600));
          return;
        }
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        if (_pastMessages.isNotEmpty) {
          setState(() {
            _messages.insertAll(0, _pastMessages);
            _pastMessages.clear();
            _swipeCount = 0;
          });
        }
      },
      onSearchChanged: (q) {
        _searchDebounce?.cancel();
        _scrollDebounceTimer?.cancel();
        _searchDebounce = Timer(
          const Duration(milliseconds: 180),
          () => setState(() => _chatSearchQuery = q),
        );
      },
      onSearchClosed: () {
        setState(() {
          _isChatSearchActive = false;
          _chatSearchQuery = '';
          _chatSearchController.clear();
        });
      },
      onClearConversation: _clearConversation,
    );
  }

  // ── Companion Quick Actions ────────────────────────────────────────────────

  void _toggleCompanionQuickActions() {
    if (!mounted || !_companionActionSettings.enabled) return;
    setState(() => _companionQuickActionsOpen = !_companionQuickActionsOpen);
  }

  void _closeCompanionQuickActions() {
    if (!mounted || !_companionQuickActionsOpen) return;
    setState(() => _companionQuickActionsOpen = false);
  }

  Future<void> _executeCompanionAction(
    String id,
    CompanionActionInvocation invocation,
  ) {
    return CompanionActionRegistry.instance.execute(id, invocation);
  }

  CompanionAction _companionAction(
    String id,
    Future<void> Function(CompanionActionInvocation invocation) handler,
  ) {
    final definition = CompanionActionCatalog.find(id);
    if (definition == null) {
      throw StateError('Unknown companion action id: $id');
    }
    return CompanionAction(definition: definition, execute: handler);
  }

  void _registerCompanionActions() {
    final actions = <CompanionAction>[
      _companionAction(
        CompanionActionIds.characterHappy,
        (_) async => _companionApplyExpression(
          CompanionMood.joy,
          mood_service.WaifuMood.happy,
          'excited',
        ),
      ),
      _companionAction(
        CompanionActionIds.characterAngry,
        (_) async => _companionApplyExpression(
          CompanionMood.tsundere,
          mood_service.WaifuMood.cold,
          'curious',
        ),
      ),
      _companionAction(
        CompanionActionIds.characterShy,
        (_) async => _companionApplyExpression(
          CompanionMood.affectionate,
          mood_service.WaifuMood.clingy,
          'shy',
        ),
      ),
      _companionAction(
        CompanionActionIds.characterSad,
        (_) async => _companionApplyExpression(
          CompanionMood.melancholy,
          mood_service.WaifuMood.sad,
          'sad',
        ),
      ),
      _companionAction(
        CompanionActionIds.characterSurprised,
        (_) async => _companionApplyExpression(
          CompanionMood.neutral,
          mood_service.WaifuMood.playful,
          'curious',
        ),
      ),
      _companionAction(CompanionActionIds.characterCute, (_) async {
        _companionApplyExpression(
          CompanionMood.joy,
          mood_service.WaifuMood.happy,
          'love',
        );
      }),
      _companionAction(
        CompanionActionIds.characterRandomMood,
        (_) async => _companionRandomMood(),
      ),
      _companionAction(
        CompanionActionIds.characterRandomReaction,
        (_) async => _companionRandomReaction(),
      ),

      _companionAction(
        CompanionActionIds.gameTwentyQuestions,
        (_) => _companionOpenGame(AppRouter.twentyQuestions),
      ),
      _companionAction(
        CompanionActionIds.gameTruthOrDare,
        (_) => _companionOpenGame(AppRouter.truthOrDare),
      ),
      _companionAction(CompanionActionIds.gameRockPaperScissors, (_) async {
        _companionSendPrompt('🎮 Let\'s play Rock Paper Scissors!');
      }),
      _companionAction(CompanionActionIds.gameGuessCharacter, (_) async {
        _companionSendPrompt(
          '🎭 Let\'s play Guess the Character. Think of an anime character and I\'ll ask yes/no questions!',
        );
      }),
      _companionAction(
        CompanionActionIds.gameMemory,
        (_) => _companionOpenGame(AppRouter.memoryMatch),
      ),
      _companionAction(
        CompanionActionIds.gameQuiz,
        (_) => _companionOpenGame(AppRouter.animeQuiz),
      ),
      _companionAction(CompanionActionIds.gameRiddles, (_) async {
        _companionSendPrompt('🧩 Ask me a riddle, Zero Two!');
      }),
      _companionAction(
        CompanionActionIds.galleryAction,
        (_) async => _companionGallery(),
      ),
      _companionAction(
        CompanionActionIds.cameraAction,
        (_) async => _companionCamera(),
      ),
      _companionAction(
        CompanionActionIds.webSearchAction,
        (_) async => _companionWebSearch(),
      ),
      _companionAction(
        CompanionActionIds.appLauncherAction,
        (_) async => _companionAppLauncher(),
      ),

      _companionAction(
        CompanionActionIds.surpriseConversation,
        (_) async => _fireSurpriseMe(),
      ),
      _companionAction(CompanionActionIds.surpriseFunny, (_) async {
        _companionSendPrompt('😂 Tell me something silly, Zero Two~');
      }),
      _companionAction(CompanionActionIds.surpriseRomantic, (_) async {
        _companionSendPrompt('💋 Say something romantic to me~');
      }),
      _companionAction(CompanionActionIds.surpriseQuestion, (_) async {
        _companionSendPrompt('❓ Ask me an unexpected question!');
      }),
      _companionAction(
        CompanionActionIds.surpriseReaction,
        (_) async => _companionRandomReaction(),
      ),
      _companionAction(
        CompanionActionIds.surpriseEvent,
        (_) async => _companionSpecialEvent(),
      ),

      _companionAction(CompanionActionIds.voiceConversation, (_) async {
        await _toggleManualMic();
      }),
      _companionAction(
        CompanionActionIds.voiceReaction,
        (_) async => _companionVoiceReaction(),
      ),
      _companionAction(CompanionActionIds.voiceShortcuts, (invocation) async {
        invocation.setCategoryFilter(CompanionActionCategory.voice);
      }),
      _companionAction(
        CompanionActionIds.voiceSpeechAnimation,
        (_) async => _companionSpeechAnimation(),
      ),

      _companionAction(CompanionActionIds.effectCharacterAnimation, (_) async {
        _triggerParticles('excited');
        _companionRandomMood();
      }),
      _companionAction(CompanionActionIds.effectFacialExpression, (_) async {
        _companionRandomMood();
      }),
      _companionAction(CompanionActionIds.effectChatEffects, (_) async {
        const effects = ['love', 'amused', 'excited', 'curious', 'flirty'];
        _triggerParticles(effects[math.Random().nextInt(effects.length)]);
      }),
      _companionAction(CompanionActionIds.effectReactionAnimation, (_) async {
        _triggerParticles('love');
      }),
      _companionAction(CompanionActionIds.moreAllActions, (invocation) async {
        invocation.showAllActions();
      }),
      _companionAction(CompanionActionIds.moreCustomize, (_) async {
        if (!mounted) return;
        setState(() => _navIndex = 3);
      }),
    ];

    CompanionActionRegistry.instance.registerAll(actions);
    _companionRegisteredActionIds.addAll(actions.map((action) => action.id));
  }

  List<CompanionActionDefinition> _companionVisibleDefinitions(
    CompanionQuickActionsSettings settings,
  ) {
    final available = CompanionActionRegistry.instance.registered
        .where((action) => action.supported)
        .map((action) => action.id)
        .toList(growable: false);
    return [
      for (final id in settings.resolveVisibleIds(available))
        CompanionActionCatalog.find(id)!,
    ];
  }

  void _companionSendPrompt(String prompt) {
    if (!mounted) return;
    _textController.text = prompt;
    unawaited(_handleTextInput());
  }

  Future<void> _companionOpenGame(String route) async {
    if (!mounted) return;
    await AppRouter.push(context, route);
  }

  Future<void> _companionGallery() async {
    await _pickImage();
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked != null && mounted) {
        setState(() => _selectedImage = File(picked.path));
      }
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('General', 'Camera pick error: $e');
      }
    }
  }

  Future<void> _companionCamera() async {
    await _pickImageFromCamera();
  }

  Future<void> _companionWebSearch() async {
    if (!mounted) return;
    final query = Uri.encodeQueryComponent('anime recommendations Zero Two');
    final uri = Uri.parse('https://www.google.com/search?q=$query');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e, st) {
      AppLogger.error('CompanionActions', 'webSearch failed', e, st);
    }
  }

  Future<void> _companionAppLauncher() async {
    if (!mounted) return;
    await AppRouter.push<void>(context, AppRouter.appDrawer);
  }

  void _companionApplyExpression(
    CompanionMood mood,
    mood_service.WaifuMood serviceMood,
    String particles,
  ) {
    if (!mounted) return;
    MoodStateEngine.instance.currentMood.value = mood;
    MoodStateEngine.instance.persist();
    mood_service.MoodService.instance.currentMood.value = serviceMood;
    mood_theme.MoodThemeService.instance.updateMood(serviceMood);
    setState(() => _currentMoodLabel = mood.label);
    _triggerParticles(particles);
    if (_companionActionSettings.hapticsEnabled) {
      HapticGate.run(HapticFeedback.lightImpact);
    }
  }

  void _companionRandomMood() {
    final options = <(CompanionMood, mood_service.WaifuMood, String)>[
      (CompanionMood.joy, mood_service.WaifuMood.happy, 'excited'),
      (CompanionMood.tsundere, mood_service.WaifuMood.jealous, 'curious'),
      (CompanionMood.affectionate, mood_service.WaifuMood.clingy, 'shy'),
      (CompanionMood.melancholy, mood_service.WaifuMood.sad, 'sad'),
      (CompanionMood.sleepy, mood_service.WaifuMood.sleepy, 'curious'),
    ];
    final pick = options[math.Random().nextInt(options.length)];
    _companionApplyExpression(pick.$1, pick.$2, pick.$3);
  }

  void _companionRandomReaction() {
    final reactions = <VoidCallback>[
      () => _companionApplyExpression(
        CompanionMood.joy,
        mood_service.WaifuMood.playful,
        'amused',
      ),
      () => _companionApplyExpression(
        CompanionMood.affectionate,
        mood_service.WaifuMood.clingy,
        'love',
      ),
      () => _triggerParticles('flirty'),
      () => _companionSendPrompt('✨ Give me a random reaction, Zero Two!'),
    ];
    reactions[math.Random().nextInt(reactions.length)]();
  }

  void _companionVoiceReaction() {
    if (!mounted) return;
    final emotion =
        EmotionType.values[math.Random().nextInt(EmotionType.values.length)];
    final reaction = VoiceEmotion(
      emotion: emotion,
      confidence: 0.9,
      pitch: 160,
      tempo: 120,
      volume: 0.5,
      features: EmotionFeatures.neutral(),
    );
    setState(() => _lastVoiceEmotion = reaction);
    _pendingVoiceEmotion = reaction;
    _companionSendPrompt(
      'React to me in your ${emotion.label.toLowerCase()} voice~',
    );
  }

  Future<void> _companionSpeechAnimation() async {
    if (!mounted) return;
    String? reply;
    for (final message in _messages.reversed) {
      if (message.role == 'assistant') {
        reply = message.content;
        break;
      }
    }
    if (reply == null || reply.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ask Zero Two something first to replay her voice.'),
        ),
      );
      return;
    }
    await _speakAssistantText(reply);
  }

  Future<void> _companionSpecialEvent() async {
    String? moment;
    try {
      moment = await EmotionalMomentEngine.instance.checkForMoment();
    } catch (_) {
      moment = null;
    }
    if (moment != null && mounted) {
      _appendMessage(ChatMessage(role: 'assistant', content: moment));
      _triggerParticles('love');
      return;
    }
    _companionSendPrompt('🎉 Surprise me with something special!');
  }

  // ── Liveliness helpers ─────────────────────────────────────────────────────

  /// Picks a random surprise activity and sends it to chat
  void _fireSurpriseMe() {
    final pick =
        _surpriseActivities[DateTime.now().millisecondsSinceEpoch %
            _surpriseActivities.length];
    _textController.text = pick;
    unawaited(_handleTextInput());
  }

  /// Syncs the current PersonalityEngine mood to _currentMoodLabel
  void _updateMoodLabel() {
    try {
      final label = PersonalityEngine.instance.mood.label;
      if (mounted && label != _currentMoodLabel) {
        setState(() => _currentMoodLabel = label);
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Component', 'error: $e');
    }
  }

  /// Triggers floating particle animation based on message emotion
  void _triggerParticles(String text) {
    final tokens = context.appTokens;
    final emotion = EmotionBubbleTheme.detect(text, tokens);
    if (emotion.glowColor.alpha == 0) return; // neutral — no particles
    final emotionName = ChatController.emotionName(emotion);
    _particleKey.currentState?.trigger(emotionName);
  }

  Future<void> _copyChatMessage(ChatMessage msg) async {
    final text = msg.content.trim();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    O2Haptics.light();
    _showInAppNotificationPopup('Copied to clipboard');
  }

  Future<void> _editChatMessage(ChatMessage msg) async {
    final controller = TextEditingController(text: msg.content);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final dialogTokens = dialogContext.appTokens;
        return AlertDialog(
          backgroundColor: dialogTokens.panelElevated,
          surfaceTintColor: dialogTokens.panelElevated,
          title: Text(
            'Edit message',
            style: GoogleFonts.outfit(
              color: dialogTokens.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 5,
            minLines: 2,
            style: GoogleFonts.outfit(
              color: dialogTokens.onSurface,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: dialogTokens.panelMuted.withValues(alpha: 0.6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    final updated = result?.trim() ?? '';
    if (updated.isEmpty || updated == msg.content || !mounted) return;
    setState(() {
      final idx = _messages.indexWhere((m) => m.id == msg.id);
      if (idx != -1) _messages[idx] = _messages[idx].copyWith(content: updated);
      final pIdx = _pastMessages.indexWhere((m) => m.id == msg.id);
      if (pIdx != -1)
        _pastMessages[pIdx] = _pastMessages[pIdx].copyWith(content: updated);
    });
    unawaited(_saveMemory());
    _showInAppNotificationPopup('Message edited');
  }

  Future<void> _deleteChatMessage(ChatMessage msg) async {
    if (_isBusy) {
      _showInAppNotificationPopup('Wait for the reply to finish first');
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTokens = dialogContext.appTokens;
        return AlertDialog(
          backgroundColor: dialogTokens.panelElevated,
          surfaceTintColor: dialogTokens.panelElevated,
          title: Text(
            'Delete message?',
            style: GoogleFonts.outfit(
              color: dialogTokens.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'This message will be removed from this conversation.',
            style: GoogleFonts.outfit(
              color: dialogTokens.textSoft,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirm != true || !mounted) return;
    _cp.deleteMessages({msg.id});
    setState(() {
      _selectedMessageIds.remove(msg.id);
      if (_selectedMessageIds.isEmpty) _isMultiSelectMode = false;
    });
    await FirestoreService().saveChatHistory([
      ..._pastMessages,
      ..._messages,
    ], personaId: _chatHistoryId);
    _showInAppNotificationPopup('Message deleted');
  }

  Future<void> _shareChatMessage(ChatMessage msg) async {
    final result = await ChatFeatureHelpers.exportChatToFile(messages: [msg]);
    if (mounted) _showInAppNotificationPopup(result);
  }

  Future<void> _regenerateResponse(ChatMessage msg) async {
    if (_isBusy) {
      _showInAppNotificationPopup('Already generating a reply');
      return;
    }
    final idx = _messages.indexWhere((m) => m.id == msg.id);
    if (idx <= 0) return;
    final priorUserIdx = _messages.lastIndexWhere(
      (m) => m.role == 'user',
      idx - 1,
    );
    if (priorUserIdx == -1) {
      _showInAppNotificationPopup('No prompt to regenerate from');
      return;
    }
    if (_messages.skip(idx + 1).any((m) => m.role == 'assistant')) {
      _showInAppNotificationPopup('Only the latest reply can be regenerated');
      return;
    }
    setState(() => _messages.removeAt(idx));
    await FirestoreService().saveChatHistory([
      ..._pastMessages,
      ..._messages,
    ], personaId: _chatHistoryId);
    await _sendToApiAndReply(readOutReply: false);
  }

  Future<void> _clearConversation() async {
    if (_isBusy) {
      _showInAppNotificationPopup('Wait for the reply to finish first');
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTokens = dialogContext.appTokens;
        return AlertDialog(
          backgroundColor: dialogTokens.panelElevated,
          surfaceTintColor: dialogTokens.panelElevated,
          title: Text(
            'Clear conversation?',
            style: GoogleFonts.outfit(
              color: dialogTokens.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'All messages in this chat will be removed. This cannot be undone.',
            style: GoogleFonts.outfit(
              color: dialogTokens.textSoft,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
    if (confirm != true || !mounted) return;
    _cancelGenerationRequested = true;
    _cp.clearMessages();
    setState(() {
      _isMultiSelectMode = false;
      _selectedMessageIds.clear();
      _showScrollToBottom = false;
      _isChatSearchActive = false;
      _chatSearchQuery = '';
      _chatSearchController.clear();
    });
    await FirestoreService().saveChatHistory([], personaId: _chatHistoryId);
    _showInAppNotificationPopup('Conversation cleared');
  }

  Future<void> _exportConversation() async {
    final result = await ChatFeatureHelpers.exportChatToFile(
      messages: [..._pastMessages, ..._messages],
    );
    if (mounted) _showInAppNotificationPopup(result);
  }

  Future<void> _cycleAmbience() async {
    final current = _wallpaperBrightness;
    final next = current > 0.75
        ? 0.35
        : current > 0.4
        ? 0.7
        : 0.9;
    await _sp.setWallpaperBrightness(next);
    _showInAppNotificationPopup(
      next < 0.5
          ? 'Ambience dimmed'
          : next < 0.8
          ? 'Ambience balanced'
          : 'Ambience brightened',
    );
  }

  Future<void> _setAutoScroll(bool enabled) async {
    if (_sp.autoScrollChat == enabled) return;
    await _sp.toggleAutoScrollChat();
    if (enabled) _scrollToBottom(force: true);
    _showInAppNotificationPopup(
      enabled ? 'Auto-scroll enabled' : 'Auto-scroll disabled',
    );
  }

  Widget _buildBubble(
    BuildContext context,
    ChatMessage msg, {
    required bool isGhost,
  }) {
    return ChatBubbleRenderer(
      key: ValueKey(msg.id),
      msg: msg,
      isGhost: isGhost,
      chatFontSize: _chatFontSize,
      chatSearchQuery: _chatSearchQuery,
      selectedMessageIds: _selectedMessageIds,
      isMultiSelectMode: _isMultiSelectMode,
      onEnterMultiSelectMode: () {
        setState(() {
          _isMultiSelectMode = true;
        });
      },
      onToggleMessageSelection: (id) {
        setState(() {
          if (_selectedMessageIds.contains(id)) {
            _selectedMessageIds.remove(id);
            if (_selectedMessageIds.isEmpty) {
              _isMultiSelectMode = false;
            }
          } else {
            _selectedMessageIds.add(id);
          }
        });
      },
      onTogglePin: (message) {
        setState(() {
          final updated = message.copyWith(isPinned: !message.isPinned);
          final idx = _messages.indexWhere((m) => m.id == message.id);
          if (idx != -1) _messages[idx] = updated;
          final pIdx = _cp.pastMessages.indexWhere((m) => m.id == message.id);
          if (pIdx != -1) _cp.pastMessages[pIdx] = updated;
          if (updated.isPinned) {
            _pinnedMessages.add(updated);
            _showInAppNotificationPopup('Pinned message');
          } else {
            _pinnedMessages.removeWhere((m) => m.id == updated.id);
            _showInAppNotificationPopup('Unpinned');
          }
        });
      },
      onShowReactionPicker: _showReactionPicker,
      onShowNotification: _showInAppNotificationPopup,
      onDownloadImage: _downloadImageFromUrl,
      // L15: retry affordance for a user message whose send failed.
      onRetryFailedMessage: _retryFailedSend,
      onCopyMessage: _copyChatMessage,
      onEditMessage: _editChatMessage,
      onDeleteMessage: _deleteChatMessage,
      onShareMessage: _shareChatMessage,
      onRegenerateResponse: _regenerateResponse,
      chatImageAsset: _chatImageAsset,
      effectiveChatCustomPath: _effectiveChatCustomPath,
      imageProviderFor: _imageProviderFor,
    );
  }

  // ── Multi-select Delete Action Bar ────────────────────────────────────────
  Future<void> _deleteSelectedMessages() async {
    if (_selectedMessageIds.isEmpty) return;
    final idsToDelete = Set<String>.from(_selectedMessageIds);

    // 1. Clear selection UI state first
    setState(() {
      _selectedMessageIds.clear();
      _isMultiSelectMode = false;
    });

    // 2. Remove from provider (notifies listeners → UI rebuilds instantly)
    _cp.deleteMessages(idsToDelete);

    // 3. Sync remaining to Firebase so AI prompt context is clean
    final remaining = [..._cp.pastMessages, ..._cp.messages];
    await FirestoreService().saveChatHistory(
      remaining,
      personaId: _chatHistoryId,
    );
  }

  /// Downloads a network image to the device's Pictures/AnimeWaifu folder
  Future<void> _downloadImageFromUrl(String url) async {
    try {
      final response = await secureHttpClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200 && response.bodyBytes.length > 500) {
        // Save to app-accessible external storage
        final dir = await getApplicationDocumentsDirectory();
        final imgDir = Directory('${dir.path}/saved_images');
        if (!await imgDir.exists()) await imgDir.create(recursive: true);
        final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.png';
        final file = File('${imgDir.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);

        // Also try saving to external Pictures folder for gallery visibility
        try {
          final extDir = Platform.isAndroid
              ? Directory('/storage/emulated/0/Pictures/AnimeWaifu')
              : Directory.systemTemp;
          if (!await extDir.exists()) await extDir.create(recursive: true);
          final extFile = File('${extDir.path}/$fileName');
          await extFile.writeAsBytes(response.bodyBytes);
        } catch (e) {
          // External storage may not be accessible, app-internal save is enough
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('💾 Image saved to Pictures/AnimeWaifu!'),
              backgroundColor: Colors.green.shade700,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Failed to download image'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) AppLogger.debug('General', 'Image download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❌ Download failed: ${e.toString().split(':').first}',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildInputArea() {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final companionSettings = context.watch<CompanionQuickActionsSettings>();
    final isListening = _speechService.listening;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final navPadding = MediaQuery.paddingOf(context).bottom;
    final bottomInset = keyboardHeight > 0
        ? keyboardHeight
        : (navPadding > 0 ? navPadding + 2.0 : 8.0);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -400)
          unawaited(_launchAssistantOverlay());
      },
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.fromLTRB(0, 0, 0, bottomInset),
        child: Container(
          decoration: BoxDecoration(
            // subtle top fade divider — sexy separation from chat
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.06),
                width: 0.7,
              ),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.06),
                Colors.transparent,
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image preview — modular attachment pill
                if (_selectedImage case final img?)
                  ChatImageAttachmentPreview(
                    imageFile: img,
                    onRemove: _removeSelectedImage,
                  ),
                if (_isSpeaking || _isTtsPaused || _ttsQueue.hasPending)
                  _buildTtsPlaybackBar(primary),
                if (companionSettings.enabled)
                  CompanionQuickActionsLauncher(
                    isOpen: _companionQuickActionsOpen,
                    actions: _companionVisibleDefinitions(companionSettings),
                    registeredIds: _companionRegisteredActionIds,
                    settings: companionSettings,
                    accentColor: primary,
                    onClose: _closeCompanionQuickActions,
                    onExecute: _executeCompanionAction,
                  ),
                // BEAST input bar — perfect alignment, buttery morph
                RepaintBoundary(
                  child: PremiumChatInputBar(
                    controller: _textController,
                    focusNode: _chatFocusNode,
                    onSend: () {
                      // L19: haptic on the actual send action (the entry point
                      // for the send button), so every other trigger — quick
                      // replies, surprise-me — keeps its own feedback only.
                      if (_hapticFeedbackEnabled) O2Haptics.light();
                      unawaited(_handleTextInput());
                    },

                    onMicTap: () => unawaited(_toggleManualMic()),
                    onImagePick: () => unawaited(_pickImage()),
                    onAssistantOverlay: () =>
                        unawaited(_launchAssistantOverlay()),
                    onCompanionQuickActions: companionSettings.enabled
                        ? _toggleCompanionQuickActions
                        : null,
                    companionLauncherEnabled: companionSettings.enabled,
                    isCompanionMenuOpen:
                        companionSettings.enabled && _companionQuickActionsOpen,
                    hasImage: _selectedImage != null,
                    // Never show the listening indicator while TTS is actively
                    // speaking — the STT can be arming concurrently during the
                    // 800 ms echo-delay window but the user should not see bars
                    // animated from speaker output.
                    isListening: isListening && !_isSpeaking,
                    isThinking: _isBusy || _isSubmittingText,
                    isSpeaking: _isSpeaking,
                    soundLevelStream: _speechService.soundLevelStream,
                    accentColor: primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTtsPlaybackBar(Color accent) {
    final isPaused = _isTtsPaused || _ttsQueue.isPaused;
    final queued = _ttsQueue.queuedCount;
    final label = isPaused
        ? 'Voice paused${queued > 0 ? ' • $queued queued' : ''}'
        : queued > 0
        ? 'Speaking continuously • $queued queued'
        : 'Speaking response...';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: (isPaused ? Colors.amberAccent : accent).withValues(
              alpha: 0.45,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isPaused ? Icons.pause_circle_outline : Icons.graphic_eq_rounded,
              size: 18,
              color: isPaused ? Colors.amberAccent : accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              tooltip: isPaused ? 'Resume speech' : 'Pause speech',
              icon: Icon(
                isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 20,
                color: Colors.amberAccent,
              ),
              onPressed: () => unawaited(_pauseResumeTts()),
            ),
            const SizedBox(width: 4),
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              tooltip: 'Stop speech',
              icon: const Icon(
                Icons.stop_rounded,
                size: 20,
                color: Colors.redAccent,
              ),
              onPressed: () => unawaited(_stopTtsPlayback()),
            ),
          ],
        ),
      ),
    );
  }

  /// Triggers the floating assistant overlay popup (like Google Assistant).
  Future<void> _launchAssistantOverlay() async {
    try {
      // Check permission first before attempting to show
      if (Platform.isAndroid) {
        final canOverlay = await _assistantModeService.canDrawOverlays();
        if (!canOverlay) {
          // Show a clear dialog explaining why the permission is needed
          if (!mounted) return;
          final granted = await showChatAssistantPermissionDialog(context);
          if (granted != true) {
            // User declined — fall back to in-app mic
            if (mounted) unawaited(_toggleManualMic());
            return;
          }
          await _assistantModeService.requestOverlayPermission();
          // Give user time to grant in Settings, then re-check
          await Future.delayed(const Duration(seconds: 1));
          final nowGranted = await _assistantModeService.canDrawOverlays();
          if (!nowGranted) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Permission not granted yet. Enable "Display over other apps" in Settings, then try again.',
                  ),
                  duration: Duration(seconds: 4),
                ),
              );
              unawaited(_toggleManualMic());
            }
            return;
          }
        }
      }

      final opened = await _assistantModeService.showAssistantOverlay();
      if (opened) return;

      // Fallback: if native overlay is unavailable, start manual mic session.
      if (mounted) unawaited(_toggleManualMic());
    } catch (e, stackTrace) {
      if (kDebugMode) {
        AppLogger.debug('General', 'Error launching assistant overlay: $e');
        debugPrintStack(stackTrace: stackTrace);
      }
      if (mounted) unawaited(_toggleManualMic());
    }
  }

  // ── Notification history helpers ──────────────────────────────────────────
  void _showInAppNotificationPopup(String message) {
    if (!mounted || _isDisposed) return;
    final text = message.trim();
    if (text.isEmpty || !_isInForeground) return;

    _inAppNotifHideTimer?.cancel();
    if (mounted) {
      setState(() {
        _inAppNotifText = text;
        _showInAppNotif = true;
        _hasUnreadNotifs = true; // light up the bell badge
      });
    } else {
      _inAppNotifText = text;
      _showInAppNotif = true;
      _hasUnreadNotifs = true; // light up the bell badge
    }

    _inAppNotifHideTimer = Timer(const Duration(milliseconds: 2400), () {
      if (_isDisposed || !mounted) return;
      setState(() => _showInAppNotif = false);
      Future<void>.delayed(const Duration(milliseconds: 280), () {
        if (_isDisposed || !mounted || _showInAppNotif) return;
        setState(() => _inAppNotifText = '');
      });
    });
  }

  Future<void> _loadNotifHistory() async {
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList('notif_history') ?? [];
    if (!mounted) return;
    setState(() {
      _notifHistory = raw.map((s) {
        try {
          final decoded = jsonDecode(s);
          if (decoded is Map) {
            return Map<String, String>.from(decoded);
          }
          return {'msg': s, 'ts': ''};
        } catch (e) {
          return {'msg': s, 'ts': ''};
        }
      }).toList();
    });
  }

  Future<void> _addNotifToHistory(String message) async {
    final entry = {'msg': message, 'ts': DateTime.now().toIso8601String()};
    if (mounted) setState(() => _notifHistory.insert(0, entry));
    final prefs = PrefsCache.instance;
    final raw = prefs.getStringList('notif_history') ?? [];
    raw.insert(0, jsonEncode(entry));
    if (raw.length > 100) raw.removeLast();
    await prefs.setStringList('notif_history', raw);
  }

  // ── Nav body switcher ─────────────────────────────────────────────────────
}

// ─────────────────────────────────────────────────────────────────────────────
// Components extracted to `lib/screens/chat/chat_screen_components.dart` (Epic C6)
// Kept as type aliases for seamless backward compatibility.
// ─────────────────────────────────────────────────────────────────────────────
typedef _MiniMusicPlayerBar = ChatMiniMusicPlayerBar;

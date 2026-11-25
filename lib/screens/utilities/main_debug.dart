import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/core/api_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/ai_tools/ai_art_generator_page.dart';
import 'package:anime_waifu/screens/ai_tools/manga_translator_page.dart';
import 'package:anime_waifu/screens/games/anime_wordle_page.dart';
import 'package:anime_waifu/screens/games/boss_battle_page.dart';
import 'package:anime_waifu/screens/games/games_hub_page.dart';
import 'package:anime_waifu/screens/games/story_adventure_page.dart';
import 'package:anime_waifu/screens/games/virtual_date_page.dart';
import 'package:anime_waifu/screens/media/anime_recommender_page.dart';
import 'package:anime_waifu/screens/media/hianime_webview_page.dart';
import 'package:anime_waifu/screens/media/manga_section_page.dart';
import 'package:anime_waifu/screens/media/web_streamers_hub_page.dart';
import 'package:anime_waifu/screens/utilities/anime_section_page.dart';
import 'package:anime_waifu/screens/utilities/character_database_page.dart';
import 'package:anime_waifu/screens/utilities/gacha_page.dart';
import 'package:anime_waifu/screens/utilities/music_player_page.dart';
import 'package:anime_waifu/services/audio_voice/music_player_service.dart';
import 'package:anime_waifu/services/games_gamification/mini_game_service.dart';
import 'package:anime_waifu/services/games_gamification/quests_service.dart';
import 'package:anime_waifu/services/integrations/contacts_lookup_service.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/notifications_email/waifu_alarm_service.dart';

import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:anime_waifu/utils/load_wakeword_code.dart';
import 'package:anime_waifu/utils/stt.dart';
import 'package:anime_waifu/utils/tts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

/// Debug panel extracted from `part of main.dart` (#306).
///
/// Standalone widget — reads shared state via Provider/DI singletons and
/// receives complex actions via constructor callbacks instead of accessing
/// `_ChatHomePageState` privates.
class DebugPanel extends StatefulWidget {
  final int navIndex;
  final AppLifecycleState appLifecycleState;
  final Timer? idleTimer;
  final Future<void> Function()? onReinitWake;
  final void Function()? onTestWake;
  final void Function()? onCheckApi;
  final Future<void> Function(String)? onSpeakText;
  final void Function()? onStopTts;
  final Future<void> Function()? onSendProactive;
  final void Function(String)? onShowInAppNotif;
  final Future<void> Function()? onClearNotifHistory;
  final Future<void> Function()? onTriggerIdle;
  final Future<void> Function()? onClearChat;
  final Future<void> Function()? onRefreshMemory;

  const DebugPanel({
    super.key,
    this.navIndex = 6,
    this.appLifecycleState = AppLifecycleState.resumed,
    this.idleTimer,
    this.onReinitWake,
    this.onTestWake,
    this.onCheckApi,
    this.onSpeakText,
    this.onStopTts,
    this.onSendProactive,
    this.onShowInAppNotif,
    this.onClearNotifHistory,
    this.onTriggerIdle,
    this.onClearChat,
    this.onRefreshMemory,
  });

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel> {
  static const int _maxConversationMessages = 50;
  static const int _maxPayloadMessages = 20;

  SettingsProvider get _sp => context.read<SettingsProvider>();
  ChatProvider get _cp => context.read<ChatProvider>();
  VoiceProvider get _vp => context.read<VoiceProvider>();

  SpeechService get _speechService => di.sl<SpeechService>();
  TtsService get _ttsService => di.sl<TtsService>();
  WakeWordService get _wakeWordService => WakeWordService();

  bool get _wakeWordReady => _vp.wakeWordReady;
  bool get _wakeInitInProgress => _vp.wakeInitInProgress;
  bool get _wakeWordEnabledByUser => _vp.wakeWordEnabledByUser;
  bool get _isAutoListening => _vp.isAutoListening;
  bool get _isManualMicSession => _vp.isManualMicSession;
  bool get _assistantModeEnabled => _vp.assistantModeEnabled;
  bool get _suspendWakeWord => _vp.suspendWakeWord;
  bool get _pendingReplyDispatch => _vp.pendingReplyDispatch;
  bool get _pendingReplyNeedsVoice => _vp.pendingReplyNeedsVoice;

  bool get _isBusy => _cp.isBusy;
  bool get _isSpeaking => _cp.isSpeaking;
  String get _apiKeyStatus => _cp.apiKeyStatus;
  String get _selectedPersona => _cp.selectedPersona;
  bool get _sleepModeEnabled => _cp.sleepModeEnabled;
  String get _cachedMemoryBlock => _cp.cachedMemoryBlock;
  bool get _isChatSearchActive => _cp.isChatSearchActive;
  List<Map<String, String>> get _notifHistory => _cp.notifHistory;
  bool get _showInAppNotif => _cp.showInAppNotif;
  bool get _proactiveEnabled => _cp.proactiveEnabled;
  bool get _proactiveRandomEnabled => _cp.proactiveRandomEnabled;
  int get _proactiveIntervalSeconds => _cp.proactiveIntervalSeconds;
  int get _idleDurationSeconds => _cp.idleDurationSeconds;
  bool get _idleTimerEnabled => _cp.idleTimerEnabled;
  bool get _idleBlockedUntilUserMessage => _cp.idleBlockedUntilUserMessage;
  int get _userMessageCount => _cp.userMessageCount;
  List<ChatMessage> get _messages => _cp.messages;
  dynamic get _selectedImage => _cp.selectedImage;
  bool get _isSleepTime => _cp.isSleepTime;

  bool get _liteModeEnabled => _sp.liteModeEnabled;
  bool get _notificationsAllowed => _sp.notificationsAllowed;
  bool get _dualVoiceEnabled => _sp.dualVoiceEnabled;
  String get _dualVoiceSecondary => _sp.dualVoiceSecondary;
  int get _dualVoiceTurn => _sp.dualVoiceTurn;
  String get _selectedOutfit => _sp.selectedOutfit;
  bool get _chatImageFromSystem => _sp.chatImageFromSystem;
  bool get _appIconFromCustom => _sp.appIconFromCustom;
  bool get _showMessageTimestamps => _sp.showMessageTimestamps;
  bool get _hapticFeedbackEnabled => _sp.hapticFeedbackEnabled;
  bool get _autoScrollChat => _sp.autoScrollChat;
  String get _responseLengthMode => _sp.responseLengthMode;
  String get _chatTextSize => _sp.chatTextSize;
  String get _devApiKeyOverride => _sp.devApiKeyOverride;
  String get _devModelOverride => _sp.devModelOverride;
  String get _devApiUrlOverride => _sp.devApiUrlOverride;
  String get _devSystemQuery => _sp.devSystemQuery;
  String get _devTtsVoiceOverride => _sp.devTtsVoiceOverride;
  String get _devWakeKeyOverride => _sp.devWakeKeyOverride;

  Timer? get _idleTimer => widget.idleTimer;
  int get _navIndex => widget.navIndex;
  AppLifecycleState get _appLifecycleState => widget.appLifecycleState;
  bool get _isInForeground =>
      widget.appLifecycleState == AppLifecycleState.resumed;
  bool get _backgroundWakeEnabled => true;

  void updateState(void Function() fn) {
    if (mounted) setState(fn);
  }

  Future<void> _initWakeWord() async {
    if (widget.onReinitWake != null) {
      await widget.onReinitWake!();
      if (mounted) setState(() {});
      return;
    }
  }

  void _checkApiKey() {
    if (widget.onCheckApi != null) {
      widget.onCheckApi!();
      return;
    }
    final key = _devApiKeyOverride.trim().isNotEmpty
        ? _devApiKeyOverride
        : ((const bool.hasEnvironment('API_KEY')
                ? const String.fromEnvironment('API_KEY')
                : null) ??
            ApiConfig.fallbackApiKey);
    final nextStatus = key.isNotEmpty ? 'Systems Online' : 'API Key Error';
    if (_apiKeyStatus == nextStatus) return;
    _cp.apiKeyStatus = nextStatus;
  }

  Future<void> _clearMemory() async {
    if (widget.onClearChat != null) {
      await widget.onClearChat!();
      return;
    }
    _cp.clearMessages();
    if (mounted) setState(() {});
  }

  Future<void> _clearNotifHistory() async {
    if (widget.onClearNotifHistory != null) {
      await widget.onClearNotifHistory!();
      if (mounted) setState(() {});
      return;
    }
    if (!mounted) return;
    setState(() => _notifHistory.clear());
    await PrefsCache.instance.remove('notif_history');
  }

  Future<void> _sendProactiveBackgroundNotification() async {
    if (widget.onSendProactive != null) {
      await widget.onSendProactive!();
      return;
    }
  }

  void _showInAppNotificationPopup(String message) {
    if (widget.onShowInAppNotif != null) {
      widget.onShowInAppNotif!(message);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _onIdleTimeout() async {
    if (widget.onTriggerIdle != null) {
      await widget.onTriggerIdle!();
      return;
    }
  }

  Future<void> _refreshMemoryCache() async {
    if (widget.onRefreshMemory != null) {
      await widget.onRefreshMemory!();
      if (mounted) setState(() {});
      return;
    }
    final block = await MemoryService.buildMemoryPromptBlock();
    if (!mounted) return;
    setState(() => _cp.cachedMemoryBlock = block);
  }

  Future<void> _speakAssistantText(String text) async {
    if (widget.onSpeakText != null) {
      await widget.onSpeakText!(text);
      return;
    }
    await _ttsService.speak(text);
  }

  void _stopTts() {
    if (widget.onStopTts != null) {
      widget.onStopTts!();
      return;
    }
    _ttsService.stop();
  }

  Future<void> _toggleShowTimestamps() => _sp.toggleShowTimestamps();
  Future<void> _toggleHapticFeedback() => _sp.toggleHapticFeedback();
  Future<void> _toggleAutoScrollChat() => _sp.toggleAutoScrollChat();
  Future<void> _setResponseLength(String mode) => _sp.setResponseLength(mode);
  Future<void> _setChatTextSize(String size) => _sp.setChatTextSize(size);
  Future<void> _setSleepMode(bool v) async {
    _cp.sleepModeEnabled = v;
    await PrefsCache.instance.setBool('sleep_mode_enabled_v1', v);
    if (mounted) setState(() {});
  }

  Future<void> _setPersona(String persona) async {
    try {
      await WaifuProfileApplier.apply(context, persona);
    } catch (_) {
      _cp.selectedPersona = persona;
      await PrefsCache.instance.setString('selected_persona_v1', persona);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return _buildDebugPage();
  }
  // ── Page: Debug ──────────────────────────────────────────────────────────────

  Widget _buildDebugPage() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top + 60),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            child: Text(
              'DEBUG PANEL' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'All features — live status & quick tests' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: _buildDebugHero(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── FEATURE STATUS ──────────────────────────────────────────
                  _debugSectionLabel('FEATURE STATUS'),
                  const SizedBox(height: 10),

                  _debugStatusCard(
                    label: 'Wake Word Engine (ONNX)',
                    status: _wakeWordReady
                        ? 'Ready'
                        : _wakeInitInProgress
                        ? 'Initializing...'
                        : 'Offline',
                    color: _wakeWordReady
                        ? Colors.greenAccent
                        : _wakeInitInProgress
                        ? Colors.orangeAccent
                        : Colors.grey,
                    icon: Icons.hearing,
                    extra:
                        'Enabled: $_wakeWordEnabledByUser | Running: ${_wakeWordService.isRunning}',
                  ),

                  _debugStatusCard(
                    label: 'STT (Microphone)',
                    status: _speechService.listening ? 'Listening' : 'Idle',
                    color: _speechService.listening
                        ? Colors.greenAccent
                        : Colors.white.withValues(alpha: 0.54),
                    icon: Icons.mic,
                    extra:
                        'Auto Listen: $_isAutoListening | Manual: $_isManualMicSession',
                  ),

                  _debugStatusCard(
                    label: 'TTS (Voice)',
                    status: _isSpeaking ? 'Speaking' : 'Idle',
                    color: _isSpeaking
                        ? Colors.orangeAccent
                        : Colors.white.withValues(alpha: 0.54),
                    icon: Icons.volume_up_outlined,
                    extra:
                        'Voice: ${_devTtsVoiceOverride.isNotEmpty ? _devTtsVoiceOverride : "aisha"} | Dual: $_dualVoiceEnabled',
                  ),

                  _debugStatusCard(
                    label: 'AI / API',
                    status: _apiKeyStatus,
                    color: _apiKeyStatus == 'Systems Online'
                        ? Colors.greenAccent
                        : Colors.redAccent,
                    icon: Icons.cloud_outlined,
                    extra:
                        'Model: ${_devModelOverride.isNotEmpty ? _devModelOverride : "openai/gpt-oss-120b"} | Busy: $_isBusy',
                  ),

                  _debugStatusCard(
                    label: 'Notifications',
                    status: _notificationsAllowed ? 'Allowed' : 'Blocked',
                    color: _notificationsAllowed
                        ? Colors.greenAccent
                        : Colors.redAccent,
                    icon: Icons.notifications_active_outlined,
                    extra:
                        'In-App: ${_showInAppNotif ? "Visible" : "Hidden"} | History: ${_notifHistory.length} items',
                  ),

                  _debugStatusCard(
                    label: 'Background Assistant',
                    status: _assistantModeEnabled ? 'Running' : 'Stopped',
                    color: _assistantModeEnabled
                        ? Colors.greenAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.hearing_outlined,
                    extra:
                        'Foreground: $_isInForeground | Wake BG: $_backgroundWakeEnabled',
                  ),

                  _debugStatusCard(
                    label: 'Wife Mode (Proactive)',
                    status: _proactiveEnabled ? 'Active' : 'Disabled',
                    color: _proactiveEnabled
                        ? tokens.glowColor
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.favorite,
                    extra:
                        'Mode: ${_proactiveRandomEnabled ? "Random" : "Manual interval ${_proactiveIntervalSeconds}s"}',
                  ),

                  _debugStatusCard(
                    label: 'Idle Timer',
                    status: _idleTimer?.isActive == true
                        ? 'Active'
                        : 'Inactive',
                    color: _idleTimer?.isActive == true
                        ? Colors.greenAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.timer_outlined,
                    extra:
                        'Timeout: ${_idleDurationSeconds}s | Enabled: $_idleTimerEnabled | Blocked: $_idleBlockedUntilUserMessage',
                  ),

                  _debugStatusCard(
                    label: 'Dual Voice',
                    status: _dualVoiceEnabled ? 'Enabled' : 'Disabled',
                    color: _dualVoiceEnabled
                        ? Colors.cyanAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.record_voice_over_outlined,
                    extra:
                        'Secondary: $_dualVoiceSecondary | Turn: $_dualVoiceTurn',
                  ),

                  _debugStatusCard(
                    label: 'Lite Mode',
                    status: _liteModeEnabled ? 'On' : 'Off',
                    color: _liteModeEnabled
                        ? Colors.amberAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.speed_outlined,
                    extra: 'Reduces animations and background effects',
                  ),

                  _debugStatusCard(
                    label: 'Outfit Picker',
                    status: _selectedOutfit.split('/').last,
                    color: Colors.purpleAccent,
                    icon: Icons.image_outlined,
                    extra:
                        'Custom chat: ${_chatImageFromSystem ? "Yes" : "No"} | Custom icon: ${_appIconFromCustom ? "Yes" : "No"}',
                  ),

                  _debugStatusCard(
                    label: 'Chat Memory',
                    status:
                        '${_messages.length} / $_maxConversationMessages msgs',
                    color: _messages.isEmpty ? Colors.grey : Colors.greenAccent,
                    icon: Icons.chat_bubble_outline,
                    extra:
                        'User msgs: $_userMessageCount | Payload cap: $_maxPayloadMessages',
                  ),

                  _debugStatusCard(
                    label: 'Wake Word Suspend',
                    status: _suspendWakeWord ? 'Suspended' : 'Running',
                    color: _suspendWakeWord
                        ? Colors.orangeAccent
                        : Colors.greenAccent,
                    icon: Icons.pause_circle_outline,
                    extra:
                        'Pending reply: $_pendingReplyDispatch | Needs voice: $_pendingReplyNeedsVoice',
                  ),

                  _debugStatusCard(
                    label: 'App Lifecycle',
                    status: _appLifecycleState.name.toUpperCase(),
                    color: _appLifecycleState == AppLifecycleState.resumed
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                    icon: Icons.phone_android_outlined,
                    extra: 'Nav tab index: $_navIndex',
                  ),

                  _debugStatusCard(
                    label: 'New Settings',
                    status:
                        'Timestamps: ${_showMessageTimestamps ? "On" : "Off"}',
                    color: _showMessageTimestamps
                        ? Colors.greenAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.access_time_outlined,
                    extra:
                        'Haptic: ${_hapticFeedbackEnabled ? "On" : "Off"} | Auto-Scroll: ${_autoScrollChat ? "On" : "Off"}',
                  ),

                  _debugStatusCard(
                    label: 'Response Length',
                    status: _responseLengthMode,
                    color: _responseLengthMode == 'Detailed'
                        ? Colors.cyanAccent
                        : _responseLengthMode == 'Short'
                        ? Colors.amberAccent
                        : Colors.white.withValues(alpha: 0.54),
                    icon: Icons.short_text,
                    extra:
                        'Chat Text Size: $_chatTextSize | Mode wired into system prompt',
                  ),

                  _debugStatusCard(
                    label: 'Dev Config Overrides',
                    status:
                        (_devApiKeyOverride.isNotEmpty ||
                            _devModelOverride.isNotEmpty ||
                            _devApiUrlOverride.isNotEmpty ||
                            _devSystemQuery.isNotEmpty)
                        ? 'Overrides Active'
                        : 'Using Defaults',
                    color:
                        (_devApiKeyOverride.isNotEmpty ||
                            _devModelOverride.isNotEmpty ||
                            _devApiUrlOverride.isNotEmpty ||
                            _devSystemQuery.isNotEmpty)
                        ? Colors.orangeAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.tune_rounded,
                    extra:
                        'TTS: ${_devTtsVoiceOverride.isNotEmpty ? _devTtsVoiceOverride : "default"} | Wake: ${_devWakeKeyOverride.isNotEmpty ? "Custom" : "Default"}',
                  ),

                  _debugStatusCard(
                    label: 'Video Player',
                    status: 'Available',
                    color: Colors.tealAccent,
                    icon: Icons.play_circle_outline,
                    extra:
                        'Episodes: ready | Landscape: supported | Speed cycle: enabled',
                  ),

                  _debugStatusCard(
                    label: 'AI Persona',
                    status: _selectedPersona,
                    color: tokens.glowColor,
                    icon: Icons.theater_comedy_rounded,
                    extra: 'Affects system prompt greeting + tone',
                  ),

                  _debugStatusCard(
                    label: 'Sleep Mode',
                    status: _sleepModeEnabled ? 'Enabled' : 'Disabled',
                    color: _sleepModeEnabled
                        ? Colors.indigoAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.nightlight_round,
                    extra: _isSleepTime
                        ? '🌙 Currently in sleep window (midnight–7AM) — TTS muted'
                        : 'Not in sleep window right now',
                  ),

                  _debugStatusCard(
                    label: 'Memory Service',
                    status: _cachedMemoryBlock.isEmpty ? 'Empty' : 'Has facts',
                    color: _cachedMemoryBlock.isEmpty
                        ? Colors.white.withValues(alpha: 0.38)
                        : Colors.purpleAccent,
                    icon: Icons.psychology_rounded,
                    extra: 'Facts injected into system prompt each request',
                  ),

                  _debugStatusCard(
                    label: 'Image Attach (Vision)',
                    status: _selectedImage != null
                        ? 'Image selected'
                        : 'No image',
                    color: _selectedImage != null
                        ? Colors.orangeAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.image_outlined,
                    extra: _selectedImage != null
                        ? 'Path: ${_selectedImage!.path.split('/').last}'
                        : 'Tap 📎 in chat input to attach',
                  ),

                  _debugStatusCard(
                    label: 'API Key Rotation',
                    status: 'Round-robin active',
                    color: Colors.greenAccent,
                    icon: Icons.vpn_key_rounded,
                    extra: 'Comma-separate up to 5 keys in .env API_KEY field',
                  ),

                  _debugStatusCard(
                    label: 'Weather API',
                    status: WeatherService.isConfigured
                        ? 'Configured ✅'
                        : 'Key missing ❌',
                    color: WeatherService.isConfigured
                        ? Colors.greenAccent
                        : Colors.redAccent,
                    icon: Icons.cloud_outlined,
                    extra: WeatherService.isConfigured
                        ? 'OPENWEATHER_API_KEY set in .env'
                        : 'Add OPENWEATHER_API_KEY to .env file',
                  ),

                  // ── NEW FEATURES STATUS ────────────────────────────────────
                  _debugStatusCard(
                    label: '🎵 Music Player',
                    status: MusicPlayerService().currentSong.value != null
                        ? (MusicPlayerService().isPlaying.value
                              ? 'Playing'
                              : 'Paused')
                        : 'Idle',
                    color: MusicPlayerService().isPlaying.value
                        ? Colors.purpleAccent
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.music_note_rounded,
                    extra: MusicPlayerService().currentSong.value != null
                        ? 'Now: ${MusicPlayerService().currentSong.value!.title}'
                        : 'Library: ${MusicPlayerService().songList.value.length} songs loaded',
                  ),

                  _debugStatusCard(
                    label: '⏰ Waifu Alarm',
                    status: 'Ready',
                    color: Colors.orangeAccent,
                    icon: Icons.alarm_rounded,
                    extra:
                        'Say "Wake me up at 7 AM" to set. android_alarm_manager_plus',
                  ),

                  _debugStatusCard(
                    label: '📞 Contacts Lookup',
                    status: 'Available',
                    color: Colors.greenAccent,
                    icon: Icons.contacts_rounded,
                    extra:
                        'Say "Who is [name]?" — requires READ_CONTACTS permission',
                  ),

                  _debugStatusCard(
                    label: '🖼️ AI Drawing',
                    status: 'Online',
                    color: Colors.cyanAccent,
                    icon: Icons.auto_fix_high_rounded,
                    extra:
                        'Say "Draw me a cat" — Uses Pollinations.ai (no API key needed)',
                  ),

                  _debugStatusCard(
                    label: '🎮 Mini-Games',
                    status: MiniGameService.hasPendingTTT()
                        ? 'Tic-Tac-Toe Active'
                        : 'Ready',
                    color: MiniGameService.hasPendingTTT()
                        ? Colors.amberAccent
                        : Colors.white.withValues(alpha: 0.54),
                    icon: Icons.games_rounded,
                    extra: 'Rock-Paper-Scissors · Tic-Tac-Toe · Anime Trivia',
                  ),

                  _debugStatusCard(
                    label: '🔎 Chat Search',
                    status: _isChatSearchActive ? 'Active' : 'Hidden',
                    color: _isChatSearchActive
                        ? Colors.blue
                        : Colors.white.withValues(alpha: 0.38),
                    icon: Icons.search_rounded,
                    extra: 'Tap SEARCH chip in chat header to activate',
                  ),

                  _debugStatusCard(
                    label: '⚔️ Quests Service',
                    status: 'Active',
                    color: tokens.glowColor,
                    icon: Icons.flag_circle_outlined,
                    extra:
                        'Total daily quests: ${QuestsService.instance.dailyQuests.length}',
                  ),

                  _debugStatusCard(
                    label: '📱 Home Widgets',
                    status: 'Active',
                    color: Colors.lightBlueAccent,
                    icon: Icons.widgets_rounded,
                    extra:
                        'Real-time data pushing enabled via HomeWidgetService',
                  ),

                  _debugStatusCard(
                    label: '💾 Local Storage',
                    status: _sp.backgroundHealthScore >= 80
                        ? 'Healthy'
                        : _sp.backgroundHealthScore >= 50
                        ? 'Warning'
                        : 'Needs Check',
                    color: _sp.backgroundHealthScore >= 80
                        ? Colors.lightGreenAccent
                        : _sp.backgroundHealthScore >= 50
                        ? Colors.amberAccent
                        : Colors.redAccent,
                    icon: Icons.storage_rounded,
                    extra:
                        'Background health: ${_sp.backgroundHealthScore}/100 · Use cleanup actions to keep cache + temp usage compact',
                  ),

                  _debugStatusCard(
                    label: '🧹 Storage Maintenance',
                    status: 'Daily',
                    color: Colors.tealAccent,
                    icon: Icons.cleaning_services_outlined,
                    extra: 'Auto cache maintenance runs once every 24 hours',
                  ),

                  _debugStatusCard(
                    label: '🛠️ Build Compiler Notes',
                    status: 'Safe',
                    color: Colors.greenAccent,
                    icon: Icons.verified_user_rounded,
                    extra:
                        'Android intent warnings (-Xlint:unchecked) are harmless library notices',
                  ),

                  const SizedBox(height: 20),

                  // ── ACTION BUTTONS ──────────────────────────────────────────
                  _debugSectionLabel('TESTS & ACTIONS'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Wake Word
                      _debugActionBtn(
                        'Test Wake',
                        Icons.record_voice_over,
                        () => _testTriggerWakeWord(),
                      ),
                      _debugActionBtn(
                        'Reinit Wake',
                        Icons.refresh,
                        () => _initWakeWord(),
                      ),
                      _debugActionBtn(
                        'Wake Debug',
                        Icons.bug_report,
                        () => Navigator.pushNamed(context, '/wake-debug'),
                      ),

                      // System Tests
                      _debugActionBtn(
                        'Simulate Exception',
                        Icons.warning_amber_rounded,
                        () => throw Exception(
                          'Simulated test exception from Debug page',
                        ),
                      ),
                      _debugActionBtn(
                        'Trigger Battery Intent',
                        Icons.battery_alert_rounded,
                        () async {
                          try {
                            await const MethodChannel(
                              'anime_waifu/assistant_mode',
                            ).invokeMethod('triggerBatteryIntent');
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Battery intent error: $e' /* TODO(i18n): extract string */,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),

                      // TTS
                      _debugActionBtn(
                        'Test TTS',
                        Icons.volume_up,
                        () => _speakAssistantText(
                          'Hello Darling, all systems online!' /* TODO(i18n): extract string */,
                        ),
                      ),
                      _debugActionBtn(
                        'Stop TTS',
                        Icons.volume_off,
                        () => _stopTts(),
                      ),

                      // API
                      _debugActionBtn(
                        'Check API',
                        Icons.cloud_done_outlined,
                        () async {
                          _checkApiKey();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'API: $_apiKeyStatus' /* TODO(i18n): extract string */,
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),

                      // Notifications
                      _debugActionBtn(
                        'Test Notif',
                        Icons.notifications_active,
                        () => _sendProactiveBackgroundNotification(),
                      ),
                      _debugActionBtn('Quick Test Notif', Icons.bolt_rounded, () {
                        final testMessages = [
                          'Miss me, ${WaifuProfiles.currentPetName}? 💕',
                          '${WaifuProfiles.currentPetName}, come back to me~',
                          'I\'m waiting for you~ 🌸',
                          'Don\'t forget about me, okay? 😤',
                        ];
                        final msg =
                            testMessages[DateTime.now().millisecond %
                                testMessages.length];
                        updateState(() {
                          _notifHistory.insert(0, {
                            'msg': msg,
                            'ts': DateTime.now().toIso8601String(),
                          });
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                Icon(
                                  Icons.notifications_active,
                                  color: tokens.glowColor,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Test notification added!' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(fontSize: 12),
                                ),
                              ],
                            ),
                            backgroundColor: Colors.black87,
                            duration: const Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }),
                      _debugActionBtn(
                        'Show In-App Notif',
                        Icons.announcement_outlined,
                        () => _showInAppNotificationPopup(
                          'Test in-app notification!',
                        ),
                      ),
                      _debugActionBtn(
                        'Clear Notif History',
                        Icons.delete_sweep_outlined,
                        () => _clearNotifHistory(),
                      ),

                      // Idle / Proactive
                      _debugActionBtn(
                        'Send Wife Msg',
                        Icons.favorite,
                        () => _sendProactiveBackgroundNotification(),
                      ),
                      _debugActionBtn(
                        'Trigger Idle',
                        Icons.timer,
                        () => _onIdleTimeout(),
                      ),

                      // Memory
                      _debugActionBtn(
                        'Clear Chat',
                        Icons.delete_outline,
                        () => unawaited(_clearMemory()),
                      ),

                      // New Settings Quick Actions
                      _debugActionBtn(
                        'Toggle Timestamps',
                        Icons.access_time,
                        () => _toggleShowTimestamps(),
                      ),
                      _debugActionBtn(
                        'Toggle Haptics',
                        Icons.vibration,
                        () => _toggleHapticFeedback(),
                      ),
                      _debugActionBtn(
                        'Toggle Auto-Scroll',
                        Icons.vertical_align_bottom,
                        () => _toggleAutoScrollChat(),
                      ),
                      _debugActionBtn(
                        'Cycle Response Length',
                        Icons.short_text,
                        () {
                          final modes = ['Normal', 'Short', 'Detailed'];
                          final next =
                              modes[(modes.indexOf(_responseLengthMode) + 1) %
                                  modes.length];
                          _setResponseLength(next);
                        },
                      ),
                      _debugActionBtn('Cycle Text Size', Icons.text_fields, () {
                        final sizes = ['Medium', 'Small', 'Large'];
                        final next =
                            sizes[(sizes.indexOf(_chatTextSize) + 1) %
                                sizes.length];
                        _setChatTextSize(next);
                      }),
                      _debugActionBtn('Quick Test Notif', Icons.bolt_rounded, () {
                        updateState(() {
                          _notifHistory.insert(0, {
                            'msg': 'Debug test: System check-in complete! 💕',
                            'ts': DateTime.now().toIso8601String(),
                          });
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Test notification injected' /* TODO(i18n): extract string */,
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }),
                      // Feature Tests
                      _debugActionBtn(
                        'Test Weather',
                        Icons.cloud_rounded,
                        () async {
                          final result = await WeatherService.getWeather(
                            'Bhubaneswar',
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(result),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        'Toggle Sleep Mode',
                        Icons.nightlight_round,
                        () => _setSleepMode(!_sleepModeEnabled),
                      ),
                      _debugActionBtn(
                        'Cycle Persona',
                        Icons.theater_comedy_rounded,
                        () {
                          final personas = [
                            'Default',
                            'Tsundere',
                            'Shy',
                            'Yandere',
                          ];
                          final next =
                              personas[(personas.indexOf(_selectedPersona) +
                                      1) %
                                  personas.length];
                          _setPersona(next);
                        },
                      ),
                      _debugActionBtn(
                        'Refresh Memory',
                        Icons.psychology_rounded,
                        () async {
                          await _refreshMemoryCache();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  _cachedMemoryBlock.isEmpty
                                      ? 'Memory empty'
                                      : 'Memory refreshed: ${_cachedMemoryBlock.length} chars',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        'Reset Dev Config',
                        Icons.settings_backup_restore,
                        () {
                          updateState(() {
                            _sp.devApiKeyOverride = '';
                            _sp.devModelOverride = '';
                            _sp.devApiUrlOverride = '';
                            _sp.devSystemQuery = '';
                            _sp.devTtsVoiceOverride = '';
                            _sp.devTtsApiKeyOverride = '';
                            _sp.devTtsModelOverride = '';
                            _sp.devWakeKeyOverride = '';
                            _sp.devBrevoApiKeyOverride = '';
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Dev config reset to defaults' /* TODO(i18n): extract string */,
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),

                      // ── NEW FEATURE TESTS ─────────────────────────────────
                      _debugActionBtn(
                        '🎵 Play Music',
                        Icons.play_arrow_rounded,
                        () async {
                          final svc = MusicPlayerService();
                          await svc.init();
                          if (svc.songList.value.isNotEmpty) {
                            await svc.playSongAt(0);
                            if (mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MusicPlayerPage(),
                                ),
                              );
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'No local music found on device' /* TODO(i18n): extract string */,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                      _debugActionBtn(
                        '⏸️ Pause Music',
                        Icons.pause_rounded,
                        () => MusicPlayerService().playPause(),
                      ),
                      _debugActionBtn(
                        '🖼️ Test Draw',
                        Icons.auto_fix_high,
                        () async {
                          final imgRes = await ImageGenService.generateImage(
                            'anime cat girl',
                          );
                          if (mounted) {
                            final msg = imgRes != null
                                ? '✅ Image generated (${imgRes.bytes.length} bytes)'
                                : '❌ Generation failed';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        '📞 Test Contacts',
                        Icons.contacts,
                        () async {
                          final result =
                              await ContactsLookupService.findContact('John');
                          if (mounted) {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(result)));
                          }
                        },
                      ),
                      _debugActionBtn('⏰ Test Alarm', Icons.alarm, () async {
                        final t = DateTime.now().add(
                          const Duration(minutes: 1),
                        );
                        final result = await WaifuAlarmService.setAlarm(
                          t,
                          WaifuProfiles.current.name,
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(result)));
                        }
                      }),
                      _debugActionBtn('🎮 RPS Game', Icons.sports_esports, () {
                        final r = MiniGameService.playRPS('rock');
                        if (mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(r.toString())));
                        }
                      }),
                      _debugActionBtn('🎮 Trivia', Icons.quiz_rounded, () {
                        final q = MiniGameService.getNextTrivia();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(q),
                              duration: const Duration(seconds: 5),
                            ),
                          );
                        }
                      }),
                      _debugActionBtn(
                        '📱 Refresh Widgets',
                        Icons.sync_rounded,
                        () async {
                          await HomeWidgetService.forceUpdateAll();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Sent force-refresh to all Android widgets!' /* TODO(i18n): extract string */,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        '💾 Check Storage',
                        Icons.data_object_rounded,
                        () async {
                          final prefs = PrefsCache.instance;
                          final keys = prefs.getKeys().length;
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Preferences: $keys total keys stored in memory' /* TODO(i18n): extract string */,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        '🧹 Quick Cleanup',
                        Icons.cleaning_services_outlined,
                        () async {
                          await _runQuickStorageCleanup();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Quick cleanup complete' /* TODO(i18n): extract string */,
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        '🗑️ Deep Cleanup',
                        Icons.delete_sweep_outlined,
                        () async {
                          await _runDeepStorageCleanup();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Deep cleanup complete' /* TODO(i18n): extract string */,
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                      _debugActionBtn(
                        '⚔️ Boss Battles',
                        Icons.sports_martial_arts_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BossBattlePage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🧩 Anime Wordle',
                        Icons.grid_on_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AnimeWordlePage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🎴 Gacha Cards',
                        Icons.style_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const GachaPage()),
                        ),
                      ),
                      _debugActionBtn(
                        '🇯🇵 Manga Translate',
                        Icons.translate_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MangaTranslatorPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🎨 AI Art Gen',
                        Icons.brush_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AiArtGeneratorPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🎥 Streamers Hub',
                        Icons.live_tv_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WebStreamersHubPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '📺 Anime Section',
                        Icons.movie_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AnimeSectionPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '📚 Manga Section',
                        Icons.menu_book_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MangaSectionPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🕸️ HiAnime Web',
                        Icons.language_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HiAnimeWebviewPage(
                              source: AnimeWebSource.hianime,
                            ),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🎯 Anime Recommender',
                        Icons.recommend_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AnimeRecommenderPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '🎮 Minigames Hub',
                        Icons.videogame_asset_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const GamesHubPage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '📖 Story Adventure',
                        Icons.auto_stories_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StoryAdventurePage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '💖 Virtual Date',
                        Icons.favorite_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const VirtualDatePage(),
                          ),
                        ),
                      ),
                      _debugActionBtn(
                        '👥 Character DB',
                        Icons.recent_actors_rounded,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CharacterDatabasePage(
                              animeId: '1',
                              animeTitle: 'Cowboy Bebop',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _debugSectionLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.outfit(
        color: Colors.white.withValues(alpha: 0.38),
        fontSize: 11,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildDebugHero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: double.infinity,
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              WaifuProfiles.current.debugGif,
              cacheWidth: 300,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.low,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.65),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'System Monitor' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${_messages.length} msgs · ${_notifHistory.length} notifs · API: $_apiKeyStatus' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 11,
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

  Widget _debugStatusCard({
    required String label,
    required String status,
    required Color color,
    required IconData icon,
    String? extra,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (extra != null)
                  Text(
                    extra,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              status,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _debugActionBtn(String label, IconData icon, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: Colors.white.withValues(alpha: 0.54),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _testTriggerWakeWord() {
    if (widget.onTestWake != null) {
      widget.onTestWake!();
      return;
    }
    _wakeWordService.testTriggerByIndex(0);
  }

  Future<void> _runQuickStorageCleanup() async {
    final cacheManager = ImageCacheManager();
    await cacheManager.initialize();
    cacheManager.cleanupExpiredCache();
    cacheManager.clearMemoryCache();
  }

  Future<void> _runDeepStorageCleanup() async {
    final cacheManager = ImageCacheManager();
    await cacheManager.initialize();
    await cacheManager.clearAllCaches();
    final tempDir = await getTemporaryDirectory();
    final entities = tempDir.listSync(recursive: false, followLinks: false);
    for (final entity in entities) {
      try {
        entity.deleteSync(recursive: true);
      } catch (e) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[Debug] Temp cleanup delete failed: $e');
      }
    }
  }
}

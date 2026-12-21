import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:anime_waifu/services/ai/nvidia_nim_service.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'dart:io';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/router/app_router.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/core/settings/settings_search_catalog.dart';
import 'package:anime_waifu/core/settings/settings_search_registry.dart';
import 'package:anime_waifu/core/image_cache_manager.dart';
import 'package:anime_waifu/utils/full_bleed_image_resolution.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_settings_section.dart';
import 'package:anime_waifu/screens/utilities/dashboard_page.dart';
import 'package:anime_waifu/screens/utilities/mail_dashboard_page.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/screens/utilities/edge_voice_picker_page.dart';
import 'package:anime_waifu/screens/utilities/advanced_settings_page.dart';
import 'package:anime_waifu/screens/utilities/gacha_page.dart';
import 'package:anime_waifu/screens/utilities/quests_page.dart';
import 'package:anime_waifu/screens/wellness/mood_tracker_page.dart';
import 'package:anime_waifu/screens/utilities/secret_notes_page.dart';
import 'package:anime_waifu/screens/utilities/image_pack_page.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/screens/utilities/music_player_page.dart';
import 'package:anime_waifu/screens/utilities/theme_accent_page.dart';
import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/integrations/call_monitor_service.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/services/memory_context/memory_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:anime_waifu/services/utilities_core/home_widget_service.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;
import 'package:anime_waifu/core/di/service_locator.dart' as di;
import 'package:anime_waifu/utils/tts.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';
import 'package:anime_waifu/services/launcher/launcher_selection_helper.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Settings page extracted from `part of` anti-pattern (#306).
///
/// Standalone widget — reads shared state via Provider and receives navigation
/// via constructor params instead of accessing `_ChatHomePageState` privates.
class SettingsPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  final Future<void> Function()? onToggleWakeWord;
  final Future<void> Function()? onToggleAssistantMode;
  final Future<void> Function()? onToggleProactiveMode;
  final Future<void> Function()? onToggleIdleTimer;
  final Future<void> Function()? onToggleLiteMode;
  final Future<void> Function()? onToggleAppLock;
  final Future<void> Function()? onGrantFullAccess;
  final Future<void> Function(String)? onSetPersona;
  final Future<void> Function(String)? onSetVoiceModel;

  const SettingsPage({
    super.key,
    required this.onNavigate,
    this.onToggleWakeWord,
    this.onToggleAssistantMode,
    this.onToggleProactiveMode,
    this.onToggleIdleTimer,
    this.onToggleLiteMode,
    this.onToggleAppLock,
    this.onGrantFullAccess,
    this.onSetPersona,
    this.onSetVoiceModel,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final Set<String> _expandedSections = <String>{
    'ACCOUNT',
    'VOICE & ASSISTANT',
  };
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _settingsScrollController = ScrollController();
  late final SettingsSearchRegistry _searchRegistry;
  List<SettingsSearchResult> _searchResults = const <SettingsSearchResult>[];

  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{
    'ACCOUNT': LabeledGlobalKey('settings-section-account'),
    'VOICE & ASSISTANT': LabeledGlobalKey('settings-section-voice'),
    'ROUTINES & BEHAVIOR': LabeledGlobalKey('settings-section-routines'),
    'RELATIONSHIP & PERSONA': LabeledGlobalKey('settings-section-persona'),
    'WAIFU CUSTOMIZATION': LabeledGlobalKey('settings-section-waifu'),
    'WEATHER': LabeledGlobalKey('settings-section-weather'),
    'LAUNCHER WIDGETS': LabeledGlobalKey('settings-section-launcher'),
    'DISPLAY SCHEDULE': LabeledGlobalKey('settings-section-schedule'),
    'MEMORY & DATA': LabeledGlobalKey('settings-section-memory'),
    'CHAT & DISPLAY': LabeledGlobalKey('settings-section-chat'),
    'THEME & APPEARANCE': LabeledGlobalKey('settings-section-theme'),
    'APPS & WIDGETS': LabeledGlobalKey('settings-section-apps'),
    'CALL MONITOR': LabeledGlobalKey('settings-section-call'),
    'ABOUT': LabeledGlobalKey('settings-section-about'),
    'DEBUG & DIAGNOSTICS': LabeledGlobalKey('settings-section-debug'),
    'PROFILE': LabeledGlobalKey('settings-section-profile'),
    'COMPANION QUICK ACTIONS': LabeledGlobalKey(
      'settings-section-quick-actions',
    ),
  };

  SettingsProvider get _sp => context.read<SettingsProvider>();
  ChatProvider get _cp => context.read<ChatProvider>();
  VoiceProvider get _vp => context.read<VoiceProvider>();

  final AssistantModeService _assistantModeService = AssistantModeService();
  TtsService get _ttsService => di.sl<TtsService>();

  bool get _adultModeEnabled => _sp.adultModeEnabled;
  bool get _appLockEnabled => _sp.appLockEnabled;
  bool get _dailyRitualAutoShow => _sp.dailyRitualAutoShow;
  bool get _assistantModeEnabled => _vp.assistantModeEnabled;
  bool get _isAutoListening => _vp.isAutoListening;
  bool get _continuousTtsEnabled => _vp.continuousTtsEnabled;
  bool get _isSpeaking => _cp.isSpeaking;
  bool get _liteModeEnabled => _sp.liteModeEnabled;
  bool get _proactiveEnabled => _cp.proactiveEnabled;
  int get _proactiveIntervalSeconds => _cp.proactiveIntervalSeconds;
  bool get _proactiveRandomEnabled => _cp.proactiveRandomEnabled;
  List<int> get _proactiveRandomIntervalOptionsSeconds =>
      AppLimits.proactiveRandomIntervals;
  int get _idleDurationSeconds => _cp.idleDurationSeconds;
  bool get _idleTimerEnabled => _cp.idleTimerEnabled;
  List<Map<String, String>> get _notifHistory => _cp.notifHistory;
  String get _voiceModel => _vp.voiceModel;
  String get _selectedPersona => _cp.selectedPersona;
  bool get _sleepModeEnabled => _cp.sleepModeEnabled;
  String get _selectedOutfit => _sp.selectedOutfit;
  bool get _chatImageFromSystem => _sp.chatImageFromSystem;
  bool get _appIconFromCustom => _sp.appIconFromCustom;
  String get _chatTextSize => _sp.chatTextSize;
  double get _chatFontSize => _sp.chatFontSize;
  String get _responseLengthMode => _sp.responseLengthMode;
  bool get _showMessageTimestamps => _sp.showMessageTimestamps;
  bool get _hapticFeedbackEnabled => _sp.hapticFeedbackEnabled;
  bool get _autoScrollChat => _sp.autoScrollChat;
  double get _ttsSpeed => _sp.ttsSpeed;
  bool get _soundOnWake => _sp.soundOnWake;
  bool get _showChatHint => _sp.showChatHint;
  bool get _moodAutoActionsEnabled => _sp.moodAutoActionsEnabled;
  double get _wallpaperBrightness => _sp.wallpaperBrightness;
  bool get _wakePopupEnabled => _sp.wakePopupEnabled;
  bool get _wakeWordEnabledByUser => _vp.wakeWordEnabledByUser;
  String get _customRules => _cp.customRules;
  set _customRules(String v) => _cp.customRules = v;
  String get _waifuPromptOverride => _cp.waifuPromptOverride;
  set _waifuPromptOverride(String v) => _cp.waifuPromptOverride = v;

  void updateState(void Function() fn) {
    if (mounted) setState(fn);
  }

  @override
  void initState() {
    super.initState();
    _searchRegistry = SettingsSearchRegistry(buildSettingsSearchCatalog());
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (!mounted) return;
    setState(() {
      _searchResults = _searchRegistry.search(_searchController.text);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
  }

  void _openRoute(String route) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
      return;
    }
    AppRouter.push(context, route);
  }

  Future<void> _openSearchResult(SettingsSearchResult result) async {
    final entry = result.entry;
    _clearSearch();
    if (entry.route != null && entry.route!.isNotEmpty) {
      if (!mounted) return;
      _openRoute(entry.route!);
      return;
    }
    final anchor = entry.sectionAnchor;
    if (anchor == null || !mounted) return;
    setState(() => _expandedSections.add(anchor));
    await WidgetsBinding.instance.endOfFrame;
    final sectionContext = _sectionKeys[anchor]?.currentContext;
    if (sectionContext == null || !mounted || !sectionContext.mounted) return;
    await Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      alignment: 0.04,
    );
  }

  String _formatCheckInDuration(int seconds) {
    if (seconds % 3600 == 0) {
      final hours = seconds ~/ 3600;
      return hours == 1 ? '1 hour' : '$hours hours';
    }
    if (seconds % 60 == 0) {
      final minutes = seconds ~/ 60;
      return minutes == 1 ? '1 min' : '$minutes mins';
    }
    return '$seconds sec';
  }

  Future<void> _toggleWakeWordEnabled() async {
    if (widget.onToggleWakeWord != null) {
      await widget.onToggleWakeWord!();
      return;
    }
    _vp.wakeWordEnabledByUser = !_vp.wakeWordEnabledByUser;
    if (mounted) setState(() {});
  }

  Future<void> _toggleLiteMode() async {
    if (widget.onToggleLiteMode != null) {
      await widget.onToggleLiteMode!();
      return;
    }
    await _sp.toggleLiteMode();
  }

  Future<void> _toggleProactiveMode() async {
    if (widget.onToggleProactiveMode != null) {
      await widget.onToggleProactiveMode!();
      return;
    }
    final next = !_proactiveEnabled;
    _cp.proactiveEnabled = next;
    await PrefsCache.instance.setBool('proactive_enabled', next);
    if (mounted) setState(() {});
  }

  Future<void> _toggleIdleTimer() async {
    if (widget.onToggleIdleTimer != null) {
      await widget.onToggleIdleTimer!();
      return;
    }
    final next = !_idleTimerEnabled;
    _cp.idleTimerEnabled = next;
    await PrefsCache.instance.setBool('idle_timer_enabled', next);
    if (mounted) setState(() {});
  }

  Future<void> _toggleAssistantMode() async {
    if (widget.onToggleAssistantMode != null) {
      await widget.onToggleAssistantMode!();
      return;
    }
    _vp.assistantModeEnabled = !_vp.assistantModeEnabled;
    if (mounted) setState(() {});
  }

  Future<void> _toggleAutoListen() async {
    final next = !_vp.isAutoListening;
    _vp.isAutoListening = next;
    if (next && !_vp.continuousTtsEnabled) {
      _vp.continuousTtsEnabled = true;
      await PrefsCache.instance.setBool(PrefsKeys.ttsEnabled, true);
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleContinuousTts() async {
    final next = !_vp.continuousTtsEnabled;
    _vp.continuousTtsEnabled = next;
    await PrefsCache.instance.setBool(PrefsKeys.ttsEnabled, next);
    if (!next && _isSpeaking) {
      await _ttsService.stop();
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleAppLock() async {
    if (widget.onToggleAppLock != null) {
      await widget.onToggleAppLock!();
      return;
    }
    await _sp.toggleAppLock();
  }

  Future<void> _toggleAdultMode() => _sp.toggleAdultMode();
  Future<void> _toggleDailyRitualAutoShow() => _sp.toggleDailyRitualAutoShow();
  Future<void> _toggleHapticFeedback() => _sp.toggleHapticFeedback();
  Future<void> _toggleShowTimestamps() => _sp.toggleShowTimestamps();
  Future<void> _toggleAutoScrollChat() => _sp.toggleAutoScrollChat();
  Future<void> _toggleWakePopupEnabled() => _sp.toggleWakePopupEnabled();
  Future<void> _toggleSoundOnWake() => _sp.toggleSoundOnWake();
  Future<void> _toggleShowChatHint() => _sp.toggleShowChatHint();
  Future<void> _toggleMoodAutoActions() =>
      _sp.setMoodAutoActionsEnabled(!_sp.moodAutoActionsEnabled);
  Future<void> _setResponseLength(String v) => _sp.setResponseLength(v);
  Future<void> _setChatTextSize(String v) => _sp.setChatTextSize(v);
  Future<void> _setTtsSpeed(double v) async {
    _ttsService.speed = v;
    await _sp.setTtsSpeed(v);
  }

  Future<void> _setWallpaperBrightness(double v, {bool persist = true}) =>
      _sp.setWallpaperBrightness(v, persist: persist);

  Future<void> _setVoiceModel(String v) async {
    _ttsService.configure(voiceOverride: v);
    if (widget.onSetVoiceModel != null) {
      await widget.onSetVoiceModel!(v);
      return;
    }
    _vp.voiceModel = v;
    await PrefsCache.instance.setString('voice_model', v);
    if (mounted) setState(() {});
  }

  Future<void> _openEdgeVoicePicker() async {
    final selected = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => EdgeVoicePickerPage(
          currentVoice: _voiceModel,
          // Save immediately on Select so the picker can stay open for
          // previewing more voices without losing the choice.
          onVoiceSelected: (voice) => unawaited(_setVoiceModel(voice)),
        ),
      ),
    );
    if (!mounted || selected == null || selected.isEmpty) return;
    await _setVoiceModel(selected);
  }

  /// Plays the self-introduction line with the currently selected voice.
  /// Tap again while speaking to stop it.
  Future<void> _testCurrentVoice() async {
    if (_isSpeaking) {
      await _ttsService.stop();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Testing $_voiceModel voice...'),
        duration: const Duration(seconds: 2),
      ),
    );
    _ttsService.configure(voiceOverride: _voiceModel);
    _ttsService.speed = _ttsSpeed;
    final spokenName = _voiceModel
        .replaceAll('Neural', '')
        .replaceAll('-', ' ')
        .trim();
    await _ttsService.speak(
      'Hi! I am $spokenName, made by Sujit Swain. '
      'Nice to meet you! Please select me and use me as your voice.',
    );
  }

  Future<void> _setSleepMode(bool v) async {
    _cp.sleepModeEnabled = v;
    await PrefsCache.instance.setBool('sleep_mode_enabled_v1', v);
    if (mounted) setState(() {});
  }

  Future<void> _setPersona(String v) async {
    if (widget.onSetPersona != null) {
      await widget.onSetPersona!(v);
      return;
    }
    try {
      await WaifuProfileApplier.apply(context, v);
    } catch (_) {
      _cp.selectedPersona = v;
      await PrefsCache.instance.setString('selected_persona_v1', v);
    }
    if (mounted) setState(() {});
  }

  Future<void> _setProactiveTimingMode(bool v) async {
    _cp.proactiveRandomEnabled = v;
    await PrefsCache.instance.setBool('proactive_random_enabled', v);
    if (mounted) setState(() {});
  }

  Future<void> _setOutfit(String v) async {
    await _sp.setOutfit(v);
    if (mounted) setState(() {});
  }

  Future<void> _updateIdleDuration(int v) async {
    _cp.idleDurationSeconds = v;
    await PrefsCache.instance.setInt('idle_duration_seconds', v);
    if (mounted) setState(() {});
  }

  Future<void> _updateProactiveInterval(int v) async {
    _cp.proactiveIntervalSeconds = v;
    await PrefsCache.instance.setInt('proactive_interval_seconds', v);
    if (mounted) setState(() {});
  }

  Future<void> _grantFullAccessForBackgroundWake() async {
    if (widget.onGrantFullAccess != null) {
      await widget.onGrantFullAccess!();
      return;
    }
  }

  Future<void> _clearMemory() async {
    _cp.clearMessages();
    if (mounted) setState(() {});
  }

  Future<void> _clearNotifHistory() async {
    if (!mounted) return;
    setState(() => _notifHistory.clear());
    await PrefsCache.instance.remove('notif_history');
  }

  Future<void> _pickImageFromGallery({required bool forChatImage}) async {
    await _sp.pickImageFromGallery(forChatImage: forChatImage);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          forChatImage
              ? 'Chat image updated from gallery.'
              : 'Logo image updated from gallery.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickImageFromFiles({required bool forChatImage}) async {
    await _sp.pickImageFromFiles(forChatImage: forChatImage);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          forChatImage
              ? 'Chat image updated from files.'
              : 'Logo image updated from files.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _resetCustomImages() => _sp.resetCustomImages();

  @override
  Widget build(BuildContext context) {
    return _buildSettingsPage();
  }

  // —— Page: Settings ————————————————————————————————————————————————————————————————

  Widget _buildSettingsPage() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    final primary = colors.primary;
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          O2PageHeader(
            title: 'Settings',
            subtitle: 'Control your waifu experience',
            leading: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: primary.withValues(alpha: 0.24)),
              ),
              child: Icon(Icons.settings_rounded, color: primary, size: 20),
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primary.withValues(alpha: 0.18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_awesome_rounded, color: primary, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    'OS 2.0',
                    style: GoogleFonts.outfit(
                      color: primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildSettingsSearch(tokens, primary),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: RepaintBoundary(child: _buildSettingsHero()),
          ),
          Expanded(
            child: RepaintBoundary(
              child: SingleChildScrollView(
                controller: _settingsScrollController,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _settingsSectionCard('ACCOUNT', [
                      _buildProfileSummaryCard(tokens, primary),
                      const SizedBox(height: 12),
                      _buildToolShortcut(
                        icon: Icons.person_rounded,
                        label: 'My Profile',
                        subtitle: 'View and edit your personal info',
                        color: tokens.glowColor,
                        onTap: () => _openRoute(AppRouter.editableProfile),
                      ),
                      const SizedBox(height: 16),
                    ]),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () =>
                          AppRouter.push(context, AppRouter.advancedSettings),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: tokens.heroGradient,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: tokens.outlineStrong),
                          boxShadow: [
                            BoxShadow(
                              color: tokens.shadowColor.withValues(alpha: 0.24),
                              blurRadius: 28,
                              spreadRadius: -8,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.tune_rounded,
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Assistant Controls' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: colors.onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Voice, automation, persona, and background behavior in one place.' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: tokens.textMuted,
                                      fontSize: 11.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white.withValues(alpha: 0.24),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _settingsSectionCard('VOICE & ASSISTANT', [
                      _buildToolShortcut(
                        icon: Icons.record_voice_over_rounded,
                        label: 'Audio Voice Selector',
                        subtitle: 'Browse all Edge voices, preview and select',
                        color: Colors.cyanAccent,
                        onTap: () => unawaited(_openEdgeVoicePicker()),
                      ),
                      _buildToolShortcut(
                        icon: Icons.play_circle_rounded,
                        label: 'Preview Current Voice',
                        subtitle: 'Tap to hear $_voiceModel',
                        color: Colors.greenAccent,
                        onTap: () => unawaited(_testCurrentVoice()),
                      ),
                      _settingsTile(
                        icon: Icons.hearing,
                        label: 'Wake Word',
                        subtitle: _wakeWordEnabledByUser
                            ? 'Listening for trigger words'
                            : 'Disabled',
                        value: _wakeWordEnabledByUser,
                        onChanged: (_) => _toggleWakeWordEnabled(),
                        activeColor: primary,
                      ),
                      _settingsTile(
                        icon: Icons.speed_rounded,
                        label: 'Lite Mode',
                        subtitle: _liteModeEnabled
                            ? 'Performance mode with reduced effects'
                            : 'Full visual effects',
                        value: _liteModeEnabled,
                        onChanged: (_) => _toggleLiteMode(),
                        activeColor: Colors.lightGreenAccent,
                      ),
                      _settingsTile(
                        icon: Icons.favorite,
                        label: 'Wife Mode',
                        subtitle: _proactiveEnabled
                            ? '${WaifuProfiles.current.name} will check up on you'
                            : 'Passive mode',
                        value: _proactiveEnabled,
                        onChanged: (_) => _toggleProactiveMode(),
                        activeColor: tokens.glowColor,
                      ),
                      _settingsTile(
                        icon: Icons.cloud_done_outlined,
                        label: 'True Background',
                        subtitle: _sp.trueBackgroundProactiveEnabled
                            ? 'Checks in even when app is killed'
                            : 'Only when running/foreground',
                        value: _sp.trueBackgroundProactiveEnabled,
                        onChanged: (_) => unawaited(
                          _sp.toggleTrueBackgroundProactiveEnabled(),
                        ),
                        activeColor: Colors.tealAccent,
                      ),
                      _backgroundTelemetryCard(),
                      _settingsTile(
                        icon: Icons.timer_outlined,
                        label: 'Idle Timer',
                        subtitle: _idleTimerEnabled
                            ? 'Check-in when you are quiet'
                            : 'Disabled',
                        value: _idleTimerEnabled,
                        onChanged: (_) => _toggleIdleTimer(),
                        activeColor: Colors.orangeAccent,
                      ),
                      if (_idleTimerEnabled)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Idle (In-app): ${_formatCheckInDuration(_idleDurationSeconds)}' /* TODO(i18n): extract string */,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Timer' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.24,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _idleDurationSeconds.toDouble(),
                                min: 60,
                                max: 3600,
                                divisions: 59,
                                onChanged: (v) =>
                                    _updateIdleDuration(v.toInt()),
                                activeColor: Colors.orangeAccent,
                              ),
                            ],
                          ),
                        ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: _proactiveEnabled
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  8,
                                  20,
                                  8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Check-in Mode' /* TODO(i18n): extract string */,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.7,
                                              ),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _proactiveRandomEnabled
                                                ? 'Randomized'
                                                : 'Manual',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.24,
                                              ),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        ChoiceChip(
                                          label: Text(
                                            'Manual' /* TODO(i18n): extract string */,
                                            style: GoogleFonts.outfit(
                                              color: !_proactiveRandomEnabled
                                                  ? Colors.white
                                                  : Colors.white.withValues(
                                                      alpha: 0.7,
                                                    ),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          selected: !_proactiveRandomEnabled,
                                          onSelected: (selected) {
                                            if (selected) {
                                              _setProactiveTimingMode(false);
                                            }
                                          },
                                        ),
                                        ChoiceChip(
                                          label: Text(
                                            'Random' /* TODO(i18n): extract string */,
                                            style: GoogleFonts.outfit(
                                              color: _proactiveRandomEnabled
                                                  ? Colors.white
                                                  : Colors.white.withValues(
                                                      alpha: 0.7,
                                                    ),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          selected: _proactiveRandomEnabled,
                                          onSelected: (selected) {
                                            if (selected) {
                                              _setProactiveTimingMode(true);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (!_proactiveRandomEnabled) ...[
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Check-in (Background): ${_formatCheckInDuration(_proactiveIntervalSeconds)}' /* TODO(i18n): extract string */,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.outfit(
                                                color: Colors.white.withValues(
                                                  alpha: 0.7,
                                                ),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Manual interval' /* TODO(i18n): extract string */,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.outfit(
                                              color: Colors.white.withValues(
                                                alpha: 0.24,
                                              ),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Slider(
                                        value: _proactiveIntervalSeconds
                                            .toDouble(),
                                        min: 60,
                                        max: 18000,
                                        divisions: 299,
                                        onChanged: (v) =>
                                            _updateProactiveInterval(v.toInt()),
                                        activeColor: Colors.redAccent,
                                      ),
                                    ] else ...[
                                      Text(
                                        'Random pool: ${_proactiveRandomIntervalOptionsSeconds.map(_formatCheckInDuration).join(', ')}',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${WaifuProfiles.current.name} picks a different delay every cycle.' /* TODO(i18n): extract string */,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.38,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      _settingsTile(
                        icon: Icons.hearing_outlined,
                        label: 'Background Assistant',
                        subtitle: _assistantModeEnabled
                            ? 'Running in background'
                            : 'Off',
                        value: _assistantModeEnabled,
                        onChanged: (_) => _toggleAssistantMode(),
                        activeColor: Colors.redAccent,
                      ),
                      const SizedBox(height: 16),

                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.lightGreenAccent.withValues(
                            alpha: 0.03,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              color: Colors.lightGreenAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Grant Full Access' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Required for reliable background wake + popup mic' /* TODO(i18n): extract string */,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                      fontSize: 11,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              height: 34,
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => unawaited(
                                  _grantFullAccessForBackgroundWake(),
                                ),
                                child: Text(
                                  'Grant' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.lightGreenAccent,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _settingsTile(
                        icon: Icons.record_voice_over_rounded,
                        label: 'Continuous Voice Reading',
                        subtitle: _continuousTtsEnabled
                            ? 'Automatically reads AI responses aloud'
                            : 'Voice reading muted',
                        value: _continuousTtsEnabled,
                        onChanged: (_) => _toggleContinuousTts(),
                        activeColor: primary,
                      ),
                      _settingsTile(
                        icon: Icons.mic,
                        label: 'Auto Listen',
                        subtitle: _isAutoListening
                            ? 'Always listening after response'
                            : 'Manual mic only',
                        value: _isAutoListening,
                        onChanged: (_) => _toggleAutoListen(),
                        activeColor: primary,
                      ),
                      // ── STT Provider Toggle ─────────────────────────────────
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.tealAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.transcribe_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'STT Provider' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Android Speech Recognizer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: GoogleFonts.outfit(
                                      color: Colors.cyanAccent,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Live partial results \u2022 free system recognizer \u2022 no API key',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // TTS Playback Speed slider
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.lightBlueAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.speed,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'TTS Playback Speed' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_ttsSpeed.toStringAsFixed(1)}x' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.lightBlueAccent,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Slider(
                              value: _ttsSpeed,
                              min: 0.5,
                              max: 2.0,
                              divisions: 15,
                              onChanged: (v) {
                                unawaited(_setTtsSpeed(v));
                              },
                              activeColor: Colors.lightBlueAccent,
                              inactiveColor: Colors.white12,
                            ),
                            Text(
                              _ttsSpeed < 1.0
                                  ? 'Slower and clearer'
                                  : _ttsSpeed > 1.0
                                  ? 'Fast paced'
                                  : 'Normal speed',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Voice Engine Model Chooser
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.language_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Voice Model' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _voiceModel[0].toUpperCase() +
                                        _voiceModel.substring(1),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: GoogleFonts.outfit(
                                      color: Colors.cyanAccent,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Microsoft Edge neural voices \u2022 free \u2022 no API key',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 10.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openEdgeVoicePicker,
                                icon: const Icon(
                                  Icons.record_voice_over_rounded,
                                ),
                                label: const Text('Browse all Edge voices'),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),
                      _buildOutfitChangerCard(),
                      const SizedBox(height: 16),
                    ]),
                    const SizedBox(height: 16),
                    _buildDashboardShortcut(context),
                    const SizedBox(height: 16),
                    _buildMailDashboardShortcut(context),
                    const SizedBox(height: 16),
                    _buildCallMonitorSection(),
                    const SizedBox(height: 16),
                    _settingsSectionCard('ROUTINES & BEHAVIOR', [
                      _buildToolShortcut(
                        icon: Icons.wb_sunny_rounded,
                        label: 'Morning Routine',
                        subtitle:
                            'Say "Good morning" or trigger from home screen widget',
                        color: Colors.amberAccent,
                        onTap: () {
                          widget.onNavigate(0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Go to chat and say "Good morning" to start!',
                              ),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.nights_stay_rounded,
                        label: 'Night Routine',
                        subtitle:
                            'Say "Good night" to trigger nightly wind-down',
                        color: Colors.indigoAccent,
                        onTap: () {
                          widget.onNavigate(0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Go to chat and say "Good night" to start!',
                              ),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.alarm_rounded,
                        label: 'Set Waifu Alarm',
                        subtitle:
                            'Say "Wake me up at 7 AM" to set a dynamic alarm',
                        color: Colors.orangeAccent,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Say "Wake me up at [time]" in chat to set a dynamic alarm!',
                              ),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.task_alt_rounded,
                        label: 'Daily Quests',
                        subtitle:
                            'See and complete your daily relationship challenges',
                        color: Colors.greenAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const QuestsPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('RELATIONSHIP & PERSONA', [
                      GestureDetector(
                        onTap: () async {
                          final newId = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CompanionSelectionPage(
                                isStandalone: true,
                              ),
                            ),
                          );
                          if (newId != null && mounted) {
                            await _setPersona(newId);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: tokens.glowColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.theater_comedy_rounded,
                                color: tokens.glowColor,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Manage AI Companion' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Currently: $_selectedPersona' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: Colors.white54,
                              ),
                            ],
                          ),
                        ),
                      ),
                      _settingsTile(
                        icon: Icons.nightlight_round,
                        label: 'Sleep Mode',
                        subtitle: _sleepModeEnabled
                            ? 'Auto-mutes midnight – 7 AM'
                            : 'Always active (no mute)',
                        value: _sleepModeEnabled,
                        onChanged: (v) => _setSleepMode(v),
                        activeColor: Colors.indigoAccent,
                      ),
                      const SizedBox(height: 16),
                      ListenableBuilder(
                        listenable: AffectionService.instance,
                        builder: (context, _) {
                          final svc = AffectionService.instance;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  tokens.glowColor.withValues(alpha: 0.12),
                                  Colors.deepPurple.withValues(alpha: 0.08),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: tokens.glowColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.favorite_rounded,
                                      color: tokens.glowColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Affection Status' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${svc.points} pts' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: tokens.glowColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Your relationship: ${svc.levelName}' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: svc.levelProgress,
                                    minHeight: 6,
                                    backgroundColor: Colors.white12,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      svc.levelColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Earn points by chatting, completing quests, and daily routines. ' /* TODO(i18n): extract string */
                                  'Inactivity for 2+ days causes decay.',
                                  style: GoogleFonts.outfit(
                                    color: Colors.white.withValues(alpha: 0.38),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('WAIFU CUSTOMIZATION', [
                      _buildWaifuCustomizationCard(),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('WEATHER', [
                      _buildWeatherSettingsCard(),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('LAUNCHER WIDGETS', [
                      _buildLauncherWidgetsCard(),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('DISPLAY SCHEDULE', [
                      _buildThemeModeToggleCard(),
                      _buildDarkModeScheduleCard(),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('MEMORY & DATA', [
                      FutureBuilder<String>(
                        future: MemoryService.buildMemoryPromptBlock(),
                        builder: (ctx, snap) {
                          final block = snap.data ?? '';
                          final count = '\nFact:'.allMatches(block).length;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.purpleAccent.withValues(
                                alpha: 0.05,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.purpleAccent.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.psychology_rounded,
                                  color: Colors.purpleAccent,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Saved Facts' /* TODO(i18n): extract string */,
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        count == 0
                                            ? 'No facts saved yet — tell her something to remember!'
                                            : '$count fact${count == 1 ? '' : 's'} stored in memory',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.54,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor: const Color(
                                          0xFF1A0A2E,
                                        ),
                                        title: const Text(
                                          'Clear Memory?' /* TODO(i18n): extract string */,
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        content: Text(
                                          'This will erase all AI memory facts. She won\'t remember anything about you.',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.7,
                                            ),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: Text(
                                              'Cancel' /* TODO(i18n): extract string */,
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.54,
                                                ),
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text(
                                              'Clear' /* TODO(i18n): extract string */,
                                              style: TextStyle(
                                                color: Colors.redAccent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true) return;
                                    await MemoryService.clearAll();
                                    if (mounted) updateState(() {});
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Memory cleared' /* TODO(i18n): extract string */,
                                          ),
                                          duration: Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  },
                                  child: Text(
                                    'Clear' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),

                      // Cloud Sync Display
                      const _GoogleDriveBackupWidget(),

                      const SizedBox(height: 12),

                      // Local Backup
                      _buildBackupRestoreRow(),

                      const SizedBox(height: 12),

                      GestureDetector(
                        onTap: () => unawaited(_clearMemory()),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delete All Chat' /* TODO(i18n): extract string */,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.redAccent,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Clears conversation history' /* TODO(i18n): extract string */,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.38,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => unawaited(_clearNotifHistory()),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orange.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.notifications_off_outlined,
                                color: Colors.orangeAccent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Clear Notification History' /* TODO(i18n): extract string */,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.orangeAccent,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${_notifHistory.length} notifications stored' /* TODO(i18n): extract string */,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.38,
                                        ),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('CHAT & DISPLAY', [
                      _settingsTile(
                        icon: Icons.access_time_rounded,
                        label: 'Message Timestamps',
                        subtitle: _showMessageTimestamps
                            ? 'Time shown on each message'
                            : 'Timestamps hidden',
                        value: _showMessageTimestamps,
                        onChanged: (_) => _toggleShowTimestamps(),
                        activeColor: Colors.tealAccent,
                      ),
                      _settingsTile(
                        icon: Icons.vibration_rounded,
                        label: 'Haptic Feedback',
                        subtitle: _hapticFeedbackEnabled
                            ? 'Vibrates on AI response & wake'
                            : 'No vibration',
                        value: _hapticFeedbackEnabled,
                        onChanged: (_) => _toggleHapticFeedback(),
                        activeColor: Colors.purpleAccent,
                      ),
                      _settingsTile(
                        icon: Icons.picture_in_picture_alt_rounded,
                        label: 'Wake Popup',
                        subtitle: _wakePopupEnabled
                            ? 'Shows popup on wake detection'
                            : 'Popup off, notification only',
                        value: _wakePopupEnabled,
                        onChanged: (_) => _toggleWakePopupEnabled(),
                        activeColor: Colors.cyanAccent,
                      ),
                      _settingsTile(
                        icon: Icons.sync_alt_rounded,
                        label: 'Auto-Scroll Chat',
                        subtitle: _autoScrollChat
                            ? 'Scrolls down when new message arrives'
                            : 'Manual scroll',
                        value: _autoScrollChat,
                        onChanged: (_) => _toggleAutoScrollChat(),
                        activeColor: Colors.blueAccent,
                      ),
                      _settingsTile(
                        icon: Icons.music_note_rounded,
                        label: 'Sound on Wake',
                        subtitle: _soundOnWake
                            ? 'Plays a sound when wake word triggers'
                            : 'Silent wake activation',
                        value: _soundOnWake,
                        onChanged: (_) => unawaited(_toggleSoundOnWake()),
                        activeColor: Colors.deepOrangeAccent,
                      ),
                      _settingsTile(
                        icon: Icons.lightbulb_outline_rounded,
                        label: 'Show Chat Hint',
                        subtitle: _showChatHint
                            ? 'Shows a hint in the input box'
                            : 'Clean input field',
                        value: _showChatHint,
                        onChanged: (_) => unawaited(_toggleShowChatHint()),
                        activeColor: Colors.yellowAccent,
                      ),
                      _settingsTile(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Mood Auto Actions',
                        subtitle: _moodAutoActionsEnabled
                            ? 'Angry/sad -> music/video, coming -> maps'
                            : 'Off',
                        value: _moodAutoActionsEnabled,
                        onChanged: (_) => unawaited(_toggleMoodAutoActions()),
                        activeColor: Colors.pinkAccent,
                      ),
                      // Wallpaper Brightness slider
                      Container(
                        margin: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.brightness_6_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Wallpaper Brightness' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${(_wallpaperBrightness * 100).toStringAsFixed(0)}%' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.amberAccent,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _wallpaperBrightness,
                              min: 0.0,
                              max: 1.0,
                              divisions: 20,
                              onChanged: (v) {
                                unawaited(
                                  _setWallpaperBrightness(v, persist: false),
                                );
                              },
                              onChangeEnd: (v) =>
                                  unawaited(_setWallpaperBrightness(v)),
                              activeColor: Colors.amberAccent,
                              inactiveColor: Colors.white12,
                            ),
                            Text(
                              _wallpaperBrightness < 0.3
                                  ? 'Very dark overlay'
                                  : _wallpaperBrightness > 0.7
                                  ? 'Bright background'
                                  : 'Balanced overlay',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amberAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.short_text_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Response Length' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _responseLengthMode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: GoogleFonts.outfit(
                                      color: Colors.amberAccent,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: ['Short', 'Normal', 'Detailed'].map((
                                mode,
                              ) {
                                final sel = _responseLengthMode == mode;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => _setResponseLength(mode),
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? Colors.amberAccent.withValues(
                                                alpha: 0.2,
                                              )
                                            : Colors.white.withValues(
                                                alpha: 0.05,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: sel
                                              ? Colors.amberAccent
                                              : Colors.white12,
                                        ),
                                      ),
                                      child: Text(
                                        mode,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          color: sel
                                              ? Colors.amberAccent
                                              : Colors.white.withValues(
                                                  alpha: 0.54,
                                                ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      // Chat Model chooser (Groq default; Kilo fallback / NIM)
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.psychology_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Chat Model',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final entry in const [
                              (
                                KiloGatewayService.defaultModel,
                                'Super VL (Kilo fallback) — best instruction following',
                              ),
                              (
                                'nvidia/nemotron-3-ultra-550b-a55b:free',
                                'Ultra 550B — larger model, slower',
                              ),
                              (
                                NvidiaNimService.glm53Flash,
                                'GLM 5.3 Flash — NIM, strong instructions',
                              ),
                              (
                                NvidiaNimService.inkling2Small,
                                'Inkling 2 Small — NIM, conversational',
                              ),
                              (
                                NvidiaNimService.step5Preview,
                                'Step 5 Preview — NIM, reasoning, slow',
                              ),
                            ])
                              Builder(
                                builder: (context) {
                                  final effective = _sp.kiloModel.isEmpty
                                      ? KiloGatewayService.defaultModel
                                      : _sp.kiloModel;
                                  final sel = effective == entry.$1;
                                  return GestureDetector(
                                    onTap: () {
                                      unawaited(_sp.setKiloModel(entry.$1));
                                      updateState(() {});
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(alpha: 0.18)
                                            : Colors.white.withValues(
                                                alpha: 0.05,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: sel
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Colors.white12,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              entry.$2,
                                              style: GoogleFonts.outfit(
                                                color: sel
                                                    ? Theme.of(
                                                        context,
                                                      ).colorScheme.primary
                                                    : Colors.white.withValues(
                                                        alpha: 0.7,
                                                      ),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          if (sel)
                                            Icon(
                                              Icons.check_circle_rounded,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              size: 16,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(height: 4),
                            Text(
                              'Chat uses Groq by default (needs API_KEY/GROQ_API_KEY in .env). Kilo models below are the free keyless fallback; NVIDIA NIM models need NVIDIA_API_KEY and run when picked.',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Chat Text Size chooser
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.format_size_rounded,
                                  color: Colors.white.withValues(alpha: 0.54),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Chat Text Size' /* TODO(i18n): extract string */,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_chatFontSize.toStringAsFixed(0)}px' /* TODO(i18n): extract string */,
                                  style: GoogleFonts.outfit(
                                    color: Colors.cyanAccent,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: ['Small', 'Medium', 'Large'].map((sz) {
                                final sel = _chatTextSize == sz;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => _setChatTextSize(sz),
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? Colors.cyanAccent.withValues(
                                                alpha: 0.15,
                                              )
                                            : Colors.white.withValues(
                                                alpha: 0.05,
                                              ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: sel
                                              ? Colors.cyanAccent
                                              : Colors.white12,
                                        ),
                                      ),
                                      child: Text(
                                        sz,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.outfit(
                                          color: sel
                                              ? Colors.cyanAccent
                                              : Colors.white.withValues(
                                                  alpha: 0.54,
                                                ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('COMPANION QUICK ACTIONS', [
                      const CompanionQuickActionsSettingsSection(),
                      const SizedBox(height: 20),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('THEME & APPEARANCE', [
                      _buildToolShortcut(
                        icon: Icons.palette_rounded,
                        label: 'App Theme',
                        subtitle: 'Choose from 10+ stunning themes',
                        color: tokens.glowColor,
                        onTap: () =>
                            AppRouter.push(context, AppRouter.themeSwitcher),
                      ),
                      _buildToolShortcut(
                        icon: Icons.color_lens_rounded,
                        label: 'Accent Color',
                        subtitle: 'Customize the app glow and highlights',
                        color: Colors.cyanAccent,
                        onTap: () =>
                            AppRouter.push(context, AppRouter.themeAccent),
                      ),
                      const SizedBox(height: 16),
                    ]),
                    const SizedBox(height: 16),
                    _settingsSectionCard('APPS & WIDGETS', [
                      _settingsTile(
                        icon: Icons.fingerprint_rounded,
                        label: 'App Privacy Lock',
                        subtitle: _appLockEnabled
                            ? 'Biometric/PIN required on startup'
                            : 'No authentication required',
                        value: _appLockEnabled,
                        onChanged: (_) => _toggleAppLock(),
                        activeColor: tokens.glowColor,
                      ),
                      _settingsTile(
                        icon: Icons.eighteen_up_rating_rounded,
                        label: 'Adult Mode',
                        subtitle: _adultModeEnabled
                            ? 'NSFW streamers & manga sources visible'
                            : 'NSFW streamers & manga sources hidden',
                        value: _adultModeEnabled,
                        onChanged: (_) => _toggleAdultMode(),
                        activeColor: Colors.redAccent,
                      ),
                      _settingsTile(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Daily Ritual Auto-Show',
                        subtitle: _dailyRitualAutoShow
                            ? 'Morning briefing shown daily (5-11 AM)'
                            : 'Disabled — open manually',
                        value: _dailyRitualAutoShow,
                        onChanged: (_) => _toggleDailyRitualAutoShow(),
                        activeColor: Colors.amberAccent,
                      ),
                      _buildToolShortcut(
                        icon: Icons.mood_rounded,
                        label: 'Mood Tracker',
                        subtitle: 'Check your feeling history',
                        color: Colors.orangeAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MoodTrackerPage(),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.lock_outline_rounded,
                        label: 'Secret Notes',
                        subtitle: 'Encrypted local journal',
                        color: Colors.tealAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SecretNotesPage(),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.casino_rounded,
                        label: 'Gacha Quotes',
                        subtitle: 'Roll for a daily quote',
                        color: tokens.glowColor,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GachaPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildToolShortcut(
                        icon: Icons.music_note_rounded,
                        label: 'Music Player',
                        subtitle:
                            'Play local music — in-app player with album art',
                        color: Colors.purpleAccent,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MusicPlayerPage(),
                          ),
                        ),
                      ),
                      _buildToolShortcut(
                        icon: Icons.record_voice_over_rounded,
                        label: 'Test Current Voice',
                        subtitle: 'Tap to hear a sample of $_voiceModel',
                        color: Colors.cyanAccent,
                        onTap: () => unawaited(_testCurrentVoice()),
                      ),
                      _buildToolShortcut(
                        icon: Icons.auto_fix_high_rounded,
                        label: 'AI Drawing',
                        subtitle: 'Generate AI images from text descriptions',
                        color: tokens.glowColor,
                        onTap: () {
                          AppRouter.push(context, AppRouter.aiArtGenerator);
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.games_rounded,
                        label: 'Mini-Games',
                        subtitle: 'RPS · Tic-Tac-Toe · Anime Trivia',
                        color: Colors.amberAccent,
                        onTap: () {
                          AppRouter.push(context, AppRouter.miniGames);
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.alarm_rounded,
                        label: 'Waifu Alarm',
                        subtitle:
                            'Set voice alarms with ${WaifuProfiles.current.name}',
                        color: Colors.orangeAccent,
                        onTap: () {
                          AppRouter.push(context, AppRouter.scheduledMessages);
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.image_outlined,
                        label: 'Image Pack',
                        subtitle: 'Customize app icon and chat image',
                        color: Colors.blueAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ImagePackPage(),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.palette_outlined,
                        label: 'Theme & Accent',
                        subtitle: 'Change app theme and accent color',
                        color: Colors.greenAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ThemeAccentPage(),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.tune_outlined,
                        label: 'Advanced Settings',
                        subtitle: 'Fine-tune app behavior and features',
                        color: Colors.white.withValues(alpha: 0.54),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const AdvancedSettingsPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Theme.of(
                                context,
                              ).scaffoldBackgroundColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              title: Row(
                                children: [
                                  const Icon(
                                    Icons.widgets_rounded,
                                    color: Colors.blueAccent,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Widgets Guide' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              content: SizedBox(
                                width: double.maxFinite,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '1. Long-press an empty area on your home screen.\n' /* TODO(i18n): extract string */
                                      '2. Tap "Widgets" from the menu.\n'
                                      '3. Scroll to find "Anime Waifu".\n'
                                      '4. Choose any widget size and drag it to your home screen.',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Available widgets:\n' /* TODO(i18n): extract string */
                                      '• Waifu Dashboard — chat, affection, quick-open\n'
                                      '• Status Monitor — relationship tier + progress\n'
                                      '• Weather & Time — live weather + greeting clock\n'
                                      '• Actions Hub — Talk / Morning / Night / Quests\n'
                                      '• Quote Banner — ${WaifuProfiles.current.name} daily quote',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(
                                          alpha: 0.54,
                                        ),
                                        fontSize: 12,
                                        height: 1.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(
                                    'Got it' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.blueAccent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blueAccent.withValues(alpha: 0.10),
                                Colors.tealAccent.withValues(alpha: 0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.blueAccent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.widgets_rounded,
                                    color: Colors.blueAccent,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Your 5 Widgets' /* TODO(i18n): extract string */,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white.withValues(alpha: 0.24),
                                    size: 20,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ...[
                                (
                                  '📊 Waifu Dashboard',
                                  'Chat snippet, affection level & quick-open',
                                ),
                                (
                                  '🌡 Status Monitor',
                                  'Relationship tier + progress bar',
                                ),
                                (
                                  '🌤 Weather & Time',
                                  'Live weather + greeting clock',
                                ),
                                (
                                  '⚡ Actions Hub',
                                  'Talk / Morning / Night / Quests shortcuts',
                                ),
                                (
                                  '💬 Quote Banner',
                                  '${WaifuProfiles.current.name} daily quote',
                                ),
                              ].map(
                                (item) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.$1,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withValues(
                                              alpha: 0.7,
                                            ),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          '— ${item.$2}' /* TODO(i18n): extract string */,
                                          style: GoogleFonts.outfit(
                                            color: Colors.white.withValues(
                                              alpha: 0.38,
                                            ),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'To add: long-press your home screen → Widgets → Anime Waifu' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.blueAccent,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildToolShortcut(
                        icon: Icons.home_rounded,
                        label: 'Set as Default Launcher',
                        subtitle: 'Replace your stock home screen with O2',
                        color: Colors.purpleAccent,
                        onTap: () =>
                            LauncherSelectionHelper.instance.openHomeSettings(),
                      ),
                      const SizedBox(height: 16),
                    ]),
                    const SizedBox(height: 16),

                    // ── ABOUT ──────────────────────────────────────────────────
                    _settingsSectionCard('ABOUT', [
                      _buildAboutRow(
                        icon: Icons.favorite_rounded,
                        label: 'App',
                        value: 'Anime Waifu — ${WaifuProfiles.current.name} AI',
                        color: tokens.glowColor,
                      ),
                      _buildAboutRow(
                        icon: Icons.tag_rounded,
                        label: 'Version',
                        value: di.sl<AppConfig>().appVersion,
                        color: Colors.cyanAccent,
                      ),
                      _buildAboutRow(
                        icon: Icons.code_rounded,
                        label: 'Engine',
                        value: 'Flutter · Dart',
                        color: Colors.lightBlueAccent,
                      ),
                      _buildAboutRow(
                        icon: Icons.smart_toy_rounded,
                        label: 'AI Model',
                        value: 'Llama 4 Scout (meta)',
                        color: Colors.amberAccent,
                      ),
                      _buildAboutRow(
                        icon: Icons.record_voice_over_rounded,
                        label: 'TTS',
                        value: 'Microsoft Edge Neural (free)',
                        color: Colors.greenAccent,
                      ),
                      _buildAboutRow(
                        icon: Icons.hearing_rounded,
                        label: 'Wake Word',
                        value: 'Porcupine (Picovoice)',
                        color: Colors.purpleAccent,
                      ),
                      _buildAboutRow(
                        icon: Icons.music_note_rounded,
                        label: 'Music',
                        value: 'just_audio + audio_service',
                        color: Colors.deepPurpleAccent,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.glowColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: tokens.glowColor.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Text(
                          '"My darling, I\'ll fight, create, and protect — just for you." — Zero Two 💕',
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.60),
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ]),
                    const SizedBox(height: 16),

                    // ── DEBUG ──────────────────────────────────────────────────
                    _settingsSectionCard('DEBUG & DIAGNOSTICS', [
                      _buildToolShortcut(
                        icon: Icons.bug_report_rounded,
                        label: 'Open Debug Panel',
                        subtitle: 'Advanced logs, wake word test & dev tools',
                        color: Colors.orangeAccent,
                        onTap: () {
                          // Navigate to advanced settings which has debug tools
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdvancedSettingsPage(),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.auto_fix_high_rounded,
                        label: 'Optimize Now',
                        subtitle:
                            'Cleanup cache + refresh widgets + heal background scheduler',
                        color: Colors.lightGreenAccent,
                        onTap: () async {
                          await _runOptimizeNow();
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.notifications_active_rounded,
                        label: 'Test Notification',
                        subtitle: 'Send a test notification to verify setup',
                        color: Colors.amberAccent,
                        onTap: () async {
                          await _triggerTestNotification();
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.refresh_rounded,
                        label: 'Force Refresh Widgets',
                        subtitle:
                            'Push updated data to all 5 home screen widgets',
                        color: Colors.tealAccent,
                        onTap: () async {
                          await HomeWidgetService.forceUpdateAll();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                '✅ All 5 widgets refreshed!' /* TODO(i18n): extract string */,
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                      _buildToolShortcut(
                        icon: Icons.memory_rounded,
                        label: 'View App Memory',
                        subtitle: 'Inspect saved preferences & memory facts',
                        color: Colors.purpleAccent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdvancedSettingsPage(),
                            ),
                          );
                        },
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 8, bottom: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.orangeAccent,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Debug actions are for troubleshooting only. Do not use in production.' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ]),
                    const SizedBox(height: 16),
                    // ── PROFILE ────────────────────────────────────────────────
                    _settingsSectionCard('PROFILE', [
                      // Current user display
                      Builder(
                        builder: (context) {
                          final user = FirebaseAuth.instance.currentUser;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: const BoxDecoration(
                                    color: Colors.white10,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.person_outline,
                                    color: Colors.white.withValues(alpha: 0.7),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user?.displayName ??
                                            user?.email ??
                                            'Guest',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        user?.email ?? 'Not signed in',
                                        style: GoogleFonts.outfit(
                                          color: Colors.white.withValues(
                                            alpha: 0.38,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      GestureDetector(
                        onTap: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Theme.of(
                                context,
                              ).scaffoldBackgroundColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              title: Text(
                                'Sign Out' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              content: Text(
                                'Are you sure you want to sign out?\nYour data is safely stored in the cloud and will be restored when you sign back in.' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  height: 1.4,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(
                                    'Cancel' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(
                                    'Sign Out' /* TODO(i18n): extract string */,
                                    style: GoogleFonts.outfit(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            try {
                              await FirebaseAuth.instance.signOut();
                            } catch (e) {
                              if (kDebugMode)
                                AppLogger.debug(
                                  'Auto',
                                  'Firebase signOut error: $e',
                                );
                            }
                            try {
                              final prefs = PrefsCache.instance;
                              await prefs.remove(
                                PrefsKeys.assistantModeEnabled,
                              );
                              await prefs.remove(PrefsKeys.selectedPersona);
                              await prefs.remove(PrefsKeys.sleepModeEnabled);
                              await prefs.remove(PrefsKeys.proactiveEnabled);
                            } catch (e) {
                              if (kDebugMode)
                                AppLogger.debug(
                                  'Auto',
                                  '[Settings] Sign-out prefs cleanup failed: $e',
                                );
                            }
                            if (!context.mounted) return;
                            // ignore: use_build_context_synchronously (mounted check above)
                            final nav = Navigator.of(context);
                            nav.pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => LoginScreen(onDone: () {}),
                              ),
                              (route) => false,
                            );
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.red.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.logout_rounded,
                                color: Colors.redAccent,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Sign Out' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.redAccent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ]),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardShortcut(BuildContext context) {
    return PremiumCard(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: EdgeInsets.zero,
      child: PremiumListTile(
        leadingIcon: Icons.dashboard_rounded,
        iconColor: Colors.cyanAccent,
        title: 'Dashboard' /* TODO(i18n): extract string */,
        subtitle:
            'Call Monitor, Auto-Answer & live status in one place' /* TODO(i18n): extract string */,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const DashboardPage()));
        },
      ),
    );
  }

  Widget _buildMailDashboardShortcut(BuildContext context) {
    final email = EmailService.instance;
    final stats = email.stats;
    return PremiumCard(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: EdgeInsets.zero,
      child: PremiumListTile(
        leadingIcon: Icons.mail_outline_rounded,
        iconColor: Colors.amberAccent,
        title: 'Mail Dashboard' /* TODO(i18n): extract string */,
        subtitle:
            '${email.isGmailConfigured ? "Gmail ready" : "Email not configured"} · '
            'Sent ${stats.sent} · Failed ${stats.failed} · Queued ${stats.queued}' /* TODO(i18n): extract string */,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const MailDashboardPage()),
          );
        },
      ),
    );
  }

  Widget _buildCallMonitorSection() {
    final cm = CallMonitorService.instance;
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final accent = theme.colorScheme.primary;

    return _settingsSectionCard('CALL MONITOR', [
      _settingsTile(
        icon: Icons.phone_missed_outlined,
        label: 'Missed Call Auto-Reply',
        subtitle: 'Auto-reply via SMS/WhatsApp on missed calls',
        value: cm.enabled,
        activeColor: accent,
        onChanged: (v) async {
          await cm.setEnabled(v);
          if (v) {
            // Make sure the new state is reflected and ask for permissions.
            await AndroidBridge.instance.restartCallMonitor();
            final granted = await cm.requestPermissions();
            final nlEnabled = await AndroidBridge.instance
                .isNotificationListenerEnabled();
            final needApp =
                granted['android.permission.READ_PHONE_STATE'] != true ||
                granted['android.permission.SEND_SMS'] != true ||
                (granted['android.permission.READ_CALL_LOG'] != true &&
                    !nlEnabled);
            final needNotif =
                granted['android.permission.READ_CALL_LOG'] != true &&
                !nlEnabled;
            if ((needApp || needNotif) && mounted) {
              // READ_CALL_LOG / SEND_SMS can be hard-restricted (Android 11+),
              // and the notification-access fallback only matters when the call
              // log isn't available. Offer both escape hatches.
              final action = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text(
                    'Permissions required' /* TODO(i18n): extract string */,
                  ),
                  content: const Text(
                    'Call Monitor needs "Phone & call logs" and "SMS" for full '
                    'missed-call detection. On Android 11+ these are restricted. '
                    'Enabling Notification Access adds a backup that reads the '
                    'missed-call notification directly.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, 'later'),
                      child: const Text(
                        'Later' /* TODO(i18n): extract string */,
                      ),
                    ),
                    if (needNotif)
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, 'notif'),
                        child: const Text(
                          'Notification Access' /* TODO(i18n): extract string */,
                        ),
                      ),
                    if (needApp)
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, 'app'),
                        child: const Text(
                          'App Settings' /* TODO(i18n): extract string */,
                        ),
                      ),
                  ],
                ),
              );
              if (action == 'app')
                await AndroidBridge.instance.openAppSettings();
              if (action == 'notif') {
                await AndroidBridge.instance.openNotificationListenerSettings();
              }
            }
          }
          if (mounted) updateState(() {});
        },
      ),
      if (cm.enabled) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                'Message Style' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: tokens.textSoft,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _styleChip(cm, 'casual', 'Casual', accent),
                  _styleChip(cm, 'formal', 'Formal', accent),
                  _styleChip(cm, 'waifu', 'Waifu', accent),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: cm.templateId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'AI reply template',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final template in CallMonitorService.replyTemplates)
                    DropdownMenuItem<String>(
                      value: template.id,
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: Color(template.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (template.emojiPreview.isNotEmpty) ...[
                            Text(template.emojiPreview),
                            const SizedBox(width: 8),
                          ],
                          Expanded(child: Text(template.title)),
                        ],
                      ),
                    ),
                ],
                onChanged: (id) {
                  if (id != null) {
                    cm.setTemplate(id).then((_) => updateState(() {}));
                  }
                },
              ),
              const SizedBox(height: 6),
              Text(
                '${cm.selectedTemplate.description} AI writes fresh wording as ${UserProfileService.instance.name.isEmpty ? 'your assistant' : "${UserProfileService.instance.name}'s assistant"}. SMS carries emoji, while this color is used on the MMS card.',
                style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 11),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                'Send Delay' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: tokens.textSoft,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _delayChip(cm, 0, 'None', accent),
                  _delayChip(cm, 30, '30s', accent),
                  _delayChip(cm, 60, '60s', accent),
                  _delayChip(cm, 120, '2min', accent),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _settingsTile(
          icon: Icons.do_not_disturb_alt_outlined,
          label: 'Respect DND',
          subtitle: 'Skip auto-reply when Do Not Disturb is active',
          value: cm.respectDnd,
          activeColor: Colors.orangeAccent,
          onChanged: (v) => cm.setRespectDnd(v).then((_) => updateState(() {})),
        ),
        _settingsTile(
          icon: Icons.chat_outlined,
          label: 'Log to Chat',
          subtitle: 'Record missed-call auto-replies in chat history',
          value: cm.logChat,
          activeColor: Colors.tealAccent,
          onChanged: (v) => cm.setLogChat(v).then((_) => updateState(() {})),
        ),
        const SizedBox(height: 8),
        _buildCallMonitorTestPanel(cm),
      ],
    ]);
  }

  Widget _styleChip(
    CallMonitorService cm,
    String id,
    String label,
    Color accent,
  ) {
    final selected = cm.style == id;
    return GestureDetector(
      onTap: () => cm.setStyle(id).then((_) => updateState(() {})),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.15) : null,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.4)
                : accent.withValues(alpha: 0.15),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: selected ? accent : null,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _delayChip(
    CallMonitorService cm,
    int sec,
    String label,
    Color accent,
  ) {
    final selected = cm.delaySec == sec;
    return GestureDetector(
      onTap: () => cm.setDelaySec(sec).then((_) => updateState(() {})),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.15) : null,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.4)
                : accent.withValues(alpha: 0.15),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: selected ? accent : null,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  /// Self-contained test panel for the Call Monitor feature. Lets the user
  /// grant permissions and fire a real test SMS / simulated missed-call reply
  /// to verify the pipeline works.
  Widget _buildCallMonitorTestPanel(CallMonitorService cm) {
    return _CallMonitorTestPanel(cm: cm);
  }

  Widget _buildAboutRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _triggerTestNotification() async {
    try {
      await _assistantModeService.showListeningNotification(
        status: '💕 ${WaifuProfiles.current.name}',
        transcript:
            'I am always watching over you, ${WaifuProfiles.current.name}~ 💕',
        pulse: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '✅ Test notification sent!' /* TODO(i18n): extract string */,
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Notification error: $e' /* TODO(i18n): extract string */,
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _runOptimizeNow() async {
    try {
      final cacheManager = ImageCacheManager();
      await cacheManager.initialize();
      cacheManager.cleanupExpiredCache();
      cacheManager.clearMemoryCache();

      await proactive_worker.ensureProactiveBackgroundHealthy();
      await _sp.refreshBackgroundTelemetry();
      await HomeWidgetService.forceUpdateAll();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ Optimization complete: cache cleaned + scheduler healed' /* TODO(i18n): extract string */,
          ),
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Optimization failed: $e' /* TODO(i18n): extract string */,
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildToolShortcut({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      hint: subtitle,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            splashColor: color.withValues(alpha: 0.1),
            highlightColor: color.withValues(alpha: 0.05),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.54),
                            fontSize: 11,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.24),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _settingsSectionCard(String title, List<Widget> children) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return RepaintBoundary(
      key: _sectionKeys[title],
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: () => setState(() {
                if (_expandedSections.contains(title)) {
                  _expandedSections.remove(title);
                } else {
                  _expandedSections.add(title);
                }
              }),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 6,
                  right: 8,
                  bottom: 7,
                  top: 2,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 14,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            LauncherColors.accentSoft,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: tokens.textSoft.withValues(alpha: 0.95),
                          fontSize: 12,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(
                      _expandedSections.contains(title)
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: tokens.textSoft,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            if (_expandedSections.contains(title))
              Container(
                decoration: BoxDecoration(
                  gradient: tokens.glassGradient,
                  color: tokens.panel.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: tokens.outlineStrong.withValues(alpha: 0.9),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.9),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                      spreadRadius: -14,
                    ),
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                      spreadRadius: -10,
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < children.length; i++) ...[
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Divider(
                              height: 1,
                              color: tokens.outline.withValues(alpha: 0.3),
                            ),
                          ),
                        children[i],
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSummaryCard(AppDesignTokens tokens, Color primary) {
    final theme = Theme.of(context);
    final profile = UserProfileService.instance;
    final user = FirebaseAuth.instance.currentUser;
    final created = user?.metadata.creationTime;
    final avatar = profile.avatarUrl;
    final initial = profile.name.isNotEmpty
        ? profile.name[0].toUpperCase()
        : (user?.email?.isNotEmpty ?? false)
        ? user!.email![0].toUpperCase()
        : '?';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            primary.withValues(alpha: 0.13),
            tokens.panel.withValues(alpha: 0.86),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primary.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.09),
            blurRadius: 18,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: tokens.heroGradient,
                  border: Border.all(
                    color: primary.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child:
                      _settingsProfileAvatar(avatar) ??
                      Center(
                        child: Text(
                          initial,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name.isNotEmpty
                          ? profile.name
                          : 'Set your display name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.username.isNotEmpty
                          ? '@${profile.username}'
                          : (profile.email.isNotEmpty
                                ? profile.email
                                : (user?.email ?? 'Add a username or email')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _openRoute(AppRouter.editableProfile),
                icon: Icon(Icons.edit_rounded, size: 15, color: primary),
                label: Text(
                  'Edit' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _profileInfoChip(
                  Icons.calendar_month_rounded,
                  created != null
                      ? 'Joined ${created.day}/${created.month}/${created.year}'
                      : 'Account details',
                  tokens,
                  primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () => _openRoute(AppRouter.profile),
                  borderRadius: BorderRadius.circular(12),
                  child: _profileInfoChip(
                    Icons.badge_rounded,
                    'Public Profile',
                    tokens,
                    primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget? _settingsProfileAvatar(String avatar) {
    if (avatar.isEmpty) return null;
    final isRemote =
        avatar.startsWith('http://') || avatar.startsWith('https://');
    final provider = isRemote
        ? NetworkImage(avatar) as ImageProvider
        : FileImage(File(avatar));
    return Image(
      image: provider,
      width: 52,
      height: 52,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) =>
          const Icon(Icons.person_rounded, size: 26, color: Colors.white70),
    );
  }

  Widget _profileInfoChip(
    IconData icon,
    String label,
    AppDesignTokens tokens,
    Color primary,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primary.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: tokens.textSoft,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSearch(AppDesignTokens tokens, Color primary) {
    final hasQuery = _searchController.text.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumSearchField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            hintText: 'Search settings...',
            onCleared: _clearSearch,
          ),
          if (hasQuery) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 286),
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.panel.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: primary.withValues(alpha: 0.18)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 22,
                      spreadRadius: -10,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: _searchResults.isEmpty
                    ? PremiumEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No settings found',
                        subtitle:
                            'No settings match "${_searchController.text.trim()}"',
                      )
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: tokens.outline.withValues(alpha: 0.6),
                        ),
                        itemBuilder: (context, index) {
                          final result = _searchResults[index];
                          final entry = result.entry;
                          return PremiumListTile(
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: primary.withValues(alpha: 0.12),
                              child: Icon(entry.icon, color: primary, size: 18),
                            ),
                            title: entry.title,
                            subtitle:
                                '${entry.subtitle} · ${entry.description}',
                            trailing: Icon(
                              entry.opensSection
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_forward_ios_rounded,
                              color: primary.withValues(alpha: 0.8),
                              size: 15,
                            ),
                            onTap: () => _openSearchResult(result),
                          );
                        },
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSettingsHero() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = context.appTokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 150),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                WaifuProfiles.current.outfit,
                cacheWidth: fullBleedImageCacheWidth(context),
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.10),
                      Colors.black.withValues(alpha: 0.30),
                      theme.scaffoldBackgroundColor.withValues(alpha: 0.88),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.primary.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Text(
                      'SYSTEM CONTROL' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: colors.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Control Panel' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wake, background assist, persona behavior, and visual tuning.' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: tokens.textMuted,
                      fontSize: 11,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      // Responsive: wrap metrics on very narrow screens
                      final useWrap = constraints.maxWidth < 320;
                      final metrics = [
                        _heroMetric(
                          icon: Icons.hearing_rounded,
                          label: 'Wake',
                          value: _wakeWordEnabledByUser ? 'On' : 'Off',
                          accent: Colors.lightGreenAccent,
                        ),
                        _heroMetric(
                          icon: Icons.auto_mode_rounded,
                          label: 'Assist',
                          value: _assistantModeEnabled ? 'Live' : 'Manual',
                          accent: colors.primary,
                        ),
                        _heroMetric(
                          icon: Icons.favorite_rounded,
                          label: 'Persona',
                          value: WaifuProfiles.current.name,
                          accent: tokens.glowColor,
                        ),
                      ];
                      if (useWrap) {
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: metrics
                              .map(
                                (w) => SizedBox(
                                  width: (constraints.maxWidth - 10) / 2,
                                  child: w,
                                ),
                              )
                              .toList(),
                        );
                      }
                      return Row(
                        children: [
                          for (int i = 0; i < metrics.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(child: metrics[i]),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: accent, size: 15),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _backgroundTelemetryCard() {
    final tokens = context.appTokens;
    final colors = Theme.of(context).colorScheme;
    final lastRun = _formatBgTelemetryTime(_sp.backgroundLastRunTime);
    final lastSuccess = _formatBgTelemetryTime(_sp.backgroundLastSuccessTime);
    final lastHeal = _formatBgTelemetryTime(_sp.backgroundLastHealTime);
    final lastError = _sp.backgroundLastError.trim();
    final msg = _sp.backgroundLastMessagePreview.trim();
    final health = _sp.backgroundHealthScore;
    final healthColor = health >= 80
        ? Colors.lightGreenAccent
        : health >= 50
        ? Colors.amberAccent
        : Colors.redAccent;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: tokens.glassGradient,
        color: tokens.panelMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.monitor_heart_outlined,
                size: 16,
                color: Colors.tealAccent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Background Scheduler Health' /* TODO(i18n): extract string */,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: colors.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () async {
                  await proactive_worker.ensureProactiveBackgroundHealthy();
                  unawaited(_sp.refreshBackgroundTelemetry());
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Refresh' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.tealAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Health score: $health/100' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: healthColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'Last run: $lastRun' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11),
          ),
          Text(
            'Last success: $lastSuccess' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 11),
          ),
          if (_sp.backgroundHealCount > 0)
            Text(
              'Self-heals: ${_sp.backgroundHealCount} (last: $lastHeal)' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.orangeAccent,
                fontSize: 11,
              ),
            ),
          if (msg.isNotEmpty)
            Text(
              'Last message: ${msg.length > 70 ? '${msg.substring(0, 70)}…' : msg}',
              style: GoogleFonts.outfit(color: tokens.textSoft, fontSize: 11),
            ),
          if (lastError.isNotEmpty)
            Text(
              'Last error: ${lastError.length > 80 ? '${lastError.substring(0, 80)}…' : lastError}',
              style: GoogleFonts.outfit(color: Colors.redAccent, fontSize: 11),
            ),
        ],
      ),
    );
  }

  String _formatBgTelemetryTime(DateTime? dt) {
    if (dt == null) return 'never';
    return dt.toLocal().toString().split('.').first;
  }

  Widget _buildOutfitChangerCard() {
    // Default presets: active waifu first, then every waifu pack so switching
    // waifu pics is one tap. WaifuProfiles is the single source of truth.
    final waifu = WaifuProfiles.current;
    final List<String> defaultOutfits = [
      waifu.outfit,
      waifu.avatar,
      for (final w in WaifuProfiles.all)
        if (w.id != waifu.id) w.outfit,
      for (final w in WaifuProfiles.all)
        if (w.id != waifu.id) w.avatar,
    ];
    // User-picked system images (gallery/files) — persisted in `customOutfitPaths` `lib/core/providers/settings_provider.dart:128`
    final List<String> customOutfits = _sp.customOutfitPaths;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.checkroom_outlined,
                color: Colors.white.withValues(alpha: 0.7),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Outfit Changer' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_chatImageFromSystem)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orangeAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    'Custom Active' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.orangeAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Explainer — what outfit is used for
          Text(
            'Changes the waifu image in chat header & launcher companion. Pick a preset or add your own from phone storage (Gallery/Files).' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          // Horizontal chooser: presets + custom system picks
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount:
                  defaultOutfits.length +
                  customOutfits.length +
                  1, // +1 for Add tile
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                // Add new outfit tile at the end
                if (index == defaultOutfits.length + customOutfits.length) {
                  return GestureDetector(
                    onTap: () => _showOutfitSystemPickerSheet(),
                    child: Container(
                      width: 60,
                      height: 88,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.white.withValues(alpha: 0.06),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_rounded,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 22,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Add' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'System' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.38),
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                // Custom outfits (system files) — after defaults
                if (index >= defaultOutfits.length) {
                  final customIndex = index - defaultOutfits.length;
                  final path = customOutfits[customIndex];
                  final isSelected =
                      _chatImageFromSystem && _sp.customChatImagePath == path;
                  final file = File(path);
                  return GestureDetector(
                    onTap: () async {
                      await _sp.selectCustomOutfit(path);
                      updateState(() {});
                    },
                    onLongPress: () => _showCustomOutfitOptions(path),
                    child: Stack(
                      children: [
                        Container(
                          width: 60,
                          height: 88,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.orangeAccent
                                  : Colors.white.withValues(alpha: 0.10),
                              width: isSelected ? 2.2 : 1,
                            ),
                            image: DecorationImage(
                              image: file.existsSync()
                                  ? FileImage(file) as ImageProvider
                                  : AssetImage(WaifuProfiles.current.avatar),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        // System badge
                        Positioned(
                          top: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'FILE' /* TODO(i18n): extract string */,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 7,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        if (isSelected)
                          Positioned(
                            bottom: 4,
                            right: 4,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.orangeAccent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                          ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => _showCustomOutfitOptions(path),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.more_horiz_rounded,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                // Default asset outfit
                final outfit = defaultOutfits[index];
                final isSelected =
                    !_chatImageFromSystem && _selectedOutfit == outfit;
                return GestureDetector(
                  onTap: () {
                    if (_chatImageFromSystem) {
                      _resetCustomImages();
                    }
                    _setOutfit(outfit);
                  },
                  child: Container(
                    width: 60,
                    height: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? Colors.redAccent
                            : Colors.transparent,
                        width: 2,
                      ),
                      image: DecorationImage(
                        image: AssetImage(outfit),
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: isSelected
                        ? Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.redAccent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 10,
                              ),
                            ),
                          )
                        : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Hint for custom gallery
          if (customOutfits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Long-press a FILE outfit to remove it. ${customOutfits.length} custom outfit(s) saved on device.' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.30),
                  fontSize: 10,
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _imageActionBtn(
                label: 'Gallery',
                icon: Icons.photo_library_outlined,
                onTap: () => _pickImageFromGallery(forChatImage: true),
              ),
              _imageActionBtn(
                label: 'Files',
                icon: Icons.folder_open_rounded,
                onTap: () => _pickImageFromFiles(forChatImage: true),
              ),
              _imageActionBtn(
                label: 'Custom Logo',
                icon: Icons.add_photo_alternate_outlined,
                onTap: () => _pickImageFromGallery(forChatImage: false),
              ),
              if (_chatImageFromSystem ||
                  _appIconFromCustom ||
                  customOutfits.isNotEmpty)
                _imageActionBtn(
                  label: 'Reset',
                  icon: Icons.layers_clear_outlined,
                  onTap: () async {
                    // Clear current selection and also offer to clear gallery
                    await _resetCustomImages();
                    if (customOutfits.isNotEmpty && mounted) {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: const Color(0xFF1A0A2E),
                          title: Text(
                            'Clear custom outfits?' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          content: Text(
                            'Remove all ${customOutfits.length} saved FILE outfits from this chooser? (files stay on device)' /* TODO(i18n): extract string */,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(
                                'Keep' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                              ),
                              child: Text(
                                'Clear All' /* TODO(i18n): extract string */,
                                style: GoogleFonts.outfit(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        for (final p in List<String>.from(customOutfits)) {
                          await _sp.removeCustomOutfit(p);
                        }
                        updateState(() {});
                      }
                    } else {
                      updateState(() {});
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showOutfitSystemPickerSheet() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0A2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Add Outfit from System' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose an image from your phone storage. It will appear as a FILE outfit you can tap anytime.' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _sheetActionBtn(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    subtitle: 'Photos app',
                    color: tokens.glowColor,
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImageFromGallery(forChatImage: true);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _sheetActionBtn(
                    icon: Icons.folder_open_rounded,
                    label: 'Files',
                    subtitle: 'Any folder',
                    color: Colors.orangeAccent,
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImageFromFiles(forChatImage: true);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Tip: Use Files to pick from Downloads, Telegram, WhatsApp, etc.' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.30),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetActionBtn({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomOutfitOptions(String path) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0A2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: File(path).existsSync()
                          ? FileImage(File(path)) as ImageProvider
                          : AssetImage(WaifuProfiles.current.avatar),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        path.split('/').last,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        path,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'FILE outfit • Tap Use to apply' /* TODO(i18n): extract string */,
                        style: GoogleFonts.outfit(
                          color: Colors.orangeAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _sp
                          .removeCustomOutfit(path)
                          .then((_) => updateState(() {}));
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 16,
                      color: Colors.redAccent,
                    ),
                    label: Text(
                      'Remove' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: Colors.redAccent.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _sp
                          .selectCustomOutfit(path)
                          .then((_) => updateState(() {}));
                    },
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(
                      'Use' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(fontSize: 12),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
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

  Widget _imageActionBtn({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: tokens.glassGradient,
          color: tokens.panelMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tokens.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaifuCustomizationCard() {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    return Column(
      children: [
        // ── Custom Rules ──────────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.deepPurpleAccent.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.deepPurpleAccent.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.rule_rounded,
                    color: Colors.deepPurpleAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Custom Rules' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showEditDialog(
                      title: 'Custom Rules',
                      hint: 'e.g. Always reply in Hindi. Never use emojis.',
                      initial: _customRules,
                      maxLines: 5,
                      onSave: (val) async {
                        await FirestoreService().saveCustomRules(val);
                        updateState(() => _customRules = val);
                      },
                    ),
                    child: Text(
                      'Edit' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.deepPurpleAccent,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _customRules.trim().isEmpty
                    ? 'No custom rules. Tap Edit to add rules applied to every message.'
                    : _customRules.trim(),
                style: GoogleFonts.outfit(
                  color: _customRules.isEmpty
                      ? Colors.white.withValues(alpha: 0.38)
                      : Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                  height: 1.4,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        // ── Full Prompt Override ──────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tokens.glowColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.glowColor.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: tokens.glowColor,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Full Prompt Override' /* TODO(i18n): extract string */,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Replaces the entire waifu system prompt' /* TODO(i18n): extract string */,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showEditDialog(
                      title: 'Waifu Prompt Override',
                      hint:
                          'Write your own full system prompt. Leave empty for default ${WaifuProfiles.current.name}.',
                      initial: _waifuPromptOverride,
                      maxLines: 10,
                      onSave: (val) async {
                        await FirestoreService().saveWaifuPromptOverride(val);
                        updateState(() => _waifuPromptOverride = val);
                      },
                    ),
                    child: Text(
                      'Edit' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: tokens.glowColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _waifuPromptOverride.trim().isEmpty
                    ? 'Using default ${WaifuProfiles.current.name} persona. Tap Edit to fully customize.'
                    : '✅ Custom prompt active: "${_waifuPromptOverride.trim().substring(0, _waifuPromptOverride.trim().length.clamp(0, 60))}..."',
                style: GoogleFonts.outfit(
                  color: _waifuPromptOverride.isEmpty
                      ? Colors.white.withValues(alpha: 0.38)
                      : Colors.greenAccent,
                  fontSize: 11,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (_waifuPromptOverride.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    await FirestoreService().saveWaifuPromptOverride('');
                    updateState(() => _waifuPromptOverride = '');
                  },
                  child: Text(
                    'Clear & Use Default' /* TODO(i18n): extract string */,
                    style: GoogleFonts.outfit(
                      color: Colors.redAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Custom Background Images ──────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.tealAccent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.wallpaper_rounded,
                    color: Colors.tealAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Custom Backgrounds' /* TODO(i18n): extract string */,
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Add your own images for WaifuBackground' /* TODO(i18n): extract string */,
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.38),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Custom background assets list
              ..._buildCustomBackgroundAssetsList(),
              const SizedBox(height: 10),
              _imageActionBtn(
                label: 'Add Background Path',
                icon: Icons.add_photo_alternate_outlined,
                onTap: _showAddBackgroundDialog,
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCustomBackgroundAssetsList() {
    if (_sp.customBackgroundAssets.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            'No custom backgrounds yet. Add paths to your own images.' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 11,
            ),
          ),
        ),
      ];
    }
    return [
      // Toggle
      Container(
        decoration: BoxDecoration(
          color: _sp.useCustomBackgrounds
              ? Colors.tealAccent.withValues(alpha: 0.06)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _sp.useCustomBackgrounds
                ? Colors.tealAccent.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: PremiumSwitchTile(
          title: 'Use Custom' /* TODO(i18n): extract string */,
          value: _sp.useCustomBackgrounds,
          onChanged: (v) {
            _sp.useCustomBackgrounds = v;
            _sp.saveCustomBackgroundAssets();
            updateState(() {});
          },
          activeColor: Colors.tealAccent,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
        ),
      ),
      const SizedBox(height: 6),
      ...List.generate(_sp.customBackgroundAssets.length, (i) {
        final asset = _sp.customBackgroundAssets[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  asset.split('/').last,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: Colors.redAccent,
                ),
                onPressed: () {
                  _sp.removeCustomBackgroundAsset(i);
                  updateState(() {});
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        );
      }),
    ];
  }

  Widget _buildWeatherSettingsCard() {
    final tokens = context.appTokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LauncherColors.cyan.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LauncherColors.cyan.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.thunderstorm_rounded,
                color: LauncherColors.cyan,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weather Settings' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Powered by wttr.in (free, no key needed) & OpenWeatherMap' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // GPS Toggle
          _weatherToggle(
            icon: Icons.gps_fixed_rounded,
            label: 'Use GPS',
            subtitle: 'Auto-detect location for weather',
            value: _sp.weatherUseGps,
            onChanged: (v) {
              _sp.weatherUseGps = v;
              _sp.saveWeatherSettings();
              updateState(() {});
            },
          ),

          if (!_sp.weatherUseGps) ...[
            const SizedBox(height: 10),
            // City input
            Text(
              'Default City' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.54),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: tokens.panelElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.outline),
              ),
              child: TextFormField(
                key: ValueKey('weather_city_${_sp.weatherCity}'),
                initialValue: _sp.weatherCity,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'e.g. Tokyo, New York, London',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  border: InputBorder.none,
                ),
                onFieldSubmitted: (v) {
                  _sp.weatherCity = v.trim();
                  _sp.saveWeatherSettings();
                  updateState(() {});
                },
                onChanged: (v) {
                  _sp.weatherCity = v.trim();
                  _sp.saveWeatherSettings();
                },
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Unit toggle
          Row(
            children: [
              Expanded(
                child: Text(
                  'Unit' /* TODO(i18n): extract string */,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'C',
                    label: Text('°C' /* TODO(i18n): extract string */),
                  ),
                  ButtonSegment(
                    value: 'F',
                    label: Text('°F' /* TODO(i18n): extract string */),
                  ),
                ],
                selected: {_sp.weatherUnit},
                onSelectionChanged: (v) {
                  _sp.weatherUnit = v.first;
                  _sp.saveWeatherSettings();
                  updateState(() {});
                },
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Text(
            'City in settings is used when GPS is OFF. ' /* TODO(i18n): extract string */
            'wttr.in works worldwide with no API key.',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.30),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLauncherWidgetsCard() {
    const allWidgets = [
      ('smart_home', 'Smart Home', Icons.home_rounded),
      ('music_player', 'Music Player', Icons.music_note_rounded),
      ('activity_rings', 'Activity Rings', Icons.circle_outlined),
      ('world_clock', 'World Clock', Icons.public_rounded),
      ('battery_tips', 'Battery Tips', Icons.battery_std_rounded),
      ('pomodoro', 'Pomodoro Timer', Icons.timer_rounded),
      ('daily_quote', 'Daily Quote', Icons.format_quote_rounded),
      ('recent_apps', 'Recent Apps', Icons.history_rounded),
      ('magic_ball', 'Magic 8-Ball', Icons.games_rounded),
      ('system_stats', 'System Stats', Icons.memory_rounded),
      ('mini_calendar', 'Mini Calendar', Icons.calendar_month_rounded),
      ('quick_contacts', 'Quick Contacts', Icons.contacts_rounded),
      ('clock_face', 'Clock Face', Icons.access_time_rounded),
      ('habit_tracker', 'Habit Tracker', Icons.check_circle_outline_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amberAccent.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.widgets_rounded,
                color: Colors.amberAccent,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Toggle Widgets' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Show/hide launcher widgets' /* TODO(i18n): extract string */,
                      style: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.38),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...allWidgets.map((w) {
            final key = w.$1;
            final label = w.$2;
            final icon = w.$3;
            final enabled = _sp.launcherWidgetsEnabled[key] ?? true;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                decoration: BoxDecoration(
                  color: enabled
                      ? Colors.amberAccent.withValues(alpha: 0.06)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: enabled
                        ? Colors.amberAccent.withValues(alpha: 0.12)
                        : Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: PremiumSwitchTile(
                  title: label,
                  leading: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: enabled
                          ? Colors.amberAccent.withValues(alpha: 0.14)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      icon,
                      color: enabled
                          ? Colors.amberAccent
                          : Colors.white.withValues(alpha: 0.32),
                      size: 16,
                    ),
                  ),
                  value: enabled,
                  onChanged: (_) => _sp.toggleLauncherWidget(key),
                  activeColor: Colors.amberAccent,
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 10,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _weatherToggle({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: value
            ? LauncherColors.cyan.withValues(alpha: 0.06)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: value
              ? LauncherColors.cyan.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: PremiumSwitchTile(
        title: label,
        subtitle: subtitle,
        leading: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: value
                ? LauncherColors.cyan.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: value
                ? LauncherColors.cyan
                : Colors.white.withValues(alpha: 0.32),
            size: 16,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeColor: LauncherColors.cyan,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      ),
    );
  }

  Widget _buildBackupRestoreRow() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.teal.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.backup_rounded, color: Colors.teal, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Local Backup' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Export/import all settings as a JSON file.' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _backupBtn(
                  icon: Icons.file_upload_outlined,
                  label: 'Export',
                  onTap: () => _exportBackup(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _backupBtn(
                  icon: Icons.file_download_outlined,
                  label: 'Import',
                  onTap: () => _importBackup(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _backupBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.teal.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.teal.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.tealAccent),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: Colors.tealAccent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _exportBackup() {
    try {
      final data = _sp.exportSettings();
      final json = const JsonEncoder.withIndent('  ').convert(data);
      _saveFile(json);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e' /* TODO(i18n): extract string */),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.any);
      if (picked == null || picked.path == null) return;
      final file = File(picked.path!);
      if (!file.existsSync()) return;
      final json = file.readAsStringSync();
      final data = jsonDecode(json) as Map<String, dynamic>;
      await _sp.importSettings(data);
      if (mounted) {
        updateState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Settings restored successfully' /* TODO(i18n): extract string */,
            ),
            backgroundColor: Colors.teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Import failed: $e' /* TODO(i18n): extract string */),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _saveFile(String content) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${dir.path}/waifu_backup_$timestamp.json');
      await file.writeAsString(content);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved to ${file.path}' /* TODO(i18n): extract string */,
              style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
            ),
            backgroundColor: Colors.teal,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $e' /* TODO(i18n): extract string */),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildThemeModeToggleCard() {
    return Consumer<ThemeProvider>(
      builder: (context, themeProv, _) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: LauncherColors.secondary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: LauncherColors.secondary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'App Appearance' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildModeSegment(
                      themeProv,
                      ThemeVisualMode.system,
                      Icons.brightness_auto_rounded,
                      'System',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildModeSegment(
                      themeProv,
                      ThemeVisualMode.light,
                      Icons.light_mode_rounded,
                      'Light',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildModeSegment(
                      themeProv,
                      ThemeVisualMode.dark,
                      Icons.dark_mode_rounded,
                      'Dark',
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeSegment(
    ThemeProvider prov,
    ThemeVisualMode mode,
    IconData icon,
    String label,
  ) {
    final isSelected = prov.visualMode == mode;
    final color = isSelected
        ? LauncherColors.secondary
        : Colors.white.withValues(alpha: 0.38);
    return InkWell(
      onTap: () {
        HapticGate.run(HapticFeedback.selectionClick);
        prov.setVisualMode(mode);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? LauncherColors.secondary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? LauncherColors.secondary.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkModeScheduleCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LauncherColors.secondary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: LauncherColors.secondary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumSwitchTile(
            title: 'Auto Dark Mode' /* TODO(i18n): extract string */,
            subtitle:
                'Schedule dark theme at night' /* TODO(i18n): extract string */,
            leadingIcon: Icons.dark_mode_rounded,
            value: _sp.darkModeScheduleEnabled,
            onChanged: (v) {
              _sp.darkModeScheduleEnabled = v;
              _sp.saveDarkModeSchedule();
              updateState(() {});
            },
            activeColor: LauncherColors.secondary,
            padding: EdgeInsets.zero,
          ),
          if (_sp.darkModeScheduleEnabled) ...[
            const SizedBox(height: 14),
            _scheduleTimeRow('Start at', _sp.darkModeStartHour, (v) {
              _sp.darkModeStartHour = v;
              _sp.saveDarkModeSchedule();
              updateState(() {});
            }),
            const SizedBox(height: 10),
            _scheduleTimeRow('End at', _sp.darkModeEndHour, (v) {
              _sp.darkModeEndHour = v;
              _sp.saveDarkModeSchedule();
              updateState(() {});
            }),
          ],
        ],
      ),
    );
  }

  Widget _scheduleTimeRow(
    String label,
    int currentHour,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Slider(
            value: currentHour.toDouble(),
            min: 0,
            max: 23,
            divisions: 23,
            activeColor: LauncherColors.secondary,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 44,
          child: Text(
            '${currentHour.toString().padLeft(2, '0')}:00',
            textAlign: TextAlign.end,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  void _showAddBackgroundDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final tokens = ctx.appTokens;
        return AlertDialog(
          title: Text(
            'Add Background Image' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Enter asset path (e.g. assets/img/my_image.jpg)\nor pick from gallery' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(
                  color: tokens.textMuted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'assets/img/your_image.png',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  prefixIcon: Icon(
                    Icons.image_outlined,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(color: tokens.textMuted),
              ),
            ),
            FilledButton.icon(
              onPressed: () async {
                final path = ctrl.text.trim();
                if (path.isNotEmpty) {
                  await _sp.addCustomBackgroundAsset(path);
                  await _sp.saveCustomBackgroundAssets();
                  updateState(() {});
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add' /* TODO(i18n): extract string */),
            ),
          ],
        );
      },
    );
  }

  void _showEditDialog({
    required String title,
    required String hint,
    required String initial,
    required int maxLines,
    required Future<void> Function(String) onSave,
  }) {
    final ctrl = TextEditingController(text: initial);
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final tokens = ctx.appTokens;
        return AlertDialog(
          title: Text(
            title,
            style: GoogleFonts.outfit(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: TextField(
              controller: ctrl,
              maxLines: maxLines,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                labelText: 'Prompt',
                hintText: hint,
                helperText: 'Changes save immediately to the assistant config.',
                helperMaxLines: 2,
                prefixIcon: Icon(
                  Icons.edit_note_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(color: tokens.textMuted),
              ),
            ),
            FilledButton.icon(
              onPressed: () async {
                await onSave(ctrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.cloud_upload_rounded),
              label: Text(
                'Save to Cloud' /* TODO(i18n): extract string */,
                style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color activeColor,
  }) {
    return Builder(
      builder: (context) {
        final tokens = context.appTokens;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            decoration: BoxDecoration(
              color: value
                  ? activeColor.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: PremiumSwitchTile(
              title: label,
              subtitle: subtitle,
              leading: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: value
                      ? LinearGradient(
                          colors: [
                            activeColor.withValues(alpha: 0.28),
                            activeColor.withValues(alpha: 0.10),
                          ],
                        )
                      : LinearGradient(
                          colors: [tokens.panelElevated, tokens.panelMuted],
                        ),
                  border: Border.all(
                    color: value
                        ? activeColor.withValues(alpha: 0.35)
                        : tokens.outline,
                  ),
                ),
                child: Icon(
                  icon,
                  color: value ? activeColor : tokens.textSoft,
                  size: 18,
                ),
              ),
              value: value,
              onChanged: onChanged,
              activeColor: activeColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _searchFocusNode.dispose();
    _settingsScrollController.dispose();
    super.dispose();
  }
}

class _CallMonitorTestPanel extends StatefulWidget {
  final CallMonitorService cm;
  const _CallMonitorTestPanel({required this.cm});

  @override
  State<_CallMonitorTestPanel> createState() => _CallMonitorTestPanelState();
}

class _CallMonitorTestPanelState extends State<_CallMonitorTestPanel> {
  final _numberCtrl = TextEditingController(text: '9348720753');
  bool _busy = false;
  StreamSubscription<SmsTrackingStatus>? _smsStatusSub;
  SmsTrackingStatus? _tracking;
  int? _activeRequestId;

  @override
  void initState() {
    super.initState();
    _smsStatusSub = widget.cm.smsStatusStream.listen((status) {
      if (!mounted) return;
      if (_activeRequestId == null ||
          status.requestId == _activeRequestId ||
          (_tracking != null && status.createdAtMs >= _tracking!.createdAtMs)) {
        setState(() {
          _tracking = status;
          _activeRequestId = status.requestId;
        });
      }
    });
    unawaited(_restoreSmsTracking());
  }

  Future<void> _restoreSmsTracking() async {
    await widget.cm.refreshSmsTracking();
    if (!mounted) return;
    final latest = widget.cm.latestSmsTracking;
    if (latest != null && _activeRequestId == null) {
      setState(() {
        _tracking = latest;
        _activeRequestId = latest.requestId;
      });
    }
  }

  Future<void> _grant() async {
    setState(() => _busy = true);
    try {
      final granted = await widget.cm.requestPermissions();
      final phoneStateOk =
          granted['android.permission.READ_PHONE_STATE'] == true;
      final callLogOk = granted['android.permission.READ_CALL_LOG'] == true;
      final smsOk = granted['android.permission.SEND_SMS'] == true;
      final nlEnabled = await AndroidBridge.instance
          .isNotificationListenerEnabled();
      final needNotif = !callLogOk && !nlEnabled;
      final needApp = !phoneStateOk || !smsOk || (!callLogOk && !nlEnabled);
      if (needApp || needNotif) {
        if (!mounted) return;
        final action = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text(
              'Permissions required' /* TODO(i18n): extract string */,
            ),
            content: const Text(
              'Call Monitor needs "Phone & call logs" and "SMS" access. '
              'On Android 11+ these are restricted. Enabling Notification Access '
              'adds a backup that reads the missed-call notification directly.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'later'),
                child: const Text('Later' /* TODO(i18n): extract string */),
              ),
              if (needNotif)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'notif'),
                  child: const Text(
                    'Notification Access' /* TODO(i18n): extract string */,
                  ),
                ),
              if (needApp)
                TextButton(
                  onPressed: () => Navigator.pop(ctx, 'app'),
                  child: const Text(
                    'App Settings' /* TODO(i18n): extract string */,
                  ),
                ),
            ],
          ),
        );
        if (action == 'app') await AndroidBridge.instance.openAppSettings();
        if (action == 'notif') {
          await AndroidBridge.instance.openNotificationListenerSettings();
        }
      }
      if (!mounted) return;
      final allOk = phoneStateOk && smsOk && (callLogOk || nlEnabled);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            allOk
                ? '✅ Call detection and SMS permissions are ready'
                : 'Call detection needs Phone State and Call Log; sending needs SMS permission and a default SMS SIM. Enable these in Settings, then retry.',
          ),
          backgroundColor: allOk ? Colors.green : Colors.orange,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendTest() async {
    final number = _numberCtrl.text.trim();
    if (number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a phone number first' /* TODO(i18n): extract string */,
          ),
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _activeRequestId = null;
      _tracking = null;
    });
    try {
      final receipt = await widget.cm.sendTestSmsTracked(
        number,
        "📞 Hey! This is a test auto-reply from your ${WaifuProfiles.current.name} ${WaifuProfiles.currentPetName}~ I'll catch your call soon! 💕",
      );
      if (!mounted) return;
      setState(() {
        _activeRequestId = receipt.requestId;
        _tracking = widget.cm.smsTrackingFor(receipt.requestId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            receipt.accepted
                ? '✅ SIM accepted the SMS for $number. Delivery status is tracked below.'
                : '❌ SMS failed — grant SMS permission, check the number, and select an SMS SIM in Android settings',
          ),
          backgroundColor: receipt.accepted ? Colors.green : Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _simulate() async {
    final number = _numberCtrl.text.trim();
    if (number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a phone number first' /* TODO(i18n): extract string */,
          ),
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _activeRequestId = null;
      _tracking = null;
    });
    try {
      final receipt = await widget.cm.sendTestReplyTracked(number);
      if (!mounted) return;
      setState(() {
        _activeRequestId = receipt.requestId;
        _tracking = widget.cm.smsTrackingFor(receipt.requestId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            receipt.accepted
                ? '✅ SIM accepted the reply for $number. Delivery status is tracked below.'
                : '❌ Reply failed — grant SMS permission, check the number, and select an SMS SIM in Android settings',
          ),
          backgroundColor: receipt.accepted ? Colors.green : Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _smsStatusSub?.cancel();
    _numberCtrl.dispose();
    super.dispose();
  }

  Widget _statusRow({
    required String title,
    required String detail,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  detail,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _smsTrackerCard() {
    final tracking = _tracking;
    if (tracking == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final completeSend = tracking.sentParts == tracking.totalParts;
    final sendFailed =
        tracking.status == 'all_methods_failed' ||
        (tracking.sendFailedParts > 0 &&
            tracking.transportStage == 'sms' &&
            !tracking.smsAccepted &&
            !tracking.mmsAccepted);
    final sendMethodText = switch (tracking.status) {
      'mms_sending' => 'SMS failed; sending the MMS card',
      'mms_sent' => 'MMS card accepted by Android',
      'both_sending' => 'Retrying SMS and MMS',
      'both_accepted' =>
        'SMS accepted: ${tracking.smsAccepted ? 'yes' : 'no'}; MMS accepted: ${tracking.mmsAccepted ? 'yes' : 'no'}',
      'all_methods_failed' => 'SMS and MMS both failed',
      _ =>
        sendFailed
            ? '${tracking.sendFailedParts} SMS part(s) failed'
            : tracking.smsAccepted || completeSend
            ? 'SMS accepted for sending'
            : 'Waiting for Android send result (${tracking.sentParts}/${tracking.totalParts})',
    };
    final sendMethodComplete =
        tracking.smsAccepted ||
        tracking.mmsAccepted ||
        tracking.status == 'all_methods_failed';
    final sendMethodFailed =
        tracking.status == 'all_methods_failed' ||
        (sendFailed && tracking.transportStage == 'sms');
    final delivered = tracking.status == 'delivered';
    final deliveryFailed = tracking.status == 'delivery_failed';
    final unconfirmed = tracking.status == 'unconfirmed';
    final fallbackAccepted =
        tracking.status == 'mms_sent' || tracking.status == 'both_accepted';
    final deliveryColor = delivered
        ? Colors.green
        : deliveryFailed || sendFailed
        ? Colors.red
        : unconfirmed || fallbackAccepted
        ? Colors.orange
        : theme.colorScheme.primary;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: deliveryColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SMS DELIVERY TRACKER',
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'To ${tracking.number}',
            style: GoogleFonts.outfit(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          _statusRow(
            title: 'Send method',
            detail: sendMethodText,
            icon: sendMethodFailed
                ? Icons.error_outline
                : sendMethodComplete
                ? Icons.check_circle_outline
                : Icons.sync,
            color: sendMethodFailed
                ? Colors.red
                : sendMethodComplete
                ? Colors.green
                : theme.colorScheme.primary,
          ),
          _statusRow(
            title: 'Latest status',
            detail: tracking.displayStatus,
            icon: delivered
                ? Icons.mark_email_read_outlined
                : deliveryFailed || sendFailed
                ? Icons.error_outline
                : unconfirmed
                ? Icons.help_outline
                : Icons.hourglass_top,
            color: deliveryColor,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppDesignTokens>()!;
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TEST & PERMISSIONS' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _numberCtrl,
            keyboardType: TextInputType.phone,
            style: GoogleFonts.outfit(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Phone number (e.g. 9348720753)',
              prefixIcon: const Icon(Icons.phone_android_outlined, size: 18),
              filled: true,
              fillColor: Theme.of(
                context,
              ).colorScheme.surface.withValues(alpha: 0.6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accent.withValues(alpha: 0.3)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _testButton(
                  label: 'Grant Permissions',
                  icon: Icons.security_outlined,
                  color: Colors.orangeAccent,
                  onTap: _busy ? null : _grant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _testButton(
                  label: 'Send Test SMS',
                  icon: Icons.sms_outlined,
                  color: accent,
                  onTap: _busy ? null : _sendTest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: _testButton(
              label: 'Simulate Missed Call',
              icon: Icons.phone_missed_outlined,
              color: tokens.glowColor,
              onTap: _busy ? null : _simulate,
            ),
          ),
          _smsTrackerCard(),
        ],
      ),
    );
  }

  Widget _testButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_busy)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleDriveBackupWidget extends StatelessWidget {
  const _GoogleDriveBackupWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blueAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_sync_rounded,
                color: Colors.blueAccent,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Cloud Sync (Active)' /* TODO(i18n): extract string */,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Your chats and memories are automatically synced to Firebase Cloud Firestore.' /* TODO(i18n): extract string */,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.54),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

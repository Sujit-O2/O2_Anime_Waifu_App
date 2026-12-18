import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/platform/platform_info.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
// ignore: avoid_web_libraries_in_flutter — native-only custom-media File
// paths (AL32: picker flows return null on Web, so these never run there).
import 'dart:io';
import 'dart:convert';

import 'package:anime_waifu/services/ai_personalization/assistant_mode_service.dart';
import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:anime_waifu/services/battery/battery_simulator_service.dart';
import 'package:anime_waifu/services/diagnostics/why_engine.dart';
import 'package:anime_waifu/services/security/secure_key_service.dart';
import 'package:anime_waifu/services/utilities_core/proactive_worker.dart'
    as proactive_worker;
import 'package:anime_waifu/services/utilities_core/weather_service.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/core/repositories/settings_repository.dart';

import 'package:anime_waifu/utils/app_logger.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// SettingsProvider
///
/// Extracted from _ChatHomePageState. Manages ALL user preferences including:
/// • UI settings (timestamps, haptic, chat text size, etc.)
/// • Voice model and TTS settings
/// • Outfit/wallpaper/custom images
/// • Dev config overrides (API keys, model, URL)
/// • Assistant mode toggles (proactive, random, etc.)
/// ─────────────────────────────────────────────────────────────────────────────
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsRepository? repository})
    : _repository = repository ?? SettingsRepository();
  // ── Pref keys ───────────────────────────────────────────────────────────
  static const String _showTimestampsPrefKey = 'show_msg_timestamps_v1';
  static const String _hapticFeedbackPrefKey = 'haptic_feedback_v1';
  static const String _wakePopupPrefKey = 'wake_popup_enabled';
  static const String _responseLengthPrefKey = 'response_length_mode_v1';
  static const String _kiloModelPrefKey = 'kilo_model_v1';
  static const String _chatTextSizePrefKey = 'chat_text_size_v1';
  static const String _autoScrollChatPrefKey = 'auto_scroll_chat_v1';
  static const String _ttsSpeedPrefKey = 'tts_speed_v1';
  static const String _soundOnWakePrefKey = 'sound_on_wake_v1';
  static const String _showChatHintPrefKey = 'show_chat_hint_v1';
  static const String _wallpaperBrightnessPrefKey = 'wallpaper_brightness_v1';
  static const String _outfitPrefKey = PrefsKeys.outfitV1;
  static const String _customChatImagePathPrefKey = 'custom_chat_image_path_v1';
  static const String _chatImageFromSystemPrefKey = 'chat_image_from_system_v1';
  static const String _customAppIconPathPrefKey = 'custom_app_icon_path_v1';
  static const String _appIconFromCustomPrefKey = 'app_icon_from_custom_v1';
  static const String _customOutfitPathsPrefKey = 'custom_outfit_paths_v1';
  static const String _customFavoritesPrefKey = 'custom_favorites_v1';
  static const String _customContactsPrefKey = 'custom_quick_contacts_v1';
  static const String _customBackgroundAssetsPrefKey =
      'custom_background_assets_v1';
  static const String _launcherWidgetSettingsPrefKey =
      'launcher_widget_settings_v2';
  static const String _backgroundPickModePrefKey =
      'background_pick_mode_v1'; // 'random' | 'single'
  static const String _weatherCityPrefKey = 'weather_city_v1';
  static const String _weatherUnitPrefKey = 'weather_unit_v1'; // 'C' | 'F'
  static const String _weatherUseGpsPrefKey = 'weather_use_gps_v1';
  static const String _dualVoiceEnabledPrefKey = 'dual_voice_enabled_v1';
  static const String _dualVoiceSecondaryPrefKey = 'dual_voice_secondary_v1';
  static const String _liteModeEnabledPrefKey = 'lite_mode_enabled_v1';
  static const String _appLockEnabledPrefKey = 'app_lock_enabled';
  static const String _adultModeEnabledPrefKey = 'adult_mode_enabled';
  static const String _dailyRitualAutoShowPrefKey = 'daily_ritual_auto_show_v1';
  static const String _sttProviderPrefKey = 'stt_provider_v1';
  static const String _trueBackgroundProactiveEnabledPrefKey =
      'true_background_proactive_enabled';
  static const String _proactiveIntervalSecondsPrefKey =
      'proactive_interval_seconds_v2';
  static const String _proactiveRandomIntervalPrefKey =
      'proactive_random_interval_v1';
  static const String _glassModeEnabledPrefKey = 'glass_mode_enabled_v1';

  final SettingsRepository _repository;
  final ImagePicker _imagePicker = ImagePicker();
  Future<void> _launcherWidgetSettingsWriteQueue = Future<void>.value();

  SettingsRepository _prefs() => _repository;

  // ── Dev config pref keys ────────────────────────────────────────────────
  static const String _devApiKeyPrefKey = 'dev_api_key_override';
  static const String _devModelPrefKey = 'dev_model_override';
  static const String _devApiUrlPrefKey = 'dev_api_url_override';
  static const String _devSystemQueryPrefKey = 'dev_system_query';
  static const String _devWakeKeyPrefKey = 'dev_wake_key_override';
  static const String _devTtsApiKeyPrefKey = 'dev_tts_api_key_override';
  static const String _devTtsModelPrefKey = 'dev_tts_model_override';
  static const String _devTtsVoicePrefKey = 'dev_tts_voice_override';
  static const String _devBrevoPrefKey = 'dev_brevo_api_key_override';
  static const String _devSttLangPrefKey = 'dev_stt_lang_override';
  static const String _devSttTimeoutPrefKey = 'dev_stt_timeout_override';

  // ── Advanced pref keys ──────────────────────────────────────────────────
  static const String _advancedMemoryLimitPrefKey =
      'flutter.advanced_memory_limit';
  static const String _advancedDebugLogsPrefKey = 'flutter.advanced_debug_logs';
  static const String _advancedStrictWakePrefKey =
      'flutter.advanced_strict_wake';

  // ── UI Settings ─────────────────────────────────────────────────────────
  bool showMessageTimestamps = false;
  bool hapticFeedbackEnabled = true;
  bool wakePopupEnabled = true;
  bool soundOnWake = true;
  bool showChatHint = true;
  double wallpaperBrightness = 0.7;
  String responseLengthMode = 'Normal';

  /// User-selected Kilo free model id; empty means "use .env KILO_MODEL".
  String kiloModel = '';
  String chatTextSize = 'Medium';
  bool autoScrollChat = true;
  double ttsSpeed = 1.0;
  bool _darkModeEnabled = false;
  bool get darkModeEnabled => _darkModeEnabled;
  set darkModeEnabled(bool v) {
    _darkModeEnabled = v;
    notifyListeners();
    _prefs().setBool('dark_mode_enabled', v);
  }

  bool darkModeScheduleEnabled = false;
  int darkModeStartHour = 20; // 8 PM
  int darkModeEndHour = 7; // 7 AM
  bool liteModeEnabled = false;
  bool glassModeEnabled = true;
  bool appLockEnabled = false;
  bool adultModeEnabled = false;
  // FEAT-AI-009: Tier-2 friendly in-character guardrail redirections.
  bool guardrailTier2Enabled = true;
  bool dailyRitualAutoShow = true;
  bool notificationsAllowed = false;

  // ── STT Provider ─────────────────────────────────────────────────────
  String sttProvider =
      'android'; // Android Speech Recognizer via speech_to_text

  // ── Outfit / Custom images ──────────────────────────────────────────────
  String selectedOutfit = WaifuProfiles.current.outfit;
  bool chatImageFromSystem = false;
  bool appIconFromCustom = false;
  String? customChatImagePath;
  String? customAppIconPath;

  /// Gallery of user-picked system outfits (file paths) — shown in outfit chooser `lib/screens/utilities/main_settings.dart:3022`
  List<String> customOutfitPaths = [];

  // ── Custom Favorites ────────────────────────────────────────────────────
  List<Map<String, dynamic>> customFavorites = [];

  // ── Custom Quick Contacts ────────────────────────────────────────────
  List<Map<String, dynamic>> customQuickContacts = [];

  // ── Custom Background Assets ──────────────────────────────────────────
  List<String> customBackgroundAssets = [];
  bool useCustomBackgrounds = false;
  String backgroundPickMode = 'random'; // 'random' | 'single'
  String backgroundSingleAsset = '';

  // ── Launcher Widgets ────────────────────────────────────────────────────
  Map<String, bool> launcherWidgetsEnabled = {
    'zero_two_companion': true,
    'tasks': true,
    'wellness_dashboard': true,
    'music_player': true,
    'pomodoro': true,
    'recent_apps': true,
    'news_headlines': true,
    'screen_time': true,
    'analytics_dashboard': true,
    'smart_search': false,
    'expense_tracker': true,
  };

  /// Widget grid sizes: 'small' (1-col), 'medium' (2-col), 'large' (2-col + tall).
  Map<String, String> launcherWidgetSizes = {
    'zero_two_companion': 'medium',
    'tasks': 'medium',
    'music_player': 'large',
    'recent_apps': 'large',
    'news_headlines': 'medium',
    'screen_time': 'large',
  };

  /// Default widget display order (keys must match registry).
  /// Users can reorder via drag-and-drop on the launcher.
  List<String> launcherWidgetOrder = [
    'zero_two_companion',
    'tasks',
    'music_player',
    'recent_apps',
    'pomodoro',
    'news_headlines',
    'smart_search',
    'expense_tracker',
  ];

  // ── Weather ─────────────────────────────────────────────────────────────
  String weatherCity = '';
  String weatherUnit = 'C';
  bool weatherUseGps = true;

  // ── Dual Voice ──────────────────────────────────────────────────────────
  bool dualVoiceEnabled = false;
  String dualVoiceSecondary = 'alloy';
  int dualVoiceTurn = 0;

  // ── Advanced ────────────────────────────────────────────────────────────
  int advancedMemoryLimit = 15;
  bool advancedDebugLogs = false;
  bool advancedStrictWake = false;

  // ── Onboarding ────────────────────────────────────────────────────────────
  bool onboardingCompleted = false;

  // ── Dev Config ──────────────────────────────────────────────────────────
  String devApiKeyOverride = '';
  String devModelOverride = '';
  String devApiUrlOverride = '';
  String devSystemQuery = '';
  String devWakeKeyOverride = '';
  String devTtsApiKeyOverride = '';
  String devTtsModelOverride = '';
  String devTtsVoiceOverride = '';
  String devBrevoApiKeyOverride = '';
  String devSttLangOverride = '';
  int devSttTimeoutOverride = 0;

  // ── Proactive / Idle Settings ───────────────────────────────────────────
  int idleDurationSeconds = 600;
  int proactiveIntervalSeconds = 1800; // 30 min — battery optimized
  bool idleTimerEnabled = true;
  bool proactiveEnabled = true;
  bool proactiveRandomEnabled = true;
  bool proactiveRandomInterval = true; // 1-5 hour random interval
  bool trueBackgroundProactiveEnabled = false;
  int backgroundLastRunEpochMs = 0;
  int backgroundLastSuccessEpochMs = 0;
  int backgroundLastHealEpochMs = 0;
  int backgroundHealCount = 0;
  String backgroundLastError = '';
  String backgroundLastMessagePreview = '';

  // ── Derived Getters ─────────────────────────────────────────────────────
  double get chatFontSize {
    switch (chatTextSize) {
      case 'Small':
        return 12.0;
      case 'Large':
        return 16.0;
      default:
        return 14.0;
    }
  }

  String get responseLengthInstruction {
    switch (responseLengthMode) {
      case 'Short':
        return ' STRICT LIMIT: reply in ONE short sentence under 12 words. No lists, no summaries, no explanations unless explicitly asked.';
      case 'Detailed':
        return ' Provide a detailed response, up to 100 words.';
      default:
        return '';
    }
  }

  String get chatImageAsset => selectedOutfit;
  String get appIconImageAsset => WaifuProfiles.current.appIcon;
  String? get effectiveChatCustomPath =>
      chatImageFromSystem ? customChatImagePath : null;
  String? get effectiveAppIconCustomPath =>
      appIconFromCustom ? customAppIconPath : null;

  Duration get idleDuration => Duration(seconds: idleDurationSeconds);
  Duration get proactiveInterval => Duration(seconds: proactiveIntervalSeconds);
  DateTime? get backgroundLastRunTime => backgroundLastRunEpochMs > 0
      ? DateTime.fromMillisecondsSinceEpoch(backgroundLastRunEpochMs)
      : null;
  DateTime? get backgroundLastSuccessTime => backgroundLastSuccessEpochMs > 0
      ? DateTime.fromMillisecondsSinceEpoch(backgroundLastSuccessEpochMs)
      : null;
  DateTime? get backgroundLastHealTime => backgroundLastHealEpochMs > 0
      ? DateTime.fromMillisecondsSinceEpoch(backgroundLastHealEpochMs)
      : null;
  int get backgroundHealthScore {
    var score = trueBackgroundProactiveEnabled ? 40 : 10;
    if (backgroundLastRunEpochMs > 0) score += 25;
    if (backgroundLastSuccessEpochMs > 0) score += 25;
    if (backgroundLastError.trim().isNotEmpty) score -= 20;
    if (backgroundHealCount > 0) score -= 5;
    return score.clamp(0, 100);
  }

  String get effectiveTtsApiKey {
    if (devTtsApiKeyOverride.trim().isNotEmpty) {
      return devTtsApiKeyOverride.trim();
    }
    return (const bool.hasEnvironment('API_KEY')
            ? const String.fromEnvironment('API_KEY')
            : null) ??
        '';
  }

  String get effectiveTtsModel {
    if (devTtsModelOverride.trim().isNotEmpty) {
      return devTtsModelOverride.trim();
    }
    return 'canopylabs/orpheus-v1-english';
  }

  String get effectiveTtsVoice {
    if (devTtsVoiceOverride.trim().isNotEmpty) {
      return devTtsVoiceOverride.trim();
    }
    return 'autumn';
  }

  ImageProvider imageProviderFor({
    required String assetPath,
    required String? customPath,
  }) {
    if (customPath != null && customPath.trim().isNotEmpty) {
      if (customPath.startsWith('assets/')) {
        return AssetImage(customPath);
      }
      final file = File(customPath.trim());
      if (file.existsSync()) {
        return FileImage(file);
      }
    }
    return AssetImage(assetPath);
  }

  // ═════════════════════════════════════════════════════════════════════════
  // Load / Save Methods
  // ═════════════════════════════════════════════════════════════════════════

  Future<void> loadAll() async {
    final prefs = _prefs();
    _loadNewSettingsFromPrefs(prefs);
    _loadOutfitFromPrefs(prefs);
    _loadCustomImagePathsFromPrefs(prefs);
    await _loadDevConfigFromPrefs(prefs);
    _loadAdvancedSettingsFromPrefs(prefs);
    _loadCustomContactsFromPrefs(prefs);
    await loadCustomBackgroundAssets();
    await loadLauncherWidgetSettings();
    await loadWeatherSettings();
    await _loadOnboardingStatus();
    await refreshBackgroundTelemetry(notify: false);
    notifyListeners();
  }

  Future<void> refreshBackgroundTelemetry({bool notify = true}) async {
    final telemetry = await proactive_worker.getProactiveBackgroundTelemetry();
    backgroundLastRunEpochMs = (telemetry['lastRunEpochMs'] as int?) ?? 0;
    backgroundLastSuccessEpochMs =
        (telemetry['lastSuccessEpochMs'] as int?) ?? 0;
    backgroundLastHealEpochMs = (telemetry['lastHealEpochMs'] as int?) ?? 0;
    backgroundHealCount = (telemetry['healCount'] as int?) ?? 0;
    backgroundLastError = (telemetry['lastError'] as String?) ?? '';
    backgroundLastMessagePreview = (telemetry['lastMessage'] as String?) ?? '';
    if (notify) notifyListeners();
  }

  Future<void> loadNewSettings() async {
    final prefs = _prefs();
    _loadNewSettingsFromPrefs(prefs);
    notifyListeners();
  }

  void _loadNewSettingsFromPrefs(SettingsRepository prefs) {
    _darkModeEnabled = prefs.getBool('dark_mode_enabled') ?? false;
    showMessageTimestamps = prefs.getBool(_showTimestampsPrefKey) ?? false;
    hapticFeedbackEnabled = prefs.getBool(_hapticFeedbackPrefKey) ?? true;
    // AL23: mirror the persisted haptic preference into the process-global
    // gate so context-less services honor it too.
    HapticGate.sync(hapticFeedbackEnabled);
    wakePopupEnabled = prefs.getBool(_wakePopupPrefKey) ?? true;
    soundOnWake = prefs.getBool(_soundOnWakePrefKey) ?? true;
    showChatHint = prefs.getBool(_showChatHintPrefKey) ?? true;
    wallpaperBrightness = (prefs.getDouble(_wallpaperBrightnessPrefKey) ?? 0.7)
        .clamp(0.0, 1.0);
    responseLengthMode = prefs.getString(_responseLengthPrefKey) ?? 'Normal';
    kiloModel = prefs.getString(_kiloModelPrefKey) ?? '';
    if (kiloModel == KiloGatewayService.legacyFastModel) {
      kiloModel = KiloGatewayService.defaultModel;
    }
    chatTextSize = prefs.getString(_chatTextSizePrefKey) ?? 'Medium';
    autoScrollChat = prefs.getBool(_autoScrollChatPrefKey) ?? true;
    ttsSpeed = (prefs.getDouble(_ttsSpeedPrefKey) ?? 1.0).clamp(0.5, 2.0);
    darkModeScheduleEnabled = prefs.getBool('dark_mode_schedule_v1') ?? false;
    darkModeStartHour = prefs.getInt('dark_mode_start_hour_v1') ?? 20;
    darkModeEndHour = prefs.getInt('dark_mode_end_hour_v1') ?? 7;
    liteModeEnabled = prefs.getBool(_liteModeEnabledPrefKey) ?? false;
    glassModeEnabled = prefs.getBool(_glassModeEnabledPrefKey) ?? true;
    appLockEnabled = prefs.getBool(_appLockEnabledPrefKey) ?? false;
    adultModeEnabled = prefs.getBool(_adultModeEnabledPrefKey) ?? false;
    guardrailTier2Enabled =
        prefs.getBool(PrefsKeys.guardrailTier2Enabled) ?? true;
    dailyRitualAutoShow = prefs.getBool(_dailyRitualAutoShowPrefKey) ?? true;
    dualVoiceEnabled = prefs.getBool(_dualVoiceEnabledPrefKey) ?? false;
    dualVoiceSecondary = prefs.getString(_dualVoiceSecondaryPrefKey) ?? 'alloy';
    sttProvider = 'android';
    trueBackgroundProactiveEnabled =
        prefs.getBool(_trueBackgroundProactiveEnabledPrefKey) ?? false;
    proactiveIntervalSeconds =
        (prefs.getInt(_proactiveIntervalSecondsPrefKey) ?? 6 * 60 * 60).clamp(
          15 * 60,
          24 * 60 * 60,
        );
    proactiveRandomInterval =
        prefs.getBool(_proactiveRandomIntervalPrefKey) ?? true;
  }

  Future<void> loadOutfitPreference() async {
    final prefs = _prefs();
    _loadOutfitFromPrefs(prefs);
    notifyListeners();
  }

  void _loadOutfitFromPrefs(SettingsRepository prefs) {
    selectedOutfit =
        prefs.getString(_outfitPrefKey) ?? WaifuProfiles.current.outfit;
  }

  Future<void> loadCustomImagePaths() async {
    final prefs = _prefs();
    _loadCustomImagePathsFromPrefs(prefs);
    notifyListeners();
  }

  void _loadCustomImagePathsFromPrefs(SettingsRepository prefs) {
    customChatImagePath = prefs.getString(_customChatImagePathPrefKey);
    chatImageFromSystem = prefs.getBool(_chatImageFromSystemPrefKey) ?? false;
    customAppIconPath = prefs.getString(_customAppIconPathPrefKey);
    appIconFromCustom = prefs.getBool(_appIconFromCustomPrefKey) ?? false;
    final outfitJson = prefs.getString(_customOutfitPathsPrefKey);
    if (outfitJson != null) {
      try {
        customOutfitPaths = List<String>.from(jsonDecode(outfitJson) as List);
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse custom outfit paths (bad format): $e',
        );
        customOutfitPaths = [];
      } catch (e) {
        AppLogger.warn('Settings', 'Failed to load custom outfit paths: $e');
        customOutfitPaths = [];
      }
    }
    // Migrate single custom path into gallery if not already present
    final currentCustomPath = customChatImagePath;
    if (currentCustomPath != null &&
        currentCustomPath.isNotEmpty &&
        !customOutfitPaths.contains(currentCustomPath)) {
      customOutfitPaths.add(currentCustomPath);
    }
  }

  Future<void> loadDevConfig() async {
    final prefs = _prefs();
    await _loadDevConfigFromPrefs(prefs);
    notifyListeners();
  }

  Future<void> _loadDevConfigFromPrefs(SettingsRepository prefs) async {
    devModelOverride = prefs.getString(_devModelPrefKey) ?? '';
    devApiUrlOverride = prefs.getString(_devApiUrlPrefKey) ?? '';
    devSystemQuery = prefs.getString(_devSystemQueryPrefKey) ?? '';
    devTtsModelOverride = prefs.getString(_devTtsModelPrefKey) ?? '';
    devTtsVoiceOverride = prefs.getString(_devTtsVoicePrefKey) ?? '';
    devSttLangOverride = prefs.getString(_devSttLangPrefKey) ?? '';
    devSttTimeoutOverride = prefs.getInt(_devSttTimeoutPrefKey) ?? 0;

    // SEC-001: Load sensitive API keys from secure storage
    final secure = SecureKeyService.instance;
    devWakeKeyOverride = await secure.read(_devWakeKeyPrefKey) ?? '';
    devApiKeyOverride = await secure.read(_devApiKeyPrefKey) ?? '';
    devTtsApiKeyOverride = await secure.read(_devTtsApiKeyPrefKey) ?? '';
    devBrevoApiKeyOverride = await secure.read(_devBrevoPrefKey) ?? '';
  }

  // ── Custom Favorites ────────────────────────────────────────────────────
  Future<void> loadLauncherWidgetSettings() async {
    final prefs = _prefs();
    final settingsJson = prefs.getString(_launcherWidgetSettingsPrefKey);
    if (settingsJson != null) {
      try {
        final saved = Map<String, dynamic>.from(
          jsonDecode(settingsJson) as Map,
        );
        if (saved['enabled'] is! Map ||
            saved['order'] is! List ||
            saved['sizes'] is! Map) {
          throw const FormatException('Incomplete launcher widget settings');
        }
        final savedEnabled = saved['enabled'];
        if (savedEnabled is Map) {
          for (final entry in savedEnabled.entries) {
            if (launcherWidgetsEnabled.containsKey(entry.key) &&
                entry.value is bool) {
              launcherWidgetsEnabled[entry.key as String] = entry.value as bool;
            }
          }
        }
        final savedOrder = saved['order'];
        if (savedOrder is! List ||
            !savedOrder.every((item) => item is String)) {
          throw const FormatException('Invalid launcher widget order');
        }
        if (savedOrder.length == launcherWidgetOrder.length) {
          launcherWidgetOrder = List<String>.from(savedOrder);
        }
        final savedSizes = saved['sizes'];
        if (savedSizes is Map) {
          for (final entry in savedSizes.entries) {
            if (launcherWidgetSizes.containsKey(entry.key) &&
                entry.value is String) {
              launcherWidgetSizes[entry.key as String] = entry.value as String;
            }
          }
        }
        return;
      } catch (e, st) {
        AppLogger.warn(
          'Settings',
          'Failed to parse launcher widget settings; trying legacy values',
          e,
          st,
        );
      }
    }

    // Read the previous split-key format so existing installs migrate without
    // losing their visibility, order, or size choices.
    final json = prefs.getString('launcher_widgets_v1');
    if (json != null) {
      try {
        final saved = Map<String, dynamic>.from(jsonDecode(json) as Map);
        for (final key in launcherWidgetsEnabled.keys.toList()) {
          if (saved.containsKey(key)) {
            launcherWidgetsEnabled[key] = saved[key] as bool;
          }
        }
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse saved widget states (bad format): $e',
        );
      } catch (e) {
        AppLogger.warn('Settings', 'Failed to parse saved widget states: $e');
      }
    }
    // Load saved order
    final orderJson = prefs.getString('launcher_widget_order_v1');
    if (orderJson != null) {
      try {
        final savedOrder = List<String>.from(jsonDecode(orderJson) as List);
        if (savedOrder.length == launcherWidgetOrder.length) {
          launcherWidgetOrder = savedOrder;
        }
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse saved widget order (bad format): $e',
        );
      } catch (e) {
        AppLogger.warn('Settings', 'Failed to parse saved widget order: $e');
      }
    }
    // Load saved sizes
    final sizesJson = prefs.getString('launcher_widget_sizes_v1');
    if (sizesJson != null) {
      try {
        final savedSizes = Map<String, dynamic>.from(
          jsonDecode(sizesJson) as Map,
        );
        for (final key in launcherWidgetSizes.keys.toList()) {
          if (savedSizes.containsKey(key)) {
            launcherWidgetSizes[key] = savedSizes[key] as String;
          }
        }
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse saved widget sizes (bad format): $e',
        );
      } catch (e) {
        AppLogger.warn('Settings', 'Failed to parse saved widget sizes: $e');
      }
    }
  }

  Future<void> saveLauncherWidgetSettings() async {
    final prefs = _prefs();
    final snapshot = <String, Object>{
      'enabled': Map<String, bool>.from(launcherWidgetsEnabled),
      'order': List<String>.from(launcherWidgetOrder),
      'sizes': Map<String, String>.from(launcherWidgetSizes),
    };
    final encoded = jsonEncode(snapshot);
    final write = _launcherWidgetSettingsWriteQueue.then(
      (_) =>
          prefs.setString(_launcherWidgetSettingsPrefKey, encoded).then((_) {}),
    );
    _launcherWidgetSettingsWriteQueue = write.catchError((Object _) {});
    await write;
  }

  bool get isDarkModeScheduled {
    if (!darkModeScheduleEnabled) return false;
    final hour = DateTime.now().hour;
    if (darkModeStartHour > darkModeEndHour) {
      // Spans midnight (e.g., 20:00 to 07:00)
      return hour >= darkModeStartHour || hour < darkModeEndHour;
    }
    return hour >= darkModeStartHour && hour < darkModeEndHour;
  }

  Future<void> setWidgetSize(String key, String size) async {
    if (launcherWidgetSizes.containsKey(key) ||
        ['small', 'medium', 'large'].contains(size)) {
      launcherWidgetSizes[key] = size;
      await saveLauncherWidgetSettings();
      notifyListeners();
    }
  }

  Future<void> toggleLauncherWidget(String key) async {
    if (launcherWidgetsEnabled.containsKey(key)) {
      final enabling = !(launcherWidgetsEnabled[key] ?? true);
      launcherWidgetsEnabled[key] = enabling;
      if (enabling && !launcherWidgetOrder.contains(key)) {
        launcherWidgetOrder.add(key);
      }
      await saveLauncherWidgetSettings();
      notifyListeners();
    }
  }

  Future<void> setLauncherWidgetOrder(List<String> newOrder) async {
    launcherWidgetOrder = newOrder;
    await saveLauncherWidgetSettings();
    notifyListeners();
  }

  Future<void> loadWeatherSettings() async {
    final prefs = _prefs();
    weatherCity = prefs.getString(_weatherCityPrefKey) ?? '';
    weatherUnit = prefs.getString(_weatherUnitPrefKey) ?? 'C';
    weatherUseGps = prefs.getBool(_weatherUseGpsPrefKey) ?? true;
    _applyWeatherConfig();
  }

  Future<void> saveWeatherSettings() async {
    final prefs = _prefs();
    await prefs.setString(_weatherCityPrefKey, weatherCity);
    await prefs.setString(_weatherUnitPrefKey, weatherUnit);
    await prefs.setBool(_weatherUseGpsPrefKey, weatherUseGps);
    _applyWeatherConfig();
    notifyListeners();
  }

  void _applyWeatherConfig() {
    WeatherService.configure(
      city: weatherUseGps ? '' : weatherCity,
      unit: weatherUnit,
    );
  }

  Future<void> loadCustomBackgroundAssets() async {
    final prefs = _prefs();
    final json = prefs.getString(_customBackgroundAssetsPrefKey);
    if (json != null) {
      try {
        customBackgroundAssets = List<String>.from(jsonDecode(json) as List);
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse custom background assets (bad format): $e',
        );
        customBackgroundAssets = [];
      } catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to load custom background assets: $e',
        );
        customBackgroundAssets = [];
      }
    }
    useCustomBackgrounds =
        prefs.getBool('${_customBackgroundAssetsPrefKey}_enabled') ?? false;
    backgroundPickMode =
        prefs.getString(_backgroundPickModePrefKey) ?? 'random';
    backgroundSingleAsset =
        prefs.getString('${_customBackgroundAssetsPrefKey}_single') ?? '';
  }

  Future<void> saveCustomBackgroundAssets() async {
    final prefs = _prefs();
    await prefs.setString(
      _customBackgroundAssetsPrefKey,
      jsonEncode(customBackgroundAssets),
    );
    await prefs.setBool(
      '${_customBackgroundAssetsPrefKey}_enabled',
      useCustomBackgrounds,
    );
    await prefs.setString(_backgroundPickModePrefKey, backgroundPickMode);
    await prefs.setString(
      '${_customBackgroundAssetsPrefKey}_single',
      backgroundSingleAsset,
    );
    notifyListeners();
  }

  Future<void> addCustomBackgroundAsset(String path) async {
    if (!customBackgroundAssets.contains(path)) {
      customBackgroundAssets.add(path);
      await saveCustomBackgroundAssets();
    }
  }

  Future<void> removeCustomBackgroundAsset(int index) async {
    if (index >= 0 && index < customBackgroundAssets.length) {
      customBackgroundAssets.removeAt(index);
      await saveCustomBackgroundAssets();
    }
  }

  List<String> get effectiveBackgroundAssets {
    if (useCustomBackgrounds && customBackgroundAssets.isNotEmpty) {
      return customBackgroundAssets;
    }
    return [];
  }

  Future<void> loadCustomFavorites() async {
    final prefs = _prefs();
    final json = prefs.getString(_customFavoritesPrefKey);
    if (json != null) {
      try {
        customFavorites = List<Map<String, dynamic>>.from(
          (jsonDecode(json) as List).map((e) => Map<String, dynamic>.from(e)),
        );
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'loadCustomFavorites parse failed (bad format): $e',
        );
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[Settings] loadCustomFavorites parse failed: $e',
          );
        customFavorites = [];
      } catch (e) {
        AppLogger.warn('Settings', 'loadCustomFavorites failed: $e');
        if (kDebugMode)
          AppLogger.debug(
            'Auto',
            '[Settings] loadCustomFavorites parse failed: $e',
          );
        customFavorites = [];
      }
    } else {
      // Default favorites
      customFavorites = [
        {
          'name': 'Cloud Videos',
          'icon': 'cloud_queue_rounded',
          'color': '0xFF00BCD4',
          'action': 'cloud_videos',
          'badge': 'HD',
        },
        {
          'name': 'Manga Reader',
          'icon': 'menu_book_rounded',
          'color': '0xFFBB52FF',
          'action': 'manga',
        },
        {
          'name': 'Music Player',
          'icon': 'music_note_rounded',
          'color': '0xFF1DE9B6',
          'action': 'music',
        },
        {
          'name': 'Movies',
          'icon': 'movie_outlined',
          'color': '0xFFFF9800',
          'action': 'movie_recommender',
        },
      ];
    }
    notifyListeners();
  }

  Future<void> addFavorite(
    String name,
    String icon,
    String color,
    String action, {
    String? badge,
  }) async {
    customFavorites.add({
      'name': name,
      'icon': icon,
      'color': color,
      'action': action,
      'badge': badge,
    });
    await _saveCustomFavorites();
    notifyListeners();
  }

  Future<void> removeFavorite(int index) async {
    if (index >= 0 && index < customFavorites.length) {
      customFavorites.removeAt(index);
      await _saveCustomFavorites();
      notifyListeners();
    }
  }

  Future<void> setCustomFavorites(List<Map<String, dynamic>> favs) async {
    customFavorites = favs;
    await _saveCustomFavorites();
    notifyListeners();
  }

  Future<void> _saveCustomFavorites() async {
    final prefs = _prefs();
    await prefs.setString(_customFavoritesPrefKey, jsonEncode(customFavorites));
  }

  // ── Custom Quick Contacts ────────────────────────────────────────────
  void _loadCustomContactsFromPrefs(SettingsRepository prefs) {
    final json = prefs.getString(_customContactsPrefKey);
    if (json != null) {
      try {
        customQuickContacts = List<Map<String, dynamic>>.from(
          (jsonDecode(json) as List).map((e) => Map<String, dynamic>.from(e)),
        );
      } on FormatException catch (e) {
        AppLogger.warn(
          'Settings',
          'Failed to parse custom contacts (bad format): $e',
        );
        customQuickContacts = [];
      } catch (e) {
        AppLogger.warn('Settings', 'Failed to load custom contacts: $e');
        customQuickContacts = [];
      }
    }
  }

  Future<void> _saveCustomContacts() async {
    final prefs = _prefs();
    await prefs.setString(
      _customContactsPrefKey,
      jsonEncode(customQuickContacts),
    );
    notifyListeners();
  }

  Future<void> addQuickContact(String name, String phone) async {
    customQuickContacts.add({'name': name, 'phone': phone});
    await _saveCustomContacts();
  }

  Future<void> removeQuickContact(int index) async {
    if (index >= 0 && index < customQuickContacts.length) {
      customQuickContacts.removeAt(index);
      await _saveCustomContacts();
    }
  }

  Future<void> loadAdvancedSettings() async {
    final prefs = _prefs();
    _loadAdvancedSettingsFromPrefs(prefs);
    notifyListeners();
  }

  void _loadAdvancedSettingsFromPrefs(SettingsRepository prefs) {
    advancedMemoryLimit = prefs.getInt(_advancedMemoryLimitPrefKey) ?? 15;
    advancedDebugLogs = prefs.getBool(_advancedDebugLogsPrefKey) ?? false;
    advancedStrictWake = prefs.getBool(_advancedStrictWakePrefKey) ?? false;
  }

  // ── Toggle / Set Methods ────────────────────────────────────────────────

  Future<void> toggleShowTimestamps() async {
    showMessageTimestamps = !showMessageTimestamps;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_showTimestampsPrefKey, showMessageTimestamps);
  }

  Future<void> configureProactiveBackgroundTask({
    required bool enabled,
    required Duration interval,
  }) async {
    await proactive_worker.configureProactiveBackgroundTask(
      enabled: enabled,
      interval: interval,
    );
  }

  Future<void> toggleTrueBackgroundProactiveEnabled() async {
    trueBackgroundProactiveEnabled = !trueBackgroundProactiveEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(
      _trueBackgroundProactiveEnabledPrefKey,
      trueBackgroundProactiveEnabled,
    );

    await configureProactiveBackgroundTask(
      enabled: trueBackgroundProactiveEnabled,
      interval: Duration(seconds: proactiveIntervalSeconds),
    );
  }

  Future<void> setProactiveIntervalSeconds(int seconds) async {
    final safeSeconds = seconds.clamp(15 * 60, 24 * 60 * 60);
    if (proactiveIntervalSeconds == safeSeconds) return;
    proactiveIntervalSeconds = safeSeconds;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setInt(_proactiveIntervalSecondsPrefKey, safeSeconds);
    if (trueBackgroundProactiveEnabled) {
      await configureProactiveBackgroundTask(
        enabled: true,
        interval: Duration(seconds: safeSeconds),
      );
    }
  }

  void toggleThemeMode() {
    notifyListeners();
  }

  Future<void> toggleHapticFeedback() async {
    hapticFeedbackEnabled = !hapticFeedbackEnabled;
    // AL23: keep the global gate in sync with the persisted preference.
    HapticGate.sync(hapticFeedbackEnabled);
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_hapticFeedbackPrefKey, hapticFeedbackEnabled);
  }

  Future<void> toggleWakePopupEnabled() async {
    wakePopupEnabled = !wakePopupEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_wakePopupPrefKey, wakePopupEnabled);
    // AL32: web-safe OS check via PlatformInfo (no dart:io Platform).
    if (PlatformInfo.isAndroid && wakePopupEnabled) {
      final svc = AssistantModeService();
      final canOverlay = await svc.canDrawOverlays();
      if (!canOverlay) {
        await svc.requestOverlayPermission();
      }
    }
  }

  Future<void> toggleSoundOnWake() async {
    soundOnWake = !soundOnWake;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_soundOnWakePrefKey, soundOnWake);
  }

  Future<void> toggleShowChatHint() async {
    showChatHint = !showChatHint;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_showChatHintPrefKey, showChatHint);
  }

  Future<void> setWallpaperBrightness(
    double value, {
    bool persist = true,
  }) async {
    final clampedValue = value.clamp(0.0, 1.0);
    if (wallpaperBrightness == clampedValue) return;
    wallpaperBrightness = clampedValue;
    notifyListeners();
    if (!persist) return;
    final prefs = _prefs();
    await prefs.setDouble(_wallpaperBrightnessPrefKey, wallpaperBrightness);
  }

  Future<void> setResponseLength(String mode) async {
    if (responseLengthMode == mode) return;
    responseLengthMode = mode;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_responseLengthPrefKey, mode);
  }

  Future<void> setKiloModel(String model) async {
    if (kiloModel == model) return;
    kiloModel = model;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_kiloModelPrefKey, model);
  }

  Future<void> setChatTextSize(String size) async {
    if (chatTextSize == size) return;
    chatTextSize = size;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_chatTextSizePrefKey, size);
  }

  Future<void> toggleAutoScrollChat() async {
    autoScrollChat = !autoScrollChat;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_autoScrollChatPrefKey, autoScrollChat);
  }

  Future<void> setTtsSpeed(double speed) async {
    final s = speed.clamp(0.5, 2.0).toDouble();
    if (ttsSpeed == s) return;
    ttsSpeed = s;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setDouble(_ttsSpeedPrefKey, s);
  }

  Future<void> setOutfit(String assetPath) async {
    if (selectedOutfit == assetPath) return;
    selectedOutfit = assetPath;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_outfitPrefKey, assetPath);
  }

  /// Clear custom app icon override so the current waifu's built-in icon is used.
  Future<void> clearCustomAppIcon() async {
    if (!appIconFromCustom && customAppIconPath == null) return;
    final oldPath = customAppIconPath;
    customAppIconPath = null;
    appIconFromCustom = false;
    notifyListeners();
    final prefs = _prefs();
    await prefs.remove(_customAppIconPathPrefKey);
    await prefs.setBool(_appIconFromCustomPrefKey, false);
    if (oldPath != null && File(oldPath).existsSync()) {
      PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
    }
  }

  Future<void> toggleLiteMode() async {
    liteModeEnabled = !liteModeEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_liteModeEnabledPrefKey, liteModeEnabled);
    // AB45: push the new value to services so their ticks read a cached
    // value instead of re-reading PrefsCache synchronously.
    try {
      BatterySimulatorService.instance.notifyLiteModeChanged(liteModeEnabled);
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
    try {
      await WhyEngine.instance.notifyLiteModeChanged(liteModeEnabled);
    } catch (e, st) {
      AppLogger.error('Error', '', e, st);
    }
  }

  Future<void> toggleGlassMode() async {
    glassModeEnabled = !glassModeEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_glassModeEnabledPrefKey, glassModeEnabled);
  }

  Future<void> saveDarkModeSchedule() async {
    final prefs = _prefs();
    await prefs.setBool('dark_mode_schedule_v1', darkModeScheduleEnabled);
    await prefs.setInt('dark_mode_start_hour_v1', darkModeStartHour);
    await prefs.setInt('dark_mode_end_hour_v1', darkModeEndHour);
  }

  Future<void> toggleAppLock() async {
    appLockEnabled = !appLockEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_appLockEnabledPrefKey, appLockEnabled);
  }

  Future<void> toggleAdultMode() async {
    adultModeEnabled = !adultModeEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_adultModeEnabledPrefKey, adultModeEnabled);
  }

  /// FEAT-AI-009: toggles Tier-2 friendly in-character guardrail
  /// redirections (off = Tier-2 hits fall back to a Tier-1 hard block).
  Future<void> toggleGuardrailTier2() async {
    guardrailTier2Enabled = !guardrailTier2Enabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(PrefsKeys.guardrailTier2Enabled, guardrailTier2Enabled);
  }

  Future<void> toggleDailyRitualAutoShow() async {
    dailyRitualAutoShow = !dailyRitualAutoShow;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_dailyRitualAutoShowPrefKey, dailyRitualAutoShow);
  }

  Future<void> toggleDualVoice() async {
    dualVoiceEnabled = !dualVoiceEnabled;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_dualVoiceEnabledPrefKey, dualVoiceEnabled);
  }

  Future<void> setDualVoiceSecondary(String voice) async {
    if (dualVoiceSecondary == voice) return;
    dualVoiceSecondary = voice;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_dualVoiceSecondaryPrefKey, voice);
  }

  Future<void> setSttProvider(String provider) async {
    // Only the Android system recognizer is supported now.
    if (provider != 'android') return;
    if (sttProvider == provider) return;
    sttProvider = provider;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setString(_sttProviderPrefKey, provider);
  }

  Future<void> pickImageFromGallery({required bool forChatImage}) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) return;

      final path = picked.path.trim();
      if (path.isEmpty) return;
      final prefs = _prefs();

      if (forChatImage) {
        // Evict OLD cached image before replacing
        final oldPath = customChatImagePath;
        if (oldPath != null) {
          PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
        }
        customChatImagePath = path;
        chatImageFromSystem = true;
        await prefs.setString(_customChatImagePathPrefKey, path);
        await prefs.setBool(_chatImageFromSystemPrefKey, true);
        // Add to gallery for outfit chooser
        if (!customOutfitPaths.contains(path)) {
          customOutfitPaths.add(path);
          await prefs.setString(
            _customOutfitPathsPrefKey,
            jsonEncode(customOutfitPaths),
          );
        }
      } else {
        // Evict OLD cached icon before replacing
        final oldPath = customAppIconPath;
        if (oldPath != null) {
          PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
        }
        customAppIconPath = path;
        appIconFromCustom = true;
        await prefs.setString(_customAppIconPathPrefKey, path);
        await prefs.setBool(_appIconFromCustomPrefKey, true);
      }
      evictImageCaches();
      notifyListeners();
    } on PlatformException catch (e) {
      AppLogger.warn(
        'Settings',
        'Gallery image pick cancelled/denied: ${e.code} $e',
      );
      if (kDebugMode) AppLogger.debug('Auto', 'Gallery image pick failed: $e');
    } on FormatException catch (e) {
      AppLogger.warn('Settings', 'Gallery image pick failed (bad format): $e');
      if (kDebugMode) AppLogger.debug('Auto', 'Gallery image pick failed: $e');
    } catch (e) {
      AppLogger.warn('Settings', 'Gallery image pick failed: $e');
      if (kDebugMode) AppLogger.debug('Auto', 'Gallery image pick failed: $e');
    }
  }

  /// Pick any image file from system storage (Downloads, Files, etc.) via file_picker `lib/core/providers/settings_provider.dart:970`
  Future<void> pickImageFromFiles({required bool forChatImage}) async {
    try {
      // file_picker v12: use pickFile for single image (returns PlatformFile?); works across gallery + file manager + downloads
      final picked = await FilePicker.pickFile(type: FileType.image);
      if (picked == null) return;
      final path = picked.path?.trim() ?? '';
      if (path.isEmpty) return;
      final prefs = _prefs();
      if (forChatImage) {
        final oldPath = customChatImagePath;
        if (oldPath != null)
          PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
        customChatImagePath = path;
        chatImageFromSystem = true;
        await prefs.setString(_customChatImagePathPrefKey, path);
        await prefs.setBool(_chatImageFromSystemPrefKey, true);
        if (!customOutfitPaths.contains(path)) {
          customOutfitPaths.add(path);
          await prefs.setString(
            _customOutfitPathsPrefKey,
            jsonEncode(customOutfitPaths),
          );
        }
      } else {
        final oldPath = customAppIconPath;
        if (oldPath != null)
          PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
        customAppIconPath = path;
        appIconFromCustom = true;
        await prefs.setString(_customAppIconPathPrefKey, path);
        await prefs.setBool(_appIconFromCustomPrefKey, true);
      }
      evictImageCaches();
      notifyListeners();
    } on PlatformException catch (e) {
      AppLogger.warn('Settings', 'File picker cancelled/denied: ${e.code} $e');
      if (kDebugMode)
        AppLogger.debug('Auto', 'File picker image pick failed: $e');
    } on FormatException catch (e) {
      AppLogger.warn(
        'Settings',
        'File picker image pick failed (bad format): $e',
      );
      if (kDebugMode)
        AppLogger.debug('Auto', 'File picker image pick failed: $e');
    } catch (e) {
      AppLogger.warn('Settings', 'File picker image pick failed: $e');
      if (kDebugMode)
        AppLogger.debug('Auto', 'File picker image pick failed: $e');
    }
  }

  /// Select an existing custom outfit from gallery `lib/core/providers/settings_provider.dart:3022`
  Future<void> selectCustomOutfit(String path) async {
    if (!customOutfitPaths.contains(path)) return;
    if (customChatImagePath == path && chatImageFromSystem) return;
    final oldPath = customChatImagePath;
    if (oldPath != null)
      PaintingBinding.instance.imageCache.evict(FileImage(File(oldPath)));
    customChatImagePath = path;
    chatImageFromSystem = true;
    final prefs = _prefs();
    await prefs.setString(_customChatImagePathPrefKey, path);
    await prefs.setBool(_chatImageFromSystemPrefKey, true);
    evictImageCaches();
    notifyListeners();
  }

  Future<void> removeCustomOutfit(String path) async {
    customOutfitPaths.remove(path);
    final prefs = _prefs();
    await prefs.setString(
      _customOutfitPathsPrefKey,
      jsonEncode(customOutfitPaths),
    );
    if (customChatImagePath == path) {
      await resetCustomImages();
    } else {
      notifyListeners();
    }
  }

  Future<void> resetCustomImages() async {
    // Capture OLD paths BEFORE nullifying so we can evict them
    final oldChatPath = customChatImagePath;
    final oldIconPath = customAppIconPath;

    customChatImagePath = null;
    chatImageFromSystem = false;
    customAppIconPath = null;
    appIconFromCustom = false;
    notifyListeners();
    final prefs = _prefs();
    await prefs.remove(_customChatImagePathPrefKey);
    await prefs.remove(_customAppIconPathPrefKey);
    await prefs.setBool(_chatImageFromSystemPrefKey, false);
    await prefs.setBool(_appIconFromCustomPrefKey, false);

    // Evict OLD cached images explicitly (evictImageCaches checks current nulls)
    if (oldChatPath != null && File(oldChatPath).existsSync()) {
      PaintingBinding.instance.imageCache.evict(FileImage(File(oldChatPath)));
    }
    if (oldIconPath != null && File(oldIconPath).existsSync()) {
      PaintingBinding.instance.imageCache.evict(FileImage(File(oldIconPath)));
    }
  }

  void evictImageCaches() {
    // Only evict the specific changed images, not the entire cache
    // This prevents flickering of chat bubbles, backgrounds, and avatars
    final chatPath = customChatImagePath;
    if (chatPath != null && File(chatPath).existsSync()) {
      PaintingBinding.instance.imageCache.evict(FileImage(File(chatPath)));
    }
    final iconPath = customAppIconPath;
    if (iconPath != null && File(iconPath).existsSync()) {
      PaintingBinding.instance.imageCache.evict(FileImage(File(iconPath)));
    }
  }

  /// Apply dev config overrides. Call after user updates dev panel.
  /// SEC-001: Sensitive API keys are stored in SecureKeyService.
  Future<void> applyDevConfig({
    String? apiKey,
    String? model,
    String? apiUrl,
    String? systemQuery,
    String? wakeKey,
    String? ttsApiKey,
    String? ttsModel,
    String? ttsVoice,
    String? brevoApiKey,
    String? sttLang,
    int? sttTimeout,
  }) async {
    final prefs = _prefs();
    final secure = SecureKeyService.instance;

    if (apiKey != null) {
      devApiKeyOverride = apiKey;
      await secure.write(_devApiKeyPrefKey, apiKey);
    }
    if (model != null) {
      devModelOverride = model;
      await prefs.setString(_devModelPrefKey, model);
    }
    if (apiUrl != null) {
      devApiUrlOverride = apiUrl;
      await prefs.setString(_devApiUrlPrefKey, apiUrl);
    }
    if (systemQuery != null) {
      devSystemQuery = systemQuery;
      await prefs.setString(_devSystemQueryPrefKey, systemQuery);
    }
    if (wakeKey != null) {
      devWakeKeyOverride = wakeKey;
      await secure.write(_devWakeKeyPrefKey, wakeKey);
      await prefs.remove(_devWakeKeyPrefKey); // Clear old plaintext if exists
    }
    if (ttsApiKey != null) {
      devTtsApiKeyOverride = ttsApiKey;
      await secure.write(_devTtsApiKeyPrefKey, ttsApiKey);
    }
    if (ttsModel != null) {
      devTtsModelOverride = ttsModel;
      await prefs.setString(_devTtsModelPrefKey, ttsModel);
    }
    if (ttsVoice != null) {
      devTtsVoiceOverride = ttsVoice;
      await prefs.setString(_devTtsVoicePrefKey, ttsVoice);
    }
    if (brevoApiKey != null) {
      devBrevoApiKeyOverride = brevoApiKey;
      await secure.write(_devBrevoPrefKey, brevoApiKey);
    }
    if (sttLang != null) {
      devSttLangOverride = sttLang;
      await prefs.setString(_devSttLangPrefKey, sttLang);
    }
    if (sttTimeout != null) {
      devSttTimeoutOverride = sttTimeout;
      await prefs.setInt(_devSttTimeoutPrefKey, sttTimeout);
    }
    notifyListeners();
  }

  // ── Onboarding ────────────────────────────────────────────────────────────
  static const String _onboardingCompletedPrefKey = 'onboarding_completed_v1';

  Future<void> _loadOnboardingStatus() async {
    final prefs = _prefs();
    onboardingCompleted = prefs.getBool(_onboardingCompletedPrefKey) ?? false;
  }

  Future<void> completeOnboarding() async {
    onboardingCompleted = true;
    notifyListeners();
    final prefs = _prefs();
    await prefs.setBool(_onboardingCompletedPrefKey, true);
  }

  // ── Backup & Restore ─────────────────────────────────────────────────────
  Map<String, dynamic> exportSettings() {
    return {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'weather': {
        'city': weatherCity,
        'unit': weatherUnit,
        'useGps': weatherUseGps,
      },
      'launcher_widgets': {
        'enabled': launcherWidgetsEnabled,
        'order': launcherWidgetOrder,
        'sizes': launcherWidgetSizes,
      },
      'background': {
        'custom_assets': customBackgroundAssets,
        'use_custom': useCustomBackgrounds,
        'pick_mode': backgroundPickMode,
        'single_asset': backgroundSingleAsset,
      },
      'chat': {
        'show_timestamps': showMessageTimestamps,
        'haptic_feedback': hapticFeedbackEnabled,
        'show_chat_hint': showChatHint,
        'auto_scroll': autoScrollChat,
        'response_length': responseLengthMode,
        'chat_text_size': chatTextSize,
        'wallpaper_brightness': wallpaperBrightness,
      },
      'daily_ritual': {'auto_show': dailyRitualAutoShow},
    };
  }

  Future<void> importSettings(Map<String, dynamic> data) async {
    try {
      final weather = data['weather'] as Map<String, dynamic>?;
      if (weather != null) {
        weatherCity = weather['city'] as String? ?? weatherCity;
        weatherUnit = weather['unit'] as String? ?? weatherUnit;
        weatherUseGps = weather['useGps'] as bool? ?? weatherUseGps;
        await saveWeatherSettings();
      }

      final widgets = data['launcher_widgets'] as Map<String, dynamic>?;
      if (widgets != null) {
        final enabled = widgets['enabled'] as Map<String, dynamic>?;
        if (enabled != null) {
          for (final key in launcherWidgetsEnabled.keys.toList()) {
            if (enabled.containsKey(key)) {
              launcherWidgetsEnabled[key] = enabled[key] as bool;
            }
          }
        }
        final order = widgets['order'] as List<dynamic>?;
        if (order != null && order.length == launcherWidgetOrder.length) {
          launcherWidgetOrder = order.cast<String>();
        }
        final sizes = widgets['sizes'] as Map<String, dynamic>?;
        if (sizes != null) {
          for (final key in launcherWidgetSizes.keys.toList()) {
            if (sizes.containsKey(key)) {
              launcherWidgetSizes[key] = sizes[key] as String;
            }
          }
        }
        await saveLauncherWidgetSettings();
      }

      final bg = data['background'] as Map<String, dynamic>?;
      if (bg != null) {
        customBackgroundAssets =
            (bg['custom_assets'] as List<dynamic>?)?.cast<String>() ??
            customBackgroundAssets;
        useCustomBackgrounds =
            bg['use_custom'] as bool? ?? useCustomBackgrounds;
        backgroundPickMode = bg['pick_mode'] as String? ?? backgroundPickMode;
        backgroundSingleAsset =
            bg['single_asset'] as String? ?? backgroundSingleAsset;
        await saveCustomBackgroundAssets();
      }

      final chat = data['chat'] as Map<String, dynamic>?;
      if (chat != null) {
        showMessageTimestamps =
            chat['show_timestamps'] as bool? ?? showMessageTimestamps;
        hapticFeedbackEnabled =
            chat['haptic_feedback'] as bool? ?? hapticFeedbackEnabled;
        showChatHint = chat['show_chat_hint'] as bool? ?? showChatHint;
        autoScrollChat = chat['auto_scroll'] as bool? ?? autoScrollChat;
        responseLengthMode =
            chat['response_length'] as String? ?? responseLengthMode;
        chatTextSize = chat['chat_text_size'] as String? ?? chatTextSize;
        wallpaperBrightness =
            chat['wallpaper_brightness'] as double? ?? wallpaperBrightness;
      }

      final ritual = data['daily_ritual'] as Map<String, dynamic>?;
      if (ritual != null) {
        dailyRitualAutoShow =
            ritual['auto_show'] as bool? ?? dailyRitualAutoShow;
      }

      notifyListeners();
    } on FormatException catch (e) {
      AppLogger.error('SettingsProvider', 'Import failed (bad format)', e);
      AppLogger.debug('Auto', '[SettingsProvider] Import error: $e');
      rethrow;
    } catch (e) {
      AppLogger.error('SettingsProvider', 'Import failed', e);
      AppLogger.debug('Auto', '[SettingsProvider] Import error: $e');
      rethrow;
    }
  }
}

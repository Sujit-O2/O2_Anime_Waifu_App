// Chat settings loader — extracted from _ChatHomePageState (god-object split).
//
// Reads the persisted chat/voice/wake settings from [PrefsCache], pushes the
// provider-managed values into the settings provider, and returns the local
// state values the chat page needs. Keeps the 100-line `_loadWakePreferences`
// body out of the 6k-line chat page.
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';

/// Result of [loadChatSettings].
class ChatSettingsSnapshot {
  const ChatSettingsSnapshot({
    required this.wakeWordEnabledByUser,
    required this.idleTimerEnabled,
    required this.idleDurationSeconds,
    required this.proactiveIntervalSeconds,
    required this.proactiveRandomEnabled,
    required this.proactiveEnabled,
    required this.voiceModel,
    required this.selectedPersona,
  });

  final bool wakeWordEnabledByUser;
  final bool idleTimerEnabled;
  final int idleDurationSeconds;
  final int proactiveIntervalSeconds;
  final bool proactiveRandomEnabled;
  final bool proactiveEnabled;
  final String voiceModel;
  final String selectedPersona;
}

/// Loads persisted chat settings and applies provider-managed values.
///
/// Returns the snapshot for the caller to assign to its local fields.
ChatSettingsSnapshot loadChatSettings({
  required SettingsProvider sp,
  required VoiceProvider vp,
  required ChatProvider cp,
  required String personaPrefKey,
}) {
  final prefs = PrefsCache.instance;
  final enabled = prefs.getBool(PrefsKeys.wakeWordEnabled) ?? false;
  final idleEnabled = prefs.getBool(PrefsKeys.idleTimerEnabled) ?? true;
  final idleDuration = prefs.getInt(PrefsKeys.idleDurationSeconds) ?? 600;
  final proactiveInterval =
      prefs.getInt(PrefsKeys.proactiveIntervalSeconds) ?? 1800;
  final proactiveRandom =
      prefs.getBool(PrefsKeys.proactiveRandomEnabled) ?? true;
  final proactiveEn = prefs.getBool(PrefsKeys.proactiveEnabled) ?? true;
  final dualVoiceEnabled = prefs.getBool('dual_voice_enabled_v1') ?? false;
  final dualVoiceSecondary =
      prefs.getString('dual_voice_secondary_v1') ?? 'alloy';
  final liteModeEnabled = prefs.getBool('lite_mode_enabled_v1') ?? false;
  final appLockEnabled = prefs.getBool('app_lock_enabled') ?? false;

  final advancedMemoryLimit =
      prefs.getInt('flutter.advanced_memory_limit') ?? 50;
  final advancedDebugLogs =
      prefs.getBool('flutter.advanced_debug_logs') ?? false;
  final advancedStrictWake =
      prefs.getBool('flutter.advanced_strict_wake') ?? false;

  final voiceModel = prefs.getString(PrefsKeys.voiceModel) ?? 'english';
  final ttsEnabled = prefs.getBool(PrefsKeys.ttsEnabled) ?? true;
  final persona = prefs.getString(personaPrefKey) ?? 'Default';

  // Provider-managed settings:
  vp.continuousTtsEnabled = ttsEnabled;
  sp.dualVoiceEnabled = dualVoiceEnabled;
  sp.dualVoiceSecondary = dualVoiceSecondary;
  sp.liteModeEnabled = liteModeEnabled;
  sp.appLockEnabled = appLockEnabled;
  sp.adultModeEnabled = prefs.getBool('adult_mode_enabled') ?? false;
  sp.advancedMemoryLimit = advancedMemoryLimit;
  sp.advancedDebugLogs = advancedDebugLogs;
  sp.advancedStrictWake = advancedStrictWake;

  return ChatSettingsSnapshot(
    wakeWordEnabledByUser: enabled,
    idleTimerEnabled: idleEnabled,
    idleDurationSeconds: idleDuration,
    proactiveIntervalSeconds: proactiveInterval,
    proactiveRandomEnabled: proactiveRandom,
    proactiveEnabled: proactiveEn,
    voiceModel: voiceModel,
    selectedPersona: persona,
  );
}

/// Application-wide constants
/// Centralizes all magic strings and configuration values
library;

import 'package:anime_waifu/models/waifu_profile.dart';

export 'prefs_keys.dart';

export 'api_config.dart';

// ═══════════════════════════════════════════════════════════════════════════
// APP LIMITS & THRESHOLDS (AL4: every public member documented; AL29: magic
// numbers carry their derivation so tuning is deliberate, not guesswork)
// ═══════════════════════════════════════════════════════════════════════════

/// Process-wide caps, thresholds, and cadences shared by all features.
class AppLimits {
  /// Maximum conversation messages retained in memory per chat (50 keeps
  /// prompt assembly under ~8k tokens for the default persona + history).
  static const int maxConversationMessages = 50;

  /// Messages forwarded to the LLM per request (20 balances context quality
  /// against per-call cost/latency on mobile networks).
  static const int maxPayloadMessages = 20;

  /// Short-term memory messages scanned for fact extraction (15 covers a
  /// typical back-and-forth without re-reading the whole session).
  static const int maxMemoryMessages = 15;

  /// Scheduled-message cache ceiling (1000 entries ≈ days of reminders;
  /// evicted FIFO to bound sqflite growth).
  static const int maxScheduledMsgCacheSize = 1000;

  /// First achievement tier (points).
  static const int achievement100Points = 100;

  /// Mid achievement tier (points).
  static const int achievement500Points = 500;

  /// Top achievement tier (points).
  static const int achievement1000Points = 1000;

  /// Score equality tolerance (points) absorbing float rounding in streak
  /// multipliers before comparing against tiers.
  static const int achievementPointTolerance = 5;

  /// Minimum gap between wake-word detections (4s) — suppresses double
  /// triggers from echo/reverb while staying responsive.
  static const Duration wakeDetectCooldown = Duration(seconds: 4);

  /// Proactive-engagement jitter schedule (seconds: 45m, 90m, 3h, 5h, 8h).
  /// Randomized slot picked per day so check-ins feel organic, not cron-like.
  static const List<int> proactiveRandomIntervals = [
    2700,
    5400,
    10800,
    18000,
    28800,
  ];

  static const int pageSize = 20;
}

// ═══════════════════════════════════════════════════════════════════════════
// SECURITY
// ═══════════════════════════════════════════════════════════════════════════

class SecurityConfig {
  static String get vaultEncryptionKey => const String.fromEnvironment(
    'VAULT_KEY',
    defaultValue: 'o2-waifu-stable-vault-sec-v2',
  );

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
  static const String defaultEmail = '';
  static const String defaultSenderEmail = '';

  static const String defaultPersona = 'Default';
  static const String defaultVoiceModel = 'english';
  static const String defaultSttProvider = 'groq';

  static const int defaultIdleDurationSeconds = 600;
  static const int defaultProactiveIntervalSeconds = 1800;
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

  /// Pre-compiled [RegExp] instances to avoid runtime compilation overhead.
  static final RegExp email = RegExp(emailRegex);
  static final RegExp password = RegExp(passwordRegex);
  static final RegExp username = RegExp(usernameRegex);
  static final RegExp phone = RegExp(phoneRegex);
  static final RegExp url = RegExp(urlRegex);
}

// ═══════════════════════════════════════════════════════════════════════════
// ASSET PATHS — resolved from the current WaifuProfile
// ═══════════════════════════════════════════════════════════════════════════

class AppAssets {
  const AppAssets._();

  /// Current waifu's avatar portrait.
  /// Pass [profile] to resolve for a specific waifu;
  /// defaults to [WaifuProfiles.current] when omitted.
  static String waifuPortrait([WaifuProfile? profile]) =>
      (profile ?? WaifuProfiles.current).avatar;

  /// Current waifu's app icon / launcher icon source.
  /// Pass [profile] to resolve for a specific waifu;
  /// defaults to [WaifuProfiles.current] when omitted.
  static String appLogo([WaifuProfile? profile]) =>
      (profile ?? WaifuProfiles.current).appIcon;

  /// Current waifu's primary background.
  /// Pass [profile] to resolve for a specific waifu;
  /// defaults to [WaifuProfiles.current] when omitted.
  static String background([WaifuProfile? profile]) {
    final p = profile ?? WaifuProfiles.current;
    return p.backgrounds.isNotEmpty
        ? p.backgrounds.first
        : WaifuProfiles.zeroTwo.backgrounds.first;
  }

  /// Current waifu's secondary background.
  /// Pass [profile] to resolve for a specific waifu;
  /// defaults to [WaifuProfiles.current] when omitted.
  static String backgroundAlt([WaifuProfile? profile]) {
    final p = profile ?? WaifuProfiles.current;
    return p.backgrounds.length > 1
        ? p.backgrounds[1]
        : WaifuProfiles.zeroTwo.backgrounds[1];
  }

  /// Current waifu's notification icon.
  /// Pass [profile] to resolve for a specific waifu;
  /// defaults to [WaifuProfiles.current] when omitted.
  static String notificationIcon([WaifuProfile? profile]) =>
      (profile ?? WaifuProfiles.current).notificationGif;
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

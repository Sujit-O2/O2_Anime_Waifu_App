import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart'
    show themeNotifier;
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

// ignore_for_file: use_build_context_synchronously
// context.read<T>() is safe across async gaps (no widget lookup after await
// that depends on mounted) — we only use it to reach providers.

import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/models/companion_identity.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/launcher_icon_service.dart';
import 'package:anime_waifu/services/utilities_core/proactive_engine_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';

/// ─────────────────────────────────────────────────────────────
/// WaifuProfileApplier — one call re-skins the ENTIRE app.
///
/// Call when user picks a waifu (e.g. Rem):
///   await WaifuProfileApplier.apply(context, 'rem');
///
/// What it does:
///  • persists canonical waifu id → PrefsKeys.selectedPersona
///  • ThemeProvider.setMode(profile.themeMode)  (full color/theme change)
///  • clears manual accent override so theme accent shines through
///  • SettingsProvider.setOutfit(profile.outfit) (chat/outfit pic)
///  • ChatProvider.selectedPersona + PersonaProvider.setPersona
///    (prompt + per-waifu chat history isolation)
/// ─────────────────────────────────────────────────────────────
class WaifuProfileApplier {
  const WaifuProfileApplier._();

  static Future<void> syncIdentity(BuildContext context, String rawId) async {
    final profile = WaifuProfiles.getById(rawId);
    try {
      await PrefsCache.instance.setString(
        PrefsKeys.selectedPersona,
        profile.id,
      );
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      await FirestoreService().saveSetting('selectedPersonaId', profile.id);
    } catch (e, st) {
      AppLogger.warn(
        'WaifuProfileApplier',
        'Persona cloud sync skipped: $e',
        e,
        st,
      );
    }
    try {
      await context.read<PersonaProvider>().setPersona(profile.personaKey);
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      context.read<ChatProvider>().selectedPersona = profile.personaKey;
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
  }

  static Future<AICompanionProfile?> _syncCompanionProfile(
    BuildContext context,
    String personaId,
    String name, {
    String? personaKey,
  }) async {
    try {
      final profiles = context.read<CompanionProfileProvider>();
      final key = personaKey ?? personaId;
      AICompanionProfile? match;
      for (final profile in profiles.profiles) {
        if (profile.id == personaId ||
            profile.personaId == personaId ||
            profile.personaId == key) {
          match = profile;
          break;
        }
      }
      final CompanionTheme theme = switch (personaId) {
        'rem' => CompanionTheme.arcticBlue,
        'celty' => CompanionTheme.toxicGreen,
        'mikasa' => CompanionTheme.infernoRed,
        _ => CompanionTheme.zeroTwoPink,
      };
      final active =
          match ??
          await profiles.create(
            name: name,
            personaId: personaId,
            gender: CompanionGender.female,
            personality: CompanionPersonality.deredere,
            behavior: CompanionBehavior.friendly,
            theme: theme,
            affection: 65,
            playfulness: 55,
            jealousy: 20,
            trust: 50,
            dependency: 30,
          );
      await profiles.select(active);
      context.read<ChatProvider>().setActiveCompanionProfile(active.id);
      return active;
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
      return null;
    }
  }

  static Future<WaifuProfile> apply(
    BuildContext context,
    String rawId, {
    bool clearManualAccent = true,
  }) async {
    final profile = WaifuProfiles.getById(rawId);

    await syncIdentity(context, rawId);

    try {
      await context.read<ThemeProvider>().setMode(profile.themeMode);
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      themeNotifier.value = profile.themeMode;
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    if (clearManualAccent) {
      try {
        await context.read<ThemeProvider>().setAccentColor(null);
      } catch (e, st) {
        AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
      }
    }

    try {
      await context.read<SettingsProvider>().setOutfit(profile.outfit);
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    try {
      await context.read<SettingsProvider>().clearCustomAppIcon();
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await LauncherIconService.switchIcon(profile.id);
        await LauncherIconService.setAppName(profile.name);
      } catch (e, st) {
        AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
      }
    }

    try {
      await ProactiveEngineService.instance.refreshPersonaAppearance();
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    final activeCompanion = await _syncCompanionProfile(
      context,
      profile.id,
      profile.name,
      personaKey: profile.personaKey,
    );

    try {
      await context.read<ChatProvider>().reloadChatHistory(
        historyId: activeCompanion?.id ?? profile.id,
      );
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    return profile;
  }

  /// Non-waifu companions (e.g. CustomPersona) have no dedicated visual skin,
  /// so they ride the default waifu profile — same mapping 'Custom' has always
  /// had (normalize() lands custom keys on `zero_two`). No theme/outfit/icon
  /// writes are performed here; only the persona dual-write below.
  static WaifuProfile resolveVisualIdentity(CompanionIdentity identity) =>
      WaifuProfiles.getById(identity.id);

  /// CompanionIdentity entry point: applies ANY companion.
  ///
  ///  • [WaifuProfile] → delegates to [apply] (full re-skin, unchanged).
  ///  • Everything else (CustomPersona, …) keeps the current visual skin and
  ///    dual-writes the persona key exactly like [apply] does for waifus:
  ///    `PersonaProvider.setPersona` (persists the key into the shared
  ///    'selected_persona_v1' slot) + `ChatProvider.selectedPersona` + a
  ///    final re-persist so synchronous readers stay consistent.
  static Future<WaifuProfile> applyAny(
    BuildContext context,
    CompanionIdentity identity, {
    bool clearManualAccent = true,
  }) async {
    if (identity is WaifuProfile) {
      return apply(context, identity.id, clearManualAccent: clearManualAccent);
    }

    final visual = resolveVisualIdentity(identity);

    // Persona — persisted by setPersona itself (same as apply() step 5).
    try {
      await context.read<PersonaProvider>().setPersona(identity.id);
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    // Chat identity — copy of apply()'s dual-write pattern.
    try {
      context.read<ChatProvider>().selectedPersona = identity.id;
      try {
        await PrefsCache.instance.setString(
          PrefsKeys.selectedPersona,
          identity.id,
        );
      } catch (e, st) {
        AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
      }
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      await FirestoreService().saveSetting('selectedPersonaId', identity.id);
    } catch (e, st) {
      AppLogger.warn(
        'WaifuProfileApplier',
        'Persona cloud sync skipped: $e',
        e,
        st,
      );
    }

    final activeCompanion = await _syncCompanionProfile(
      context,
      identity.id,
      identity.name,
      personaKey: identity.id,
    );

    try {
      await context.read<ChatProvider>().reloadChatHistory(
        historyId: activeCompanion?.id ?? identity.id,
      );
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }

    return visual;
  }

  /// Non-context variant for background isolates / services that can't
  /// touch Provider. Persists id + outfit path only; UI picks it up on
  /// next ThemeProvider/SettingsProvider load.
  static Future<WaifuProfile> applyHeadless(String rawId) async {
    final profile = WaifuProfiles.getById(rawId);
    try {
      await PrefsCache.instance.setString(
        PrefsKeys.selectedPersona,
        profile.id,
      );
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      await PrefsCache.instance.setString(PrefsKeys.outfitV1, profile.outfit);
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    try {
      await PrefsCache.instance.setInt(
        PrefsKeys.appThemeIndex,
        profile.themeMode.index,
      );
    } catch (e, st) {
      AppLogger.warn('WaifuProfileApplier', 'Caught: $e', e, st);
    }
    return profile;
  }
}

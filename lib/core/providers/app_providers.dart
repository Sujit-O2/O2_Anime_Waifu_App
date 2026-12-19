import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'chat_provider.dart';
import 'voice_provider.dart';
import 'theme_provider.dart';
import 'settings_provider.dart';
import 'persona_provider.dart';
import 'companion_profile_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:anime_waifu/features/companion_actions/companion_quick_actions_settings.dart';

class AppProviders extends StatelessWidget {
  final Widget child;
  const AppProviders({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => PersonaProvider()),
        ChangeNotifierProvider(create: (_) => CompanionProfileProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => VoiceProvider()),
        ChangeNotifierProvider(create: (_) => CompanionQuickActionsSettings()),
      ],
      child: _AppBootstrap(child: child),
    );
  }
}

class _AppBootstrap extends StatefulWidget {
  final Widget child;
  const _AppBootstrap({required this.child});

  @override
  State<_AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<_AppBootstrap> {
  Future<void>? _initializationFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _initializationFuture = _initializeProviders();
      });
    });
  }

  Future<void> _initializeProviders() async {
    try {
      final themeProvider = context.read<ThemeProvider>();
      final settingsProvider = context.read<SettingsProvider>();
      final companionQuickActions = context
          .read<CompanionQuickActionsSettings>();
      final personaProvider = context.read<PersonaProvider>();
      final chatProvider = context.read<ChatProvider>();
      final companionProfiles = context.read<CompanionProfileProvider>();

      await Future.wait([
        themeProvider.restore(),
        settingsProvider.loadAll(),
        companionQuickActions.reload(),
        personaProvider.initialize(),
        chatProvider.loadPersistedState(),
        companionProfiles.initialize(),
      ]);
      chatProvider.setActiveCompanionProfile(companionProfiles.active?.id);

      // One-time migration: existing users who picked Rem/Celty/Mikasa before
      // full re-skin existed get their waifu's theme + outfit applied once.
      // Afterwards manual theme/outfit changes stick until next waifu switch.
      try {
        final prefs = PrefsCache.instance;
        const migratedKey = 'waifu_reskin_migrated_v1';
        if (prefs.getBool(migratedKey) != true) {
          final waifu = WaifuProfiles.current;
          if (themeProvider.mode != waifu.themeMode) {
            await themeProvider.setMode(waifu.themeMode);
          }
          if (!settingsProvider.selectedOutfit.contains(waifu.id) &&
              !settingsProvider.chatImageFromSystem) {
            await settingsProvider.setOutfit(waifu.outfit);
          }
          // Sync provider persona keys to canonical waifu (prompt + history).
          final normalizedId = WaifuProfiles.normalize(
            personaProvider.selectedPersona,
          );
          if (normalizedId !=
              WaifuProfiles.normalize(chatProvider.selectedPersona)) {
            chatProvider.selectedPersona = WaifuProfiles.getById(
              normalizedId,
            ).personaKey;
          }
          await prefs.setBool(migratedKey, true);
        }
      } catch (e, st) {
        AppLogger.warn(
          'AppBootstrap',
          'Waifu reskin migration skipped: $e\n$st',
        );
      }

      // Restore the active waifu profile (theme, outfit, icon, companion profile, chat history)
      final currentWaifuId = WaifuProfiles.current.id;
      final activeCompanion = companionProfiles.active;
      // If the active companion is a custom persona (e.g. non-waifu), preserve it.
      // Otherwise, the saved waifu identity is the single source of truth.
      final effectiveId =
          (activeCompanion != null &&
              !WaifuProfiles.all.any((p) => p.id == activeCompanion.personaId))
          ? activeCompanion.personaId
          : currentWaifuId;
      try {
        if (!mounted) return;
        await WaifuProfileApplier.apply(
          context,
          effectiveId,
          clearManualAccent: false,
        );
      } catch (e, st) {
        AppLogger.warn('AppBootstrap', 'Waifu profile apply skipped: $e\n$st');
      }
    } on TimeoutException catch (e, st) {
      AppLogger.error('AppBootstrap', 'Provider init timed out', e, st);
      if (kDebugMode) {
        AppLogger.debug('Auto', 'Provider init error: $e\n$st');
      }
    } catch (e, st) {
      AppLogger.error('AppBootstrap', 'Provider init failed', e, st);
      if (kDebugMode) {
        AppLogger.debug('Auto', 'Provider init error: $e\n$st');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _initializationFuture;
    if (future == null) {
      return Material(
        color: LauncherColors.surfaceDark,
        child: Center(
          child: CircularProgressIndicator(
            color: WaifuProfiles.current.accentColor,
          ),
        ),
      );
    }
    return FutureBuilder<void>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Material(
            color: LauncherColors.surfaceDark,
            child: Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Material(
            color: LauncherColors.surfaceDark,
            child: Center(
              child: Text(
                'Init Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }
        return widget.child;
      },
    );
  }
}

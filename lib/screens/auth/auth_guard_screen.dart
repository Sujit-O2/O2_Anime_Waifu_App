import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/core/providers/auth_gate_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/screens/utilities/login_screen.dart';
import 'package:anime_waifu/screens/utilities/onboarding_flow.dart';
import 'package:anime_waifu/screens/utilities/companion_selection_page.dart';
import 'package:anime_waifu/main.dart' show firebaseInitFailed;
import 'package:anime_waifu/services/waifu_profile_applier.dart';

/// Shows LoginScreen if user is not authenticated.
/// After login, [AuthGateProvider] flips to [AuthGateState.ready] so subsequent
/// launches go straight to the app. This widget only owns the notifier
/// instance (exposed to its subtree via `ChangeNotifierProvider.value`); every
/// gate decision lives in the provider, so this is a pure renderer for
/// [AuthGateState].
class AuthGuardScreen extends StatefulWidget {
  final Widget child;
  const AuthGuardScreen({super.key, required this.child});

  @override
  State<AuthGuardScreen> createState() => _AuthGuardScreenState();
}

class _AuthGuardScreenState extends State<AuthGuardScreen> {
  late final AuthGateProvider _authGate;

  @override
  void initState() {
    super.initState();
    // `context.read` does not register a dependency, so it is safe in
    // `initState`: SettingsProvider is provided above MaterialApp by
    // AppProviders.
    _authGate = AuthGateProvider(
      settingsProvider: context.read<SettingsProvider>(),
      onPersonaRestored: (personaId) async {
        if (!mounted) return;
        await WaifuProfileApplier.apply(context, personaId);
      },
    )..start();
  }

  @override
  void dispose() {
    _authGate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthGateProvider>.value(
      value: _authGate,
      child: Selector<AuthGateProvider, AuthGateState>(
        selector: (_, gate) => gate.state,
        builder: (context, state, _) => _buildForState(context, state),
      ),
    );
  }

  Widget _buildForState(BuildContext context, AuthGateState state) {
    switch (state) {
      case AuthGateState.loading:
        final bool degraded = firebaseInitFailed;
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: AppLocalizations.of(context).loading,
                  child: CircularProgressIndicator(
                    color: WaifuProfiles.current.accentColor,
                  ),
                ),
                if (degraded) ...[
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      AppLocalizations.of(context).offlineModeBanner,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      case AuthGateState.unauthenticated:
        return LoginScreen(onDone: _authGate.onLoginComplete);
      case AuthGateState.onboarding:
        return OnboardingFlow(
          onComplete: _authGate.onOnboardingComplete,
          onSkip: _authGate.onOnboardingSkipped,
        );
      case AuthGateState.personaSelection:
        return CompanionSelectionPage(
          isStandalone: false,
          onComplete: _authGate.onPersonaComplete,
        );
      case AuthGateState.ready:
        return _buildChild(context);
    }
  }

  Widget _buildChild(BuildContext context) {
    try {
      return widget.child;
    } catch (e, st) {
      AppLogger.error(
        'AuthGuardScreen',
        'FirstLaunchGate child error: $e',
        e,
        st,
      );
      final theme = Theme.of(context);
      final ColorScheme scheme = theme.colorScheme;
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, color: scheme.error, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).errorGeneric,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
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
  }
}

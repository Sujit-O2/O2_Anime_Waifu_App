import 'dart:async';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/launcher/o2_launcher_home.dart';
import 'package:anime_waifu/screens/launcher/app_drawer_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/navigation/embedded_back_bridge.dart';
import 'package:anime_waifu/widgets/launcher_home_action_scope.dart';
import 'package:provider/provider.dart';

/// LauncherShell wraps the O2 Launcher home, existing chat, and settings
/// into a bottom-tab navigation shell with animated transitions.
class LauncherShell extends StatefulWidget {
  final Widget chatWidget;
  final Widget? featuresWidget;
  final Widget? settingsWidget;
  final VoidCallback? onVoiceActivate;
  final Function(String)? onCommand;
  final bool isListening;

  const LauncherShell({
    super.key,
    required this.chatWidget,
    this.featuresWidget,
    this.settingsWidget,
    this.onVoiceActivate,
    this.onCommand,
    this.isListening = false,
  });

  @override
  State<LauncherShell> createState() => _LauncherShellState();
}

/// Double-back-to-exit gate (N11).
///
/// Extracted from the shell so the timing logic is testable without pumping
/// the whole launcher. The timer is owned here and must be released with
/// [dispose] — an uncancelled `Future.delayed` in this position has leaked
/// before.
class DoubleBackExitGate {
  DoubleBackExitGate({
    this.timeout = const Duration(seconds: 2),
    this.onFirstBack,
    this.onExit,
  });

  /// How long the first press stays "armed".
  final Duration timeout;

  /// Invoked when the first back press arms the gate (show the hint).
  final VoidCallback? onFirstBack;

  /// Invoked when the second back press arrives while armed.
  final VoidCallback? onExit;

  Timer? _timer;
  bool _armed = false;

  /// Whether a back press right now would exit the app.
  bool get isArmed => _armed;

  /// Registers a back press. Returns `true` when the app should exit.
  bool registerBackPress() {
    if (_armed) {
      _disarm();
      onExit?.call();
      return true;
    }
    _armed = true;
    _timer?.cancel();
    _timer = Timer(timeout, _disarm);
    onFirstBack?.call();
    return false;
  }

  /// Releases the timer. Safe to call more than once.
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _armed = false;
  }

  void _disarm() {
    _armed = false;
    _timer?.cancel();
    _timer = null;
  }
}

class _LauncherShellState extends State<LauncherShell> {
  int _currentIndex = 0;
  bool _showAppDrawer = false;
  late final DoubleBackExitGate _exitGate = DoubleBackExitGate(
    onFirstBack: _showExitHint,
    onExit: () => SystemNavigator.pop(),
  );

  /// N12: the launcher tab is drawn edge-to-edge behind hidden system bars, so
  /// the *page* (not the tab) owns the immersive mode. Entering/leaving that
  /// page is a genuine page-level transition; tab switching inside the shell is
  /// handled purely with [AnnotatedRegion] so no global overlay state is
  /// mutated while the user just moves between tabs.
  void _setImmersivePage(bool immersive) {
    SystemChrome.setEnabledSystemUIMode(
      immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  /// N12: per-tab overlay style derived from the active theme instead of a
  /// global `SystemChrome.setSystemUIOverlayStyle` call.
  ///
  /// Status-bar icons are always light because StatusBarScrim paints a
  /// dark band behind them whenever the bar is revealed (keyboard opening
  /// under immersiveSticky). The navigation bar keeps its theme mapping —
  /// it floats over page content, not over the scrim.
  static SystemUiOverlayStyle _overlayStyleFor(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final Brightness icons = brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarDividerColor: Colors.transparent,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    );
  }

  void _showExitHint() {
    if (!mounted) return;
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    // Page-level immersive entry for the launcher.
    _setImmersivePage(true);
  }

  @override
  void dispose() {
    _exitGate.dispose();
    // Leave immersive mode on the way out so other pages get their bars back.
    _setImmersivePage(false);
    super.dispose();
  }

  void _openChat() => _switchTab(1);
  void _openAppsDrawer() => setState(() => _showAppDrawer = true);
  void _closeAppsDrawer() => setState(() => _showAppDrawer = false);

  Widget _buildTab(int index, String waifuId, String personaKey) {
    switch (index) {
      case 0:
        return O2LauncherHome(
          key: ValueKey('launcher_home_${waifuId}_$personaKey'),
          isListening: widget.isListening,
          onOpenChat: _openChat,
          onOpenAppsDrawer: _openAppsDrawer,
          onVoiceActivate: () => widget.onVoiceActivate?.call(),
          onCommand: (cmd) => widget.onCommand?.call(cmd),
        );
      case 1:
        return KeyedSubtree(
          key: ValueKey('chat_tab_${waifuId}_$personaKey'),
          child: widget.chatWidget,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  void _switchTab(int index) {
    if (index == _currentIndex) return;
    // N12: tab switches never touch the global system-UI mode; the overlay
    // style follows the theme via the AnnotatedRegion in build().
    setState(() => _currentIndex = index);
  }

  /// N11: the drawer closes, then the shell returns to its root tab, and only
  /// from there does a back press mean "leave". The last step needs a second
  /// press inside [DoubleBackExitGate.timeout] so back is never a dead press.
  void _handleBack() {
    if (_showAppDrawer) {
      _closeAppsDrawer();
      return;
    }
    // Embedded chat owns its internal pages first (drawer/nav depth).
    if (_currentIndex == 1 && EmbeddedBackBridge.handleBack()) {
      return;
    }
    if (_currentIndex != 0) {
      _switchTab(0);
      return;
    }
    _exitGate.registerBackPress();
  }

  @override
  Widget build(BuildContext context) {
    final personaKey =
        context.watch<PersonaProvider?>()?.selectedPersona ?? 'Default';
    final waifuId = WaifuProfiles.normalize(personaKey);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _overlayStyleFor(context),
        child: Stack(
          children: [
            // Main content — Offstage keeps hidden tabs mounted (for wake word)
            // but does NOT lay them out, preventing layout cascade errors.
            Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              body: Stack(
                children: [
                  LauncherHomeActionScope(
                    onHome: () {
                      HapticGate.run(HapticFeedback.lightImpact);
                      _switchTab(0);
                    },
                    child: IndexedStack(
                      index: _currentIndex,
                      children: [
                        _buildTab(0, waifuId, personaKey),
                        _buildTab(1, waifuId, personaKey),
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: null,
            ),
            // App drawer overlay with animated entrance
            if (_showAppDrawer) _AppDrawerOverlay(onClose: _closeAppsDrawer),
          ],
        ),
      ),
    );
  }
}

class _AppDrawerOverlay extends StatefulWidget {
  final VoidCallback onClose;
  const _AppDrawerOverlay({required this.onClose});

  @override
  State<_AppDrawerOverlay> createState() => _AppDrawerOverlayState();
}

class _AppDrawerOverlayState extends State<_AppDrawerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late final Animation<double> _slideAnimation;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _slideAnimation = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    );
    _slideController.forward();
  }

  void _close() {
    if (_isClosing) return;
    _isClosing = true;
    _slideController.reverse().then((_) => widget.onClose());
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, _) {
        final t = _slideAnimation.value;
        return Material(
          color: Colors.black.withValues(alpha: 0.5 * t),
          child: GestureDetector(
            onTap: _close,
            child: Stack(
              children: [
                const SizedBox.expand(),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  top: MediaQuery.of(context).size.height * (1 - t * 0.92),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      child: AppDrawerPage(onClose: _close),
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: MediaQuery.of(context).padding.top + 8,
                  end: 16,
                  child: GestureDetector(
                    onTap: _close,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 22,
                      ),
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
}

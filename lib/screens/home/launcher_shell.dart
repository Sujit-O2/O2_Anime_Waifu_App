import 'dart:async';
import 'dart:ui';
import 'package:anime_waifu/screens/launcher/o2_launcher_home.dart';
import 'package:anime_waifu/screens/launcher/app_drawer_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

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
  static SystemUiOverlayStyle _overlayStyleFor(BuildContext context) {
    final Brightness brightness = Theme.of(context).brightness;
    final Brightness icons =
        brightness == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: brightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarDividerColor: Colors.transparent,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    );
  }

  void _showExitHint() {
    if (!mounted) return;
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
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

  Widget _buildTab(int index) {
    switch (index) {
      case 0:
        return O2LauncherHome(
          isListening: widget.isListening,
          onOpenChat: _openChat,
          onOpenAppsDrawer: _openAppsDrawer,
          onVoiceActivate: () => widget.onVoiceActivate?.call(),
          onCommand: (cmd) => widget.onCommand?.call(cmd),
        );
      case 1:
        return widget.chatWidget;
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
    if (_currentIndex != 0) {
      _switchTab(0);
      return;
    }
    _exitGate.registerBackPress();
  }

  @override
  Widget build(BuildContext context) {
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
                  IndexedStack(
                    index: _currentIndex,
                    children: [
                      _buildTab(0),
                      _buildTab(1),
                    ],
                  ),
                  // Back-to-launcher button on the Chat tab. The bottom nav is
                  // hidden there, so without this there's no visible way home.
                   if (_currentIndex == 1)
                    PositionedDirectional(
                      top: MediaQuery.of(context).padding.top +
                          kToolbarHeight +
                          8,
                      end: 16,
                      child: GestureDetector(
                        onTap: () {
                          HapticGate.run(HapticFeedback.lightImpact);
                          _switchTab(0);
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 0.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: 8,
                                spreadRadius: -2,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.home_rounded,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              bottomNavigationBar: _showAppDrawer || _currentIndex == 1
                  ? null
                  : _BottomNavBar(
                      currentIndex: _currentIndex,
                      onTap: _switchTab,
                    ),
            ),

            // App drawer overlay with animated entrance
            if (_showAppDrawer)
              _AppDrawerOverlay(onClose: _closeAppsDrawer),
          ],
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.04),
                Colors.white.withValues(alpha: 0.01),
              ],
            ),
            border: Border(
              top: BorderSide(
                color: LauncherColors.secondary.withValues(alpha: 0.08),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    isSelected: currentIndex == 0,
                    onTap: () => onTap(0),
                    activeColor: LauncherColors.accent,
                  ),
                  _NavItem(
                    icon: Icons.chat_bubble_rounded,
                    label: 'Chat',
                    isSelected: currentIndex == 1,
                    onTap: () => onTap(1),
                    activeColor: LauncherColors.secondary,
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color activeColor;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.activeColor = LauncherColors.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? activeColor
        : Colors.white.withValues(alpha: 0.35);
    return GestureDetector(
      onTap: () {
        HapticGate.run(HapticFeedback.lightImpact);
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: isSelected
            ? BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    activeColor.withValues(alpha: 0.12),
                    activeColor.withValues(alpha: 0.04),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.15),
                    blurRadius: 12,
                    spreadRadius: -4,
                  ),
                ],
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: color,
              size: isSelected ? 23 : 21,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: color,
                letterSpacing: isSelected ? 0.5 : 0,
              ),
            ),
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
                  end: 16,                    child: GestureDetector(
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

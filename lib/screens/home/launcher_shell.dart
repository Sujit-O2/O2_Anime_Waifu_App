import 'dart:ui';
import 'package:anime_waifu/screens/launcher/o2_launcher_home.dart';
import 'package:anime_waifu/screens/launcher/app_drawer_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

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

class _LauncherShellState extends State<LauncherShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int _previousIndex = 0;
  bool _showAppDrawer = false;
  late final AnimationController _slideController;
  late final Animation<Offset> _slideInAnimation;
  late final Animation<Offset> _slideOutAnimation;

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
    _previousIndex = _currentIndex;
    setState(() => _currentIndex = index);
    _slideController.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _slideInAnimation = Tween<Offset>(
      begin: Offset(0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    _slideOutAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(-0.3, 0),
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeInCubic,
    ));
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_showAppDrawer) {
            _closeAppsDrawer();
          } else if (_currentIndex != 0) {
            _switchTab(0);
          }
        }
      },
      child: Stack(
        children: [
          // Main content — IndexedStack preserves state across tabs
          Scaffold(
            backgroundColor: const Color(0xFF05000A),
            body: Stack(
              children: [
                AnimatedBuilder(
                  animation: _slideController,
                  builder: (context, _) {
                    final t = _slideController.value;
                    if (t == 0) return _buildTab(_currentIndex);
                    return Stack(
                      children: [
                        // Outgoing tab slides left
                        FractionalTranslation(
                          translation: _slideOutAnimation.value,
                          child: RepaintBoundary(
                            child: IgnorePointer(
                              child: _buildTab(_previousIndex),
                            ),
                          ),
                        ),
                        // Incoming tab slides in from right
                        FractionalTranslation(
                          translation: _slideInAnimation.value,
                          child: RepaintBoundary(
                            child: _buildTab(_currentIndex),
                          ),
                        ),
                        // Darken during transition
                        if (t > 0 && t < 1)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Container(
                                color: const Color(0xFF05000A)
                                    .withValues(alpha: (1 - t) * 0.12),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                // Back-to-launcher button on the Chat tab. The bottom nav is
                // hidden there, so without this there's no visible way home.
                if (_currentIndex == 1)
                  Positioned(
                    top: MediaQuery.of(context).padding.top +
                        kToolbarHeight +
                        8,
                    right: 16,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _switchTab(0);
                      },
                      child: Container(
                        width: 36,
                        height: 36,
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
                          size: 18,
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
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.08),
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
                    activeColor: const Color(0xFFFF2D6F),
                  ),
                  _NavItem(
                    icon: Icons.chat_bubble_rounded,
                    label: 'Chat',
                    isSelected: currentIndex == 1,
                    onTap: () => onTap(1),
                    activeColor: const Color(0xFF8B5CF6),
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
    this.activeColor = const Color(0xFFFF2D6F),
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? activeColor
        : Colors.white.withValues(alpha: 0.35);
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                    onTap: () {},
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      child: AppDrawerPage(onClose: _close),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  right: 16,                    child: GestureDetector(
                    onTap: _close,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 20,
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

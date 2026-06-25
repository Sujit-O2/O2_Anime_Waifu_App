import 'package:anime_waifu/screens/home/app_drawer.dart';
import 'package:anime_waifu/screens/home/launcher_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// LauncherShell wraps the O2 Launcher home, existing chat, and settings
/// into a bottom-tab navigation shell.
///
/// The [chatWidget] is the existing chat page (ChatHomePage).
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

class _LauncherShellState extends State<LauncherShell> {
  int _currentIndex = 0;
  bool _showAppDrawer = false;

  void _openChat() => setState(() => _currentIndex = 1);
  void _openAppsDrawer() => setState(() => _showAppDrawer = true);
  void _closeAppsDrawer() => setState(() => _showAppDrawer = false);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0 && !_showAppDrawer,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_showAppDrawer) {
            _closeAppsDrawer();
          } else if (_currentIndex != 0) {
            setState(() => _currentIndex = 0);
          }
        }
      },
      child: Stack(
        children: [
          // Main content
          Scaffold(
            backgroundColor: const Color(0xFF05000A),
            body: IndexedStack(
              index: _currentIndex,
              children: [
                // Tab 0: Launcher Home
                LauncherHome(
                  isListening: widget.isListening,
                  onOpenChat: _openChat,
                  onOpenAppsDrawer: _openAppsDrawer,
                  onVoiceActivate: () => widget.onVoiceActivate?.call(),
                  onCommand: (cmd) => widget.onCommand?.call(cmd),
                ),

                // Tab 1: Chat (existing)
                widget.chatWidget,

                // Tab 2: Features (existing)
                widget.featuresWidget ?? const _PlaceholderTab(label: 'Features'),

                // Tab 3: Settings (existing)
                widget.settingsWidget ?? const _PlaceholderTab(label: 'Settings'),
              ],
            ),
            bottomNavigationBar: _showAppDrawer
                ? null
                : _BottomNavBar(
                    currentIndex: _currentIndex,
                    onTap: (i) => setState(() => _currentIndex = i),
                  ),
          ),

          // App drawer overlay
          if (_showAppDrawer)
            AnimatedOpacity(
              opacity: _showAppDrawer ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: AppDrawer(onClose: _closeAppsDrawer),
            ),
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
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0012).withValues(alpha: 0.95),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.chat_bubble_rounded,
                label: 'Chat',
                isSelected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.grid_view_rounded,
                label: 'Features',
                isSelected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.settings_rounded,
                label: 'Settings',
                isSelected: currentIndex == 3,
                onTap: () => onTap(3),
              ),
            ],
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

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? const Color(0xFFFF0057)
        : Colors.white.withValues(alpha: 0.4);
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final String label;
  const _PlaceholderTab({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 18,
          color: Colors.white.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}

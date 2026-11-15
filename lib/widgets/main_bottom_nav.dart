import 'dart:ui';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// Premium floating glassmorphic bottom navigation bar.
/// Modern, responsive design with smooth micro-animations.
class MainBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color accentColor;

  /// #232: destinations are configurable — pass a custom list to reorder,
  /// localize or trim the bar. Defaults to [defaultItems].
  final List<NavBarItem>? items;

  const MainBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.accentColor,
    this.items,
  });

  /// The stock Zero Two OS destinations.
  static const List<NavBarItem> defaultItems = [
    NavBarItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Chat',
    ),
    NavBarItem(
      icon: Icons.notifications_outlined,
      activeIcon: Icons.notifications_rounded,
      label: 'Alerts',
    ),
    NavBarItem(
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: 'Explore',
    ),
    NavBarItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
    NavBarItem(
      icon: Icons.palette_outlined,
      activeIcon: Icons.palette_rounded,
      label: 'Themes',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final explicitItems = items;
    final navItems = (explicitItems != null && explicitItems.isNotEmpty)
        ? explicitItems
        : defaultItems;
    final selectedIndex = currentIndex.clamp(0, navItems.length - 1);
    final tokens = context.appTokens;

    return RepaintBoundary(
      child: Container(
        margin: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          bottomPadding > 0 ? bottomPadding + 10 : 20,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.panel.withValues(alpha: 0.94),
                    tokens.panelElevated.withValues(alpha: 0.86),
                  ],
                ),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.16),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, -2),
                    spreadRadius: -8,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                    spreadRadius: -14,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(
                  navItems.length,
                  (i) => Expanded(
                    child: _NavButton(
                      item: navItems[i],
                      isSelected: selectedIndex == i,
                      accentColor: accentColor,
                      disableAnimations: disableAnimations,
                      onTap: () {
                        if (selectedIndex != i) {
                          HapticGate.run(HapticFeedback.mediumImpact);
                        }
                        onTap(i);
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A single destination in [MainBottomNav].
class NavBarItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _NavButton extends StatefulWidget {
  final NavBarItem item;
  final bool isSelected;
  final Color accentColor;
  final bool disableAnimations;
  final VoidCallback onTap;
  const _NavButton({
    required this.item,
    required this.isSelected,
    required this.accentColor,
    required this.disableAnimations,
    required this.onTap,
  });
  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 400),
      reverseDuration: widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 300),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 1.22,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _glow = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    if (widget.isSelected) _ctrl.value = 1;
  }

  @override
  void didUpdateWidget(covariant _NavButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.disableAnimations != oldWidget.disableAnimations) {
      _ctrl.duration = widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 360);
      _ctrl.reverseDuration = widget.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220);
    }
    if (widget.isSelected && !oldWidget.isSelected) {
      _ctrl.forward(from: 0);
    } else if (!widget.isSelected && oldWidget.isSelected) {
      _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 320);
    final tokens = context.appTokens;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: 'Navigate to ${widget.item.label}',
      child: Tooltip(
        message: widget.item.label,
        waitDuration: const Duration(milliseconds: 500),
        child: InkResponse(
          onTap: widget.onTap,
          radius: 36,
          containedInkWell: true,
          highlightShape: BoxShape.rectangle,
          splashColor: widget.accentColor.withValues(alpha: 0.15),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, _) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      width: widget.isSelected ? 48 : 0,
                      height: widget.isSelected ? 34 : 0,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: widget.isSelected
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  widget.accentColor.withValues(alpha: 0.30),
                                  widget.accentColor.withValues(alpha: 0.12),
                                ],
                              )
                            : null,
                        boxShadow: widget.isSelected
                            ? [
                                BoxShadow(
                                  color: widget.accentColor.withValues(
                                    alpha: 0.5 * _glow.value,
                                  ),
                                  blurRadius: 14,
                                  spreadRadius: -4,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    Transform.scale(
                      scale: _scale.value,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          widget.isSelected
                              ? widget.item.activeIcon
                              : widget.item.icon,
                          key: ValueKey(widget.isSelected),
                          color: widget.isSelected
                              ? widget.accentColor
                              : tokens.textMuted,
                          size: 24,
                          semanticLabel: widget.item.label,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  style: GoogleFonts.outfit(
                    color: widget.isSelected
                        ? widget.accentColor
                        : tokens.textMuted,
                    fontSize: widget.isSelected ? 11 : 10,
                    fontWeight: widget.isSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    letterSpacing: widget.isSelected ? 0.5 : 0.2,
                  ),
                  child: Text(
                    widget.item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: widget.isSelected ? 4 : 0,
                  height: widget.isSelected ? 4 : 0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accentColor,
                    boxShadow: widget.isSelected
                        ? [
                            BoxShadow(
                              color: widget.accentColor.withValues(alpha: 0.5),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

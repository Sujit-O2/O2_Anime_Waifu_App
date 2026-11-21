import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'companion_action.dart';
import 'companion_action_registry.dart';
import 'companion_quick_actions_settings.dart';

/// Shared by the launcher panel and the chat avatar so tapping the avatar is
/// treated as "inside" and does not dismiss the menu before its toggle runs.
const Object companionQuickActionsTapRegionId = 'o2_companion_quick_actions';

/// Compact, horizontally scrollable launcher rendered directly above the chat
/// composer. It never owns focus and never covers the text field.
class CompanionQuickActionsLauncher extends StatefulWidget {
  const CompanionQuickActionsLauncher({
    super.key,
    required this.isOpen,
    required this.actions,
    required this.registeredIds,
    required this.settings,
    required this.accentColor,
    required this.onClose,
    required this.onExecute,
  });

  final bool isOpen;
  final List<CompanionActionDefinition> actions;
  final Set<String> registeredIds;
  final CompanionQuickActionsSettings settings;
  final Color accentColor;
  final VoidCallback onClose;
  final Future<void> Function(String id, CompanionActionInvocation invocation)
  onExecute;

  @override
  State<CompanionQuickActionsLauncher> createState() =>
      _CompanionQuickActionsLauncherState();
}

class _CompanionQuickActionsLauncherState
    extends State<CompanionQuickActionsLauncher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.settings.animationDuration,
  );
  Timer? _feedbackTimer;
  String? _runningId;
  bool _moreExpanded = false;
  CompanionActionCategory? _filter;

  @override
  void initState() {
    super.initState();
    if (widget.isOpen) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant CompanionQuickActionsLauncher oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.settings.animationDuration;
    if (widget.isOpen != oldWidget.isOpen) {
      if (widget.isOpen) {
        if (widget.settings.animationsEnabled) {
          unawaited(_controller.forward());
        } else {
          _controller.value = 1;
        }
      } else {
        _moreExpanded = false;
        _filter = null;
        if (widget.settings.animationsEnabled) {
          unawaited(_controller.reverse());
        } else {
          _controller.value = 0;
        }
      }
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  List<CompanionActionDefinition> get _visible {
    final filter = _filter;
    if (filter == null) return widget.actions;
    return widget.actions.where((action) => action.category == filter).toList();
  }

  Future<void> _run(CompanionActionDefinition definition) async {
    if (!definition.supported &&
        !widget.registeredIds.contains(definition.id)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${definition.label}: ${definition.pendingNote ?? 'Pending implementation.'}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (!widget.registeredIds.contains(definition.id)) return;

    if (widget.settings.hapticsEnabled) {
      HapticGate.run(HapticFeedback.selectionClick);
    }
    if (widget.settings.animationsEnabled && mounted) {
      setState(() => _runningId = definition.id);
      _feedbackTimer?.cancel();
      _feedbackTimer = Timer(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _runningId = null);
      });
    }

    final invocation = CompanionActionInvocation(
      context: context,
      setCategoryFilter: (category) {
        if (!mounted) return;
        setState(() => _filter = category);
      },
      showAllActions: () {
        if (!mounted) return;
        setState(() => _moreExpanded = true);
      },
      close: widget.onClose,
    );

    await widget.onExecute(definition.id, invocation);
    if (widget.settings.autoCloseAfterAction) widget.onClose();
  }

  Interval _stagger(int index, int count) {
    if (count <= 1 || !widget.settings.animationsEnabled) {
      return const Interval(0, 1);
    }
    final start = (index / count * 0.45).clamp(0.0, 0.8);
    return Interval(
      start,
      (start + 0.5).clamp(0.0, 1.0),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final animate = widget.settings.animationsEnabled;
    final accent = widget.accentColor;
    return TapRegion(
      groupId: companionQuickActionsTapRegionId,
      enabled: widget.isOpen,
      onTapOutside: (_) => widget.onClose(),
      child: SizeTransition(
        sizeFactor: CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutCubic,
        ),
        axisAlignment: 1,
        child: FadeTransition(
          opacity: _controller,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: AnimatedContainer(
                  duration: animate
                      ? widget.settings.animationDuration
                      : Duration.zero,
                  padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: Colors.black.withValues(alpha: 0.44),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.28),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.12),
                        blurRadius: 16,
                        spreadRadius: -6,
                      ),
                    ],
                  ),
                  child: DefaultTextStyle(
                    style: GoogleFonts.outfit(color: Colors.white),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildCategoryRow(accent),
                        const SizedBox(height: 5),
                        _buildActionRow(_visible, accent, animate),
                        if (_moreExpanded) ...[
                          const SizedBox(height: 6),
                          _buildActionRow(
                            CompanionActionCatalog.definitions,
                            accent,
                            animate,
                            showPending: true,
                          ),
                        ],
                      ],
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

  Widget _buildCategoryRow(Color accent) {
    final categories = <CompanionActionCategory?>[
      null,
      ...CompanionActionCategory.values,
    ];
    return SizedBox(
      height: 24,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final category = categories[index];
          final selected = _filter == category;
          return GestureDetector(
            onTap: () {
              if (widget.settings.hapticsEnabled) {
                HapticGate.run(HapticFeedback.selectionClick);
              }
              setState(() => _filter = category);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: selected
                    ? accent.withValues(alpha: 0.26)
                    : Colors.white.withValues(alpha: 0.05),
                border: Border.all(
                  color: selected
                      ? accent.withValues(alpha: 0.6)
                      : Colors.transparent,
                  width: 0.8,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                category?.label ?? 'All',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : Colors.white60,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionRow(
    List<CompanionActionDefinition> items,
    Color accent,
    bool animate, {
    bool showPending = false,
  }) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 58,
        child: Center(
          child: Text(
            'No shortcuts in this category',
            style: TextStyle(fontSize: 11, color: Colors.white54),
          ),
        ),
      );
    }
    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final definition = items[index];
          final isPending =
              !definition.supported &&
              !widget.registeredIds.contains(definition.id);
          final isRunning = _runningId == definition.id;
          Widget tile = _buildTile(
            definition,
            accent,
            pending: isPending && showPending,
          );
          if (animate) {
            tile = AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final interval = _stagger(index, items.length);
                final t = interval.transform(_controller.value);
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 8),
                    child: child,
                  ),
                );
              },
              child: tile,
            );
          }
          return AnimatedScale(
            scale: isRunning ? 0.9 : 1,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: tile,
          );
        },
      ),
    );
  }

  Widget _buildTile(
    CompanionActionDefinition definition,
    Color accent, {
    required bool pending,
  }) {
    final running = _runningId == definition.id;
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Semantics(
        button: true,
        enabled: !pending,
        label: pending
            ? '${definition.label}, pending implementation'
            : definition.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(_run(definition)),
          child: SizedBox(
            width: 58,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: pending
                        ? Colors.white.withValues(alpha: 0.05)
                        : accent.withValues(alpha: running ? 0.34 : 0.14),
                    border: Border.all(
                      color: pending
                          ? Colors.white.withValues(alpha: 0.12)
                          : accent.withValues(alpha: running ? 0.9 : 0.42),
                      width: running ? 1.5 : 0.9,
                    ),
                    boxShadow: running
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.45),
                              blurRadius: 14,
                              spreadRadius: -3,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    pending ? Icons.lock_outline_rounded : definition.icon,
                    size: 20,
                    color: pending
                        ? Colors.white38
                        : running
                        ? Colors.white
                        : accent,
                  ),
                ),
                const SizedBox(height: 4),
                if (widget.settings.showLabels)
                  Text(
                    pending ? 'SOON' : definition.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: pending ? Colors.white30 : Colors.white70,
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'launcher_widget_spacing.dart';
import 'premium_glass_card.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class ProductivityHubWidget extends StatefulWidget {
  const ProductivityHubWidget({super.key});

  @override
  State<ProductivityHubWidget> createState() => _ProductivityHubWidgetState();
}

class _ProductivityHubWidgetState extends State<ProductivityHubWidget> {
  final _taskController = TextEditingController();
  final List<String> _tasks = [];

  void _addTask(String task) {
    final trimmed = task.trim();
    if (trimmed.isEmpty) return;
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() {
      _tasks.add(trimmed);
      _taskController.clear();
    });
  }

  void _completeTask(int index) {
    HapticGate.run(HapticFeedback.lightImpact);
    setState(() => _tasks.removeAt(index));
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accentColor: GlassAccents.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          const GlassCardHeader(
            title: 'Quick Hub',
            icon: Icons.rocket_launch_rounded,
            accentColor: GlassAccents.purple,
          ),
          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Input row ────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusSmall,
                    ),
                    border: Border.all(
                      color: LauncherColors.secondary.withValues(alpha: 0.18),
                      width: 0.6,
                    ),
                  ),
                  child: TextField(
                    controller: _taskController,
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: LauncherWidgetSpacing.fontBody,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Add task…',
                      hintStyle: GoogleFonts.outfit(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: LauncherWidgetSpacing.fontBody,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: LauncherWidgetSpacing.small,
                        vertical: LauncherWidgetSpacing.small,
                      ),
                      border: InputBorder.none,
                    ),
                    onSubmitted: _addTask,
                  ),
                ),
              ),
              const SizedBox(width: LauncherWidgetSpacing.small),
              GestureDetector(
                onTap: () => _addTask(_taskController.text),
                child: Container(
                  width: LauncherWidgetSpacing.iconContainerMedium,
                  height: LauncherWidgetSpacing.iconContainerMedium,
                  decoration: BoxDecoration(
                    color: LauncherColors.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusSmall,
                    ),
                    border: Border.all(
                      color: LauncherColors.secondary.withValues(alpha: 0.25),
                      width: 0.6,
                    ),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: LauncherColors.secondary,
                    size: LauncherWidgetSpacing.iconMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: LauncherWidgetSpacing.small),

          // ── Task list ────────────────────────────────────────────────
          if (_tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: LauncherWidgetSpacing.medium,
              ),
              child: Center(
                child: Text(
                  'No tasks yet',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.25),
                    fontSize: LauncherWidgetSpacing.fontBody,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _tasks.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: LauncherWidgetSpacing.tiny),
              itemBuilder: (context, i) => Dismissible(
                key: Key('task_${i}_${_tasks[i]}'),
                onDismissed: (_) => _completeTask(i),
                background: Container(
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusSmall,
                    ),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(
                    right: LauncherWidgetSpacing.medium,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: Colors.white54,
                    size: LauncherWidgetSpacing.iconMedium,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LauncherWidgetSpacing.small,
                    vertical: LauncherWidgetSpacing.tiny + 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(
                      LauncherWidgetSpacing.radiusSmall,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.radio_button_unchecked_rounded,
                        size: LauncherWidgetSpacing.iconSmall,
                        color: LauncherColors.secondary.withValues(alpha: 0.55),
                      ),
                      const SizedBox(width: LauncherWidgetSpacing.small),
                      Expanded(
                        child: Text(
                          _tasks[i],
                          style: GoogleFonts.outfit(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: LauncherWidgetSpacing.fontBody,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

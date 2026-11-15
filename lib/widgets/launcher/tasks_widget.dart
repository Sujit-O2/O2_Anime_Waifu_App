import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// TasksWidget — a lightweight to-do checklist on the home screen.
///
/// Add tasks inline, tap to check them off, swipe to delete. Everything
/// persists locally as JSON; shows a live "done / total" progress bar.
class TasksWidget extends StatefulWidget {
  const TasksWidget({super.key});

  @override
  State<TasksWidget> createState() => _TasksWidgetState();
}

class _Task {
  String text;
  bool done;
  _Task(this.text, this.done);

  Map<String, dynamic> toMap() => {'t': text, 'd': done};
  factory _Task.fromMap(Map<String, dynamic> m) =>
      _Task((m['t'] ?? '').toString(), m['d'] == true);
}

class _TasksWidgetState extends State<TasksWidget> {
  static const _kTasks = 'home_tasks_v1';
  static const _green = LauncherColors.green;
  static const _cyan = LauncherColors.cyan;

  final List<_Task> _tasks = [];
  final TextEditingController _controller = TextEditingController();
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _load() {
    final raw = PrefsCache.instance.getString(_kTasks);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final list = decoded
            .whereType<Map<dynamic, dynamic>>()
            .map((e) => _Task.fromMap(Map<String, dynamic>.from(e)))
            .toList();
        setState(() {
          _tasks
            ..clear()
            ..addAll(list);
        });
      }
    } catch (e, st) {
      AppLogger.warn('TasksWidget', 'Caught: $e', e, st);
    }
  }

  void _save() {
    try {
      PrefsCache.instance.setString(
        _kTasks,
        jsonEncode(_tasks.map((t) => t.toMap()).toList()),
      );
    } catch (e) {
      // Non-fatal: persistence failed, in-memory list still works.
    }
  }

  void _add(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    setState(() {
      _tasks.add(_Task(t, false));
      _controller.clear();
      _adding = false;
    });
    _save();
    HapticGate.run(HapticFeedback.selectionClick);
  }

  void _toggle(int i) {
    setState(() => _tasks[i].done = !_tasks[i].done);
    _save();
    HapticGate.run(HapticFeedback.selectionClick);
  }

  void _remove(int i) {
    setState(() => _tasks.removeAt(i));
    _save();
    HapticGate.run(HapticFeedback.mediumImpact);
  }

  int get _doneCount => _tasks.where((t) => t.done).length;

  @override
  Widget build(BuildContext context) {
    final total = _tasks.length;
    final progress = total == 0 ? 0.0 : _doneCount / total;

    return PremiumGlassCard(
      accentColor: _green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────────────────────────────────
          Row(
            children: [
              const GlassCardHeader(
                title: 'Tasks',
                icon: Icons.checklist_rounded,
                accentColor: _green,
              ),
              const Spacer(),
              if (total > 0)
                Text(
                  '$_doneCount / $total',
                  style: GoogleFonts.orbitron(
                    color: _green.withValues(alpha: 0.8),
                    fontSize: LauncherWidgetSpacing.fontSmall,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(width: LauncherWidgetSpacing.small),
              GestureDetector(
                onTap: () {
                  setState(() => _adding = !_adding);
                  HapticGate.run(HapticFeedback.lightImpact);
                },
                child: Icon(
                  _adding ? Icons.close_rounded : Icons.add_rounded,
                  color: Colors.white.withValues(alpha: 0.6),
                  size: LauncherWidgetSpacing.iconLarge,
                ),
              ),
            ],
          ),

          // ── Progress bar ─────────────────────────────────────────────────
          if (total > 0) ...[
            const SizedBox(height: LauncherWidgetSpacing.small),
            ClipRRect(
              borderRadius: BorderRadius.circular(LauncherWidgetSpacing.tiny),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation(_green),
              ),
            ),
          ],

          const SizedBox(height: LauncherWidgetSpacing.headerSpacing),

          // ── Input / content ──────────────────────────────────────────────
          if (_adding) _buildInput(),
          if (total == 0 && !_adding)
            _buildEmpty()
          else
            ..._tasks.asMap().entries.map((e) => _buildTask(e.key, e.value)),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return Padding(
      padding: const EdgeInsets.only(bottom: LauncherWidgetSpacing.itemSpacing),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: LauncherWidgetSpacing.small + 2,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(
            LauncherWidgetSpacing.radiusMedium,
          ),
          border: Border.all(color: _cyan.withValues(alpha: 0.3), width: 0.5),
        ),
        child: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: _add,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: LauncherWidgetSpacing.fontBody,
          ),
          cursorColor: _cyan,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: 'New task…',
            hintStyle: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: LauncherWidgetSpacing.fontBody,
            ),
            suffixIcon: GestureDetector(
              onTap: () => _add(_controller.text),
              child: const Icon(
                Icons.send_rounded,
                color: _cyan,
                size: LauncherWidgetSpacing.iconMedium,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: LauncherWidgetSpacing.small,
      ),
      child: Row(
        children: [
          Icon(
            Icons.task_alt_rounded,
            color: Colors.white.withValues(alpha: 0.3),
            size: LauncherWidgetSpacing.iconMedium - 1,
          ),
          const SizedBox(width: LauncherWidgetSpacing.small),
          Text(
            'No tasks — tap + to add one',
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: LauncherWidgetSpacing.fontMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTask(int i, _Task task) {
    return Dismissible(
      key: ValueKey('task_${i}_${task.text}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _remove(i),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: LauncherWidgetSpacing.small),
        child: Icon(
          Icons.delete_rounded,
          color: LauncherColors.red.withValues(alpha: 0.7),
          size: LauncherWidgetSpacing.iconMedium,
        ),
      ),
      child: GestureDetector(
        onTap: () => _toggle(i),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: LauncherWidgetSpacing.tiny + 1,
          ),
          child: Row(
            children: [
              Icon(
                task.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: task.done ? _green : Colors.white.withValues(alpha: 0.3),
                size: LauncherWidgetSpacing.iconMedium,
              ),
              const SizedBox(width: LauncherWidgetSpacing.small + 2),
              Expanded(
                child: Text(
                  task.text,
                  style: GoogleFonts.outfit(
                    color: task.done
                        ? Colors.white.withValues(alpha: 0.35)
                        : Colors.white.withValues(alpha: 0.85),
                    fontSize: LauncherWidgetSpacing.fontBody,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    decorationColor: Colors.white.withValues(alpha: 0.35),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

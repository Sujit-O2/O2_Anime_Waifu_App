import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/constants.dart' show PrefsCache;
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/core/launcher_colors.dart';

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
      final list = (jsonDecode(raw) as List)
          .map((e) => _Task.fromMap(Map<String, dynamic>.from(e)))
          .toList();
      setState(() {
        _tasks
          ..clear()
          ..addAll(list);
      });
    } catch (_) {}
  }

  void _save() {
    try {
      PrefsCache.instance.setString(
          _kTasks, jsonEncode(_tasks.map((t) => t.toMap()).toList()));
    } catch (_) {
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
    HapticFeedback.selectionClick();
  }

  void _toggle(int i) {
    setState(() => _tasks[i].done = !_tasks[i].done);
    _save();
    HapticFeedback.selectionClick();
  }

  void _remove(int i) {
    setState(() => _tasks.removeAt(i));
    _save();
    HapticFeedback.mediumImpact();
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
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.checklist_rounded,
                    color: _green, size: 13),
              ),
              const SizedBox(width: 8),
              Text(
                'TASKS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              if (total > 0)
                Text(
                  '$_doneCount / $total',
                  style: GoogleFonts.orbitron(
                    color: _green.withValues(alpha: 0.8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  setState(() => _adding = !_adding);
                  HapticFeedback.lightImpact();
                },
                child: Icon(
                  _adding ? Icons.close_rounded : Icons.add_rounded,
                  color: Colors.white.withValues(alpha: 0.6),
                  size: 18,
                ),
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: const AlwaysStoppedAnimation(_green),
              ),
            ),
          ],
          const SizedBox(height: 10),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _cyan.withValues(alpha: 0.3), width: 0.5),
        ),
        child: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: _add,
          style: GoogleFonts.outfit(color: Colors.white, fontSize: 12),
          cursorColor: _cyan,
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: 'New task…',
            hintStyle: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.3), fontSize: 12),
            suffixIcon: GestureDetector(
              onTap: () => _add(_controller.text),
              child: const Icon(Icons.send_rounded, color: _cyan, size: 16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(Icons.task_alt_rounded,
              color: Colors.white.withValues(alpha: 0.3), size: 15),
          const SizedBox(width: 8),
          Text(
            'No tasks — tap + to add one',
            style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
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
        padding: const EdgeInsets.only(right: 8),
        child: Icon(Icons.delete_rounded,
            color: LauncherColors.red.withValues(alpha: 0.7), size: 16),
      ),
      child: GestureDetector(
        onTap: () => _toggle(i),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(
                task.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: task.done ? _green : Colors.white.withValues(alpha: 0.3),
                size: 17,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  task.text,
                  style: GoogleFonts.outfit(
                    color: task.done
                        ? Colors.white.withValues(alpha: 0.35)
                        : Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    decoration:
                        task.done ? TextDecoration.lineThrough : null,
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

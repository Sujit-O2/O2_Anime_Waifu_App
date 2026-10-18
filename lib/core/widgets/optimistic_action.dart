/// C45 — Perceived Responsiveness: Optimistic & Pessimistic Action Widgets
///
/// Perceived performance is more important than actual performance for user
/// satisfaction. These widgets make the app feel instant by:
///
///   [OptimisticAction]  — reflects the UI change before the async op confirms,
///                         then rolls back on error.
///   [OptimisticButton]  — button variant with loading spinner and rollback.
///   [PessimisticButton] — disables immediately while the async op is pending,
///                         re-enables on success or failure.
///
/// Both button variants fire [O2Haptics.tap] on press.
library;

import 'package:flutter/material.dart';

import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ─────────────────────────────────────────────────────────────────────────────
// OptimisticAction
// ─────────────────────────────────────────────────────────────────────────────

/// Immediately reflects a UI change, then executes [action] asynchronously.
/// On error the state is rolled back to the original value.
///
/// ### Type parameter [T]
/// The type of the value being toggled (e.g. `bool`, `int`, `LikeState`).
///
/// ```dart
/// OptimisticAction<bool>(
///   value: isLiked,
///   onChanged: (v) async {
///     await api.setLike(postId, v);
///   },
///   builder: (context, optimisticValue, trigger) => IconButton(
///     icon: Icon(optimisticValue ? Icons.favorite : Icons.favorite_border),
///     onPressed: () => trigger(!optimisticValue),
///   ),
/// )
/// ```
class OptimisticAction<T> extends StatefulWidget {
  /// Current confirmed value.
  final T value;

  /// Async operation that should persist the new value.
  ///
  /// If this throws the value is rolled back to [value].
  final Future<void> Function(T newValue) onChanged;

  /// Builds the child with the *optimistic* (unconfirmed) value.
  ///
  /// [trigger] is called to request a value change.
  final Widget Function(
    BuildContext context,
    T optimisticValue,
    void Function(T newValue) trigger,
  ) builder;

  const OptimisticAction({
    super.key,
    required this.value,
    required this.onChanged,
    required this.builder,
  });

  @override
  State<OptimisticAction<T>> createState() => _OptimisticActionState<T>();
}

class _OptimisticActionState<T> extends State<OptimisticAction<T>> {
  late T _optimistic;

  @override
  void initState() {
    super.initState();
    _optimistic = widget.value;
  }

  @override
  void didUpdateWidget(OptimisticAction<T> old) {
    super.didUpdateWidget(old);
    // Sync when confirmed value changes externally.
    _optimistic = widget.value;
  }

  Future<void> _trigger(T newValue) async {
    final prev = _optimistic;
    setState(() => _optimistic = newValue);
    try {
      await widget.onChanged(newValue);
    } catch (e) {
      AppLogger.warn('OptimisticAction', 'Rollback on error: $e');
      if (mounted) setState(() => _optimistic = prev);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _optimistic, _trigger);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OptimisticButton
// ─────────────────────────────────────────────────────────────────────────────

/// A button that:
///   1. Fires [O2Haptics.tap] immediately.
///   2. Enters a loading state (shows spinner, disables press).
///   3. Rolls back (re-enables) if [onPressed] throws.
///
/// ```dart
/// OptimisticButton(
///   label: 'Send',
///   icon: Icons.send,
///   onPressed: () async => await api.sendMessage(text),
/// )
/// ```
class OptimisticButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Future<void> Function() onPressed;
  final ButtonStyle? style;
  final Color? loadingColor;
  final bool haptic;

  const OptimisticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style,
    this.loadingColor,
    this.haptic = true,
  });

  @override
  State<OptimisticButton> createState() => _OptimisticButtonState();
}

class _OptimisticButtonState extends State<OptimisticButton> {
  bool _loading = false;

  Future<void> _onPress() async {
    if (_loading) return;
    if (widget.haptic) O2Haptics.tap();
    setState(() => _loading = true);
    try {
      await widget.onPressed();
    } catch (e) {
      AppLogger.warn('OptimisticButton', 'Error — re-enabling: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.style ??
        FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        );

    final child = _loading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color:
                  widget.loadingColor ?? Theme.of(context).colorScheme.onPrimary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 18),
                const SizedBox(width: 6),
              ],
              Text(widget.label),
            ],
          );

    return FilledButton(
      style: effectiveStyle,
      onPressed: _loading ? null : _onPress,
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PessimisticButton
// ─────────────────────────────────────────────────────────────────────────────

/// A button that disables itself immediately on press, waits for the async
/// operation to complete, then re-enables itself.
///
/// Unlike [OptimisticButton] this shows a spinner *and* applies a disabled
/// visual during the operation rather than allowing a second press.
///
/// ```dart
/// PessimisticButton(
///   label: 'Delete',
///   icon: Icons.delete_outline,
///   onPressed: () async => await api.deleteItem(id),
///   style: FilledButton.styleFrom(backgroundColor: Colors.red),
/// )
/// ```
class PessimisticButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Future<void> Function() onPressed;
  final ButtonStyle? style;
  final bool haptic;

  const PessimisticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style,
    this.haptic = true,
  });

  @override
  State<PessimisticButton> createState() => _PessimisticButtonState();
}

class _PessimisticButtonState extends State<PessimisticButton> {
  bool _pending = false;

  Future<void> _onPress() async {
    if (_pending) return;
    if (widget.haptic) O2Haptics.tap();
    if (mounted) setState(() => _pending = true);
    try {
      await widget.onPressed();
    } catch (e) {
      AppLogger.warn('PessimisticButton', 'Operation failed: $e');
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = widget.style ??
        FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        );

    return FilledButton(
      style: effectiveStyle,
      // Disabled (`null`) while pending.
      onPressed: _pending ? null : _onPress,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: _pending
            ? const SizedBox.square(
                key: ValueKey('loading'),
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                key: const ValueKey('label'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, size: 18),
                    const SizedBox(width: 6),
                  ],
                  Text(widget.label),
                ],
              ),
      ),
    );
  }
}

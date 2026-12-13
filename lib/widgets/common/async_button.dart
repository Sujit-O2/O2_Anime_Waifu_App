/// AM14 — Async-safe button + full-screen loading overlay.
///
/// [AsyncButton] disables itself and shows a spinner while [onPressed]
/// is in flight, preventing double-tap duplicate operations. [LoadingOverlay]
/// blocks input with a modal barrier during longer work.
library;

import 'package:anime_waifu/core/theme/o2_design_system.dart';
import 'package:flutter/material.dart';

class AsyncButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final String label;
  final Color? color;

  const AsyncButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.color,
  });

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } catch (_) {
      // best-effort: failure is non-critical
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? Theme.of(context).colorScheme.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _busy ? null : _tap,
        borderRadius: O2Radii.buttonRadius,
        child: AnimatedOpacity(
          duration: O2Motion.fast,
          opacity: _busy ? 0.7 : 1.0,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: O2Dimensions.buttonHeightMd,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: O2Spacing.md,
              vertical: O2Spacing.xs,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c, c.withValues(alpha: 0.85)]),
              borderRadius: O2Radii.buttonRadius,
              boxShadow: O2Elevation.subtle(c),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_busy) ...[
                  const SizedBox(
                    width: O2Dimensions.iconSm,
                    height: O2Dimensions.iconSm,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: O2Colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: O2Spacing.xs),
                ],
                Text(
                  widget.label,
                  style: O2Typography.bodyMedium(color: O2Colors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen loading overlay shown during async work.
class LoadingOverlay extends StatelessWidget {
  final bool visible;
  final String? message;
  const LoadingOverlay({super.key, required this.visible, this.message});

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.45),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: O2Colors.cyan),
                if (message case final msg?) ...[
                  const SizedBox(height: O2Spacing.sm),
                  Text(
                    msg,
                    style: O2Typography.body(color: O2Colors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

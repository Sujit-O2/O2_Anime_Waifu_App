/// AM14 — Async-safe button + full-screen loading overlay.
///
/// [AsyncButton] disables itself and shows a spinner while [onPressed]
/// is in flight, preventing double-tap duplicate operations. [LoadingOverlay]
/// blocks input with a modal barrier during longer work.
library;

import 'package:anime_waifu/utils/app_ui_constants.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? AppPalette.cFF22D3EE;
    return GestureDetector(
      onTap: _busy ? null : _tap,
      child: Opacity(
        opacity: _busy ? 0.6 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [c, c.withValues(alpha: 0.75)]),
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: _busy
              ? const SizedBox(
                  width: 44,
                  height: 16,
                  child: Center(
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : Text(
                  widget.label,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
                const CircularProgressIndicator(color: AppPalette.cFF22D3EE),
                if (message case final msg?) ...[
                  const SizedBox(height: 12),
                  Text(
                    msg,
                    style: GoogleFonts.outfit(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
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

/// AL34 — Rate-limited buttons (double-tap / throttle guard).
///
/// [RateLimitedButton] ignores presses within [cooldown] of the previous
/// accepted press and shows a loading/disabled state while [onPressed]
/// awaits, so rapid taps can never fire duplicate purchases, duplicate
/// messages, or parallel navigations.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/core/widgets/a11y_interactive.dart';

/// Button that throttles presses and disables itself while busy (AL34).
class RateLimitedButton extends StatefulWidget {
  /// Async action. Null disables the button.
  final Future<void> Function()? onPressed;

  /// Visible label (also the screen-reader label, AL14).
  final String label;

  /// Leading icon.
  final IconData? icon;

  /// Minimum gap between accepted presses. Defaults to 800ms.
  final Duration cooldown;

  /// Whether to play a light haptic on accepted presses (gated by the
  /// global haptic preference — see `HapticGate`). Defaults to true.
  final bool haptic;

  const RateLimitedButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.cooldown = const Duration(milliseconds: 800),
    this.haptic = true,
  });

  @override
  State<RateLimitedButton> createState() => _RateLimitedButtonState();
}

class _RateLimitedButtonState extends State<RateLimitedButton> {
  DateTime _lastAccepted = DateTime.fromMillisecondsSinceEpoch(0);
  bool _busy = false;

  Future<void> _handlePress() async {
    final action = widget.onPressed;
    if (action == null || _busy) return;
    final now = DateTime.now();
    if (now.difference(_lastAccepted) < widget.cooldown) return;
    _lastAccepted = now;
    setState(() => _busy = true);
    try {
      // AL23: haptic honors the user preference via HapticGate.
      if (widget.haptic) HapticGate.run(HapticFeedback.selectionClick);
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !_busy;
    return A11yInteractive(
      onTap: enabled ? () => _handlePress() : null,
      semanticLabel: _busy ? '${widget.label}, loading' : widget.label,
      child: FilledButton.icon(
        onPressed: enabled ? () => _handlePress() : null,
        icon: _busy
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : (widget.icon == null
                  ? const SizedBox.shrink()
                  : Icon(widget.icon)),
        label: Text(widget.label),
      ),
    );
  }
}

/// Throttles synchronous callbacks (navigation, tab switches) — AL34.
///
/// ```dart
/// onTap: throttle(() => Navigator.push(...), key: 'openChat'),
/// ```
VoidCallback throttle(
  VoidCallback action, {
  String key = 'default',
  Duration cooldown = const Duration(milliseconds: 500),
}) {
  return () {
    final now = DateTime.now();
    final last = _lastRun[key];
    if (last != null && now.difference(last) < cooldown) return;
    _lastRun[key] = now;
    action();
  };
}

final Map<String, DateTime> _lastRun = <String, DateTime>{};

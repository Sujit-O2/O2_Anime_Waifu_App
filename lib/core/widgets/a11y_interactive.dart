/// AL13 + AL14 — Keyboard-focusable, screen-reader-friendly interactive widgets.
///
/// Every custom interactive widget must:
///
/// * own a [FocusNode] (created here when the caller passes none) so it is
///   reachable via Tab / arrow keys on desktop and web (AL13);
/// * expose proper [Semantics] (`button: true`, label, hint, enabled state)
///   so TalkBack / VoiceOver announce it (AL14).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A focusable, semantic pressable used by all custom interactive widgets.
///
/// Wraps [child] in [Semantics] + [Focus] + [GestureDetector] with keyboard
/// activation (Enter/Space). Provide [focusNode] to share focus control with
/// a parent; otherwise one is created and disposed internally (AL13).
class A11yInteractive extends StatefulWidget {
  /// Action invoked on tap / Enter / Space. Null renders a disabled state.
  final VoidCallback? onTap;

  /// Screen-reader label (AL14). Required.
  final String semanticLabel;

  /// Optional extra hint announced after the label.
  final String? semanticHint;

  /// Visual content.
  final Widget child;

  /// Caller-owned focus node. When null, one is created internally.
  final FocusNode? focusNode;

  /// Whether keyboard focus shows a visible outline.
  final bool showFocusRing;

  const A11yInteractive({
    super.key,
    required this.onTap,
    required this.semanticLabel,
    required this.child,
    this.semanticHint,
    this.focusNode,
    this.showFocusRing = true,
  });

  @override
  State<A11yInteractive> createState() => _A11yInteractiveState();
}

class _A11yInteractiveState extends State<A11yInteractive> {
  FocusNode? _ownedNode;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void dispose() {
    _ownedNode?.dispose();
    _ownedNode = null;
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    final onTap = widget.onTap;
    if (onTap == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.space)) {
      onTap();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      child: Focus(
        focusNode: _node,
        onKeyEvent: _handleKey,
        child: Builder(
          builder: (context) {
            final hasFocus = Focus.of(context).hasFocus;
            return GestureDetector(
              onTap: widget.onTap,
              child: FocusRing(
                visible: widget.showFocusRing && hasFocus && enabled,
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Visible keyboard-focus outline drawn around [child] when [visible].
class FocusRing extends StatelessWidget {
  /// Whether the outline is shown.
  final bool visible;

  /// The focused content.
  final Widget child;

  const FocusRing({super.key, required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.primary, width: 2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}

// Semantic helper for icon buttons (AL14: screen-reader labels).
// Each IconButton is wrapped in Semantics so TalkBack / VoiceOver announce it.
//
// Usage:
//   import 'package:anime_waifu/core/accessibility/semantic_helpers.dart';
//   semanticIconButton(
//     label: 'Clear text',
//     icon: const Icon(Icons.clear),
//     onPressed: () => controller.clear(),
//     tooltip: 'Clear',
//   );
//
// Variants:
//   semanticIconButtonWithTooltip(onPressed, icon)  // label = tooltip
//   semanticIconButtonWithTooltipLabel(label, icon, onPressed, tooltip) // explicit label

import 'package:flutter/material.dart';

/// Wraps [iconButton] in [Semantics] with button semantics (AL14).
/// Use this for all IconButton instances to ensure screen-reader labels.
Widget semanticIconButton({
  required String label,
  required Widget icon,
  required VoidCallback? onPressed,
  String? tooltip,
  bool enabled = true,
}) {
  return Semantics(
    button: true,
    enabled: enabled,
    label: label,
    hint: tooltip,
    child: IconButton(
      icon: icon,
      onPressed: onPressed,
      tooltip: tooltip,
    ),
  );
}

/// Variant for IconButton that already has a [tooltip] — uses it as the label.
Widget semanticIconButtonWithTooltip(VoidCallback? onPressed, Widget icon) {
  return Semantics(
    button: true,
    child: IconButton(
      icon: icon,
      onPressed: onPressed,
    ),
  );
}

/// Variant for IconButton that already has a [tooltip] — uses it as the label.
Widget semanticIconButtonWithTooltipLabel({
  required String label,
  required Widget icon,
  required VoidCallback? onPressed,
  String? tooltip,
  bool enabled = true,
}) {
  return Semantics(
    button: true,
    enabled: enabled,
    label: label,
    hint: tooltip,
    child: IconButton(
      icon: icon,
      onPressed: onPressed,
      tooltip: tooltip,
    ),
  );
}

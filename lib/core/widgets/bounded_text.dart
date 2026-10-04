/// AL15 — Bounded text that never overflows strict UI bounds.
///
/// [BoundedText] wraps [Text] in a [FittedBox] (scale-down only) so long
/// strings, large accessibility font scales, or narrow tiles shrink instead
/// of overflowing. Use inside chips, badges, buttons, and list tiles.
library;

import 'package:flutter/material.dart';

/// Text that scales down to fit tight bounds instead of overflowing (AL15).
class BoundedText extends StatelessWidget {
  /// The string to display.
  final String text;

  /// Text style. Defaults to the ambient `bodyMedium`.
  final TextStyle? style;

  /// Maximum lines before ellipsis. Defaults to 1.
  final int maxLines;

  /// Alignment inside the fitted box.
  final TextAlign textAlign;

  const BoundedText(
    this.text, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: textAlign == TextAlign.center
          ? Alignment.center
          : textAlign == TextAlign.end
              ? Alignment.centerRight
              : Alignment.centerLeft,
      child: Text(
        text,
        style: style ?? Theme.of(context).textTheme.bodyMedium,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
      ),
    );
  }
}

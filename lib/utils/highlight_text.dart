import 'package:flutter/material.dart';

/// Builds a [TextSpan] with matched portions highlighted in [highlightColor].
/// If [context] is provided, derives fallback text color from
/// `Theme.of(context).textTheme.bodyMedium?.color` so highlight remains
/// visible on dark themes (#149).
List<TextSpan> buildHighlightedSpans(
  String text,
  String query,
  TextStyle style,
  Color highlightColor, {
  BuildContext? context,
}) {
  if (query.trim().isEmpty) {
    return [TextSpan(text: text, style: style)];
  }

  final lowerText = text.toLowerCase();
  final lowerQuery = query.toLowerCase();
  final spans = <TextSpan>[];
  int start = 0;

  while (true) {
    final index = lowerText.indexOf(lowerQuery, start);
    if (index == -1) {
      spans.add(TextSpan(text: text.substring(start), style: style));
      break;
    }

    if (index > start) {
      spans.add(TextSpan(text: text.substring(start, index), style: style));
    }

    final fallbackColor = style.color ??
        (context != null ? Theme.of(context).textTheme.bodyMedium?.color : null) ??
        Colors.white;
    spans.add(TextSpan(
      text: text.substring(index, index + query.length),
      style: style.copyWith(
        color: fallbackColor,
        background: Paint()..color = highlightColor,
        fontWeight: FontWeight.w700,
      ),
    ));

    start = index + query.length;
  }

  return spans;
}

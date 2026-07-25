import 'package:flutter/material.dart';

/// Builds a [TextSpan] with matched portions highlighted in [highlightColor].
List<TextSpan> buildHighlightedSpans(String text, String query, TextStyle style, Color highlightColor) {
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

    spans.add(TextSpan(
      text: text.substring(index, index + query.length),
      style: style.copyWith(
        color: style.color ?? Colors.black,
        background: Paint()..color = highlightColor,
        fontWeight: FontWeight.w700,
      ),
    ));

    start = index + query.length;
  }

  return spans;
}

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_themes.dart';
import '../../models/chat_message.dart';
import '../ai_provenance_badge.dart';

/// Pure predicate: does [text] contain enough markdown syntax that running it
/// through the markdown renderer produces a *better* result than a plain
/// selectable label?
///
/// Chat messages are overwhelmingly plain prose, and a markdown build is far
/// more expensive than a `SelectableText` (inline parser + a full widget tree
/// per bubble). So this stays deliberately conservative: a single stray
/// asterisk — the single most common character in casual chat — must NOT flip a
/// message onto the markdown path, or half the bubbles would render raw `*`
/// glyphs differently from the rest.
bool looksLikeMarkdown(String text) {
  if (text.isEmpty) return false;

  // Fenced code blocks are unambiguous — always markdown.
  if (text.contains('```')) return true;

  // `**bold**` needs a closing pair on the same logical block; a lone "*" or a
  // trailing emphasis marker is just chat punctuation.
  if (RegExp(r'\*\*[^*\n]+\*\*').hasMatch(text)) return true;

  // Headings: "# " at the start of a line.
  if (RegExp(r'(?:^|\n)#{1,6}\s+\S').hasMatch(text)) return true;

  // Bulleted and numbered list markers at the start of a line.
  if (RegExp(r'(?:^|\n)\s*(?:[-*+]\s+\S|\d+[.)]\s+\S)').hasMatch(text)) {
    return true;
  }

  // Links: inline [label](url) or a bare http(s) URL. Bare URLs are rendered
  // as anchors by the markdown renderer.
  if (RegExp(r'\[[^\]\n]*\]\(\s*[^)\s]+\s*\)').hasMatch(text)) return true;
  if (RegExp(r'https?:\/\/\S+').hasMatch(text)) return true;

  // Inline code: `code` (but not ``` already handled above).
  if (RegExp(r'`[^`\n]+`').hasMatch(text)) return true;

  return false;
}

/// L14 — markdown body for AI chat bubbles.
///
/// Wraps [Markdown] with a `MarkdownStyleSheet` derived from the active theme
/// tokens so rendered replies inherit the bubble design (same body font/colour,
/// primary-coloured links, monospace code chips on a muted rounded panel)
/// instead of the stock markdown defaults.
///
/// Selection: `flutter_markdown` renders each block as a `SelectableText.rich`
/// when `selectable` is true (it does *not* wrap a `SelectionArea`), so the
/// caller must not wrap this widget in one either — nested selection hosts fight
/// over the same selection. Text selection therefore behaves exactly as it does
/// for the plain `SelectableText` path.
class MarkdownMessageBody extends StatelessWidget {
  final String data;
  final double fontSize;
  final Color textColor;
  final bool selectable;

  /// Provenance of [data], used for the AI-generated badge (P13).
  ///
  /// Defaults to [MessageSource.aiGenerated] because this widget only ever
  /// renders model output — the chat bubble and the AI chef both feed it
  /// generated text. Callers that know the text came from the in-character
  /// companion pass [MessageSource.companion] to suppress the badge; callers
  /// that know it is a non-character utility answer pass
  /// [MessageSource.aiGenerated] (or a `modelLabel`) to make it explicit.
  final MessageSource? source;

  /// Optional provider/model name shown on the badge when genuinely known.
  final String? modelLabel;

  const MarkdownMessageBody({
    super.key,
    required this.data,
    required this.fontSize,
    required this.textColor,
    this.selectable = true,
    this.source,
    this.modelLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;

    final baseStyle = GoogleFonts.outfit(
      color: textColor,
      fontSize: fontSize,
    ).copyWith(height: 1.34);
    final codeStyle = GoogleFonts.jetBrainsMono(
      color: textColor,
      fontSize: (fontSize - 1).clamp(10.0, 24.0),
    ).copyWith(height: 1.5);

    final sheet = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: baseStyle,
      pPadding: EdgeInsets.zero,
      // Inline `code` chips.
      code: codeStyle.copyWith(
        backgroundColor: tokens.panelMuted.withValues(alpha: 0.85),
      ),
      a: baseStyle.copyWith(
        color: theme.colorScheme.primary,
        decoration: TextDecoration.underline,
        decorationColor: theme.colorScheme.primary.withValues(alpha: 0.6),
      ),
      h1: baseStyle.copyWith(
        fontSize: fontSize + 4,
        fontWeight: FontWeight.w700,
      ),
      h2: baseStyle.copyWith(
        fontSize: fontSize + 2.5,
        fontWeight: FontWeight.w700,
      ),
      h3: baseStyle.copyWith(
        fontSize: fontSize + 1.5,
        fontWeight: FontWeight.w700,
      ),
      h4: baseStyle.copyWith(fontWeight: FontWeight.w700),
      h5: baseStyle.copyWith(fontWeight: FontWeight.w700),
      h6: baseStyle.copyWith(fontWeight: FontWeight.w700),
      em: baseStyle.copyWith(fontStyle: FontStyle.italic),
      strong: baseStyle.copyWith(fontWeight: FontWeight.w700),
      del: baseStyle.copyWith(decoration: TextDecoration.lineThrough),
      blockquote: baseStyle.copyWith(color: textColor.withValues(alpha: 0.8)),
      blockquotePadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      blockquoteDecoration: BoxDecoration(
        color: tokens.panelMuted.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: theme.colorScheme.primary, width: 3),
        ),
      ),
      listBullet: baseStyle,
      // Fenced blocks: monospace on a rounded muted panel.
      codeblockPadding: const EdgeInsets.all(10),
      codeblockDecoration: BoxDecoration(
        color: tokens.panelMuted.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.outline),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.outline, width: 1)),
      ),
      tableBorder: TableBorder.all(color: tokens.outline),
      tableHead: baseStyle.copyWith(fontWeight: FontWeight.w700),
      tableBody: baseStyle,
      blockSpacing: 6,
      listIndent: 20,
    );

    final markdown = Markdown(
      data: data,
      // `shrinkWrap` because the host is a bubble `Column`, not a scroll view —
      // the default non-shrinking viewport would throw inside an unbounded axis.
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      selectable: selectable,
      styleSheet: sheet,
    );

    final effectiveSource = source ?? MessageSource.aiGenerated;
    if (AiProvenanceBadge.labelFor(effectiveSource) == null) return markdown;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AiProvenanceBadge(source: effectiveSource, modelLabel: modelLabel),
        markdown,
      ],
    );
  }
}

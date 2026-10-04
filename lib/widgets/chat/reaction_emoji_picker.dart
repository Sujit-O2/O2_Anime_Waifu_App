import 'package:flutter/material.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';

/// L17 — overflow-safe reaction picker.
///
/// Was a `Row(mainAxisSize: min)` of ten 48pt `IconButton`s: ~480pt of fixed
/// width inside a bottom sheet that is itself inset by 12pt, so it overflowed on
/// any phone narrower than ~500pt and broke outright at 2x text scale (where the
/// buttons grow past 48pt). It is now a shrink-wrapped grid whose column count is
/// derived from the *actual* available width and the active text scaler, so it
/// cannot overflow — a large text scale just yields fewer, larger columns inside
/// a bounded, scrollable box. Every button carries a semantic label and a
/// selection haptic.
class ReactionEmojiPicker extends StatelessWidget {
  final Function(String) onSelected;
  final VoidCallback onClose;

  const ReactionEmojiPicker({
    super.key,
    required this.onSelected,
    required this.onClose,
  });

  static const List<String> emojis = [
    '❤️', '😘', '😂', '😢', '😠', '👍', '🎉', '✨', '💧', '🔥', //
  ];

  /// Spoken names so a screen reader announces "React with Heart" instead of
  /// raw glyph soup. Index-aligned with [emojis].
  static const List<String> _emojiLabels = [
    'Heart', 'Kiss', 'Joy', 'Sad', 'Angry', 'Thumbs up', //
    'Celebrate', 'Sparkle', 'Tears', 'Fire', //
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.appTokens;
    final media = MediaQuery.of(context);
    final accent = theme.primaryColor;

    const sheetInset = 24.0; // 12pt each side, matches showModalBottomSheet
    const horizontalPadding = 16.0;
    const closeButtonExtent = 48.0;
    const closeButtonGap = 8.0;
    const cellExtent = 48.0;

    // Width actually available for the grid, divided by the *text-scaled* cell
    // extent, so a 2x text scale produces fewer columns instead of overflow.
    final available = media.size.width -
        sheetInset -
        (horizontalPadding * 2) -
        closeButtonExtent -
        closeButtonGap;
    final columns =
        (available / (cellExtent * media.textScaler.scale(1.0))).floor().clamp(
              2,
              emojis.length,
            );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.39)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Close',
            onPressed: () {
              O2Haptics.light(); // L19: opening/dismissing gets feedback.
              onClose();
            },
          ),
          const SizedBox(width: closeButtonGap),
          Expanded(
            // `Expanded` (not a bare Column child) so the grid can never be
            // handed an unbounded width by an over-eager parent; the height cap
            // keeps the sheet from growing past ~5 rows on tall emoji sets.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 232),
              child: GridView.count(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.zero,
                crossAxisCount: columns,
                children: [
                  for (int i = 0; i < emojis.length; i++)
                    _EmojiButton(
                      emoji: emojis[i],
                      label: _emojiLabels[i],
                      accent: accent,
                      muted: tokens.textMuted,
                      onSelected: onSelected,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmojiButton extends StatelessWidget {
  final String emoji;
  final String label;
  final Color accent;
  final Color muted;
  final Function(String) onSelected;

  const _EmojiButton({
    required this.emoji,
    required this.label,
    required this.accent,
    required this.muted,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'React with $label',
      child: IconButton(
        icon: Text(emoji, style: const TextStyle(fontSize: 20)),
        tooltip: label,
        splashRadius: 20,
        onPressed: () {
          // L19: a reaction is a selection → selectionClick, not lightImpact.
          O2Haptics.tap();
          onSelected(emoji);
        },
        style: IconButton.styleFrom(
          foregroundColor: muted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: accent.withValues(alpha: 0.12)),
          ),
        ),
      ),
    );
  }
}

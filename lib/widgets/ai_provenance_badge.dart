import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/models/chat_message.dart';

/// Short, unobtrusive provenance label for AI output (P13 / SAFETY-001).
///
/// Only [MessageSource.aiGenerated] is labelled by default: that is the content
/// a user could plausibly mistake for their own words or for a human's.
/// [MessageSource.user] is self-evidently the user, [MessageSource.companion]
/// is the in-character reply they are talking to, and [MessageSource.system] is
/// an engine notice — labelling those would be noise on every bubble.
///
/// Pass [alwaysLabel] when a surface must also mark companion replies (for
/// example an exported or shared transcript), and [modelLabel] when the model /
/// provider is genuinely known so the badge can say so instead of a vague
/// "AI-generated".
class AiProvenanceBadge extends StatelessWidget {
  const AiProvenanceBadge({
    super.key,
    required this.source,
    this.modelLabel,
    this.alwaysLabel = false,
    this.compact = true,
  });

  final MessageSource source;

  /// Optional "provider/model" string shown after the generic label.
  final String? modelLabel;

  /// Also label sources that are otherwise silent ([MessageSource.companion]).
  final bool alwaysLabel;

  /// Tighter padding/type size for use inside a chat bubble.
  final bool compact;

  /// Short label for [source], or `null` when no badge is warranted.
  ///
  /// Exposed so tests and callers can assert on the wording without pumping a
  /// widget.
  static String? labelFor(MessageSource source, {bool alwaysLabel = false}) {
    switch (source) {
      case MessageSource.aiGenerated:
        return 'AI-generated';
      case MessageSource.companion:
        return alwaysLabel ? 'AI companion reply' : null;
      case MessageSource.user:
      case MessageSource.system:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = labelFor(source, alwaysLabel: alwaysLabel);
    if (label == null) return const SizedBox.shrink();
    final tint = theme.colorScheme.primary;
    final model = modelLabel?.trim();
    final spoken = model == null || model.isEmpty
        ? '$label content'
        : '$label content from $model';
    return Semantics(
      label: spoken,
      container: true,
      child: ExcludeSemantics(
        child: Container(
          margin: EdgeInsets.only(bottom: compact ? 4 : 6),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 10,
            vertical: compact ? 2 : 4,
          ),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: tint.withValues(alpha: 0.30)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: compact ? 9 : 12,
                color: tint.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  model == null || model.isEmpty ? label : '$label · $model',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: tint.withValues(alpha: 0.85),
                    fontSize: compact ? 9 : 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
/// "AI-generated". Pass [reason] (AI-019) when the *why* behind a suggestion
/// is known — the badge then adds a trailing info affordance announcing and
/// explaining "Why this was suggested"; old constructors without [reason]
/// keep rendering exactly as before.
class AiProvenanceBadge extends StatelessWidget {
  const AiProvenanceBadge({
    super.key,
    required this.source,
    this.modelLabel,
    this.alwaysLabel = false,
    this.compact = true,
    this.reason,
  });

  final MessageSource source;

  /// Optional "provider/model" string shown after the generic label.
  final String? modelLabel;

  /// Also label sources that are otherwise silent ([MessageSource.companion]).
  final bool alwaysLabel;

  /// Tighter padding/type size for use inside a chat bubble.
  final bool compact;

  /// AI-019 — deterministic "why this was suggested" text. When present and
  /// non-empty (and the badge is visible at all), a trailing info affordance
  /// is appended that exposes the reason via tooltip and, for assistive
  /// tech, via the Semantics label "Why this was suggested".
  final String? reason;

  static const String reasonSemanticsLabel = 'Why this was suggested';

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
    final why = reason?.trim();
    final showWhy = why != null && why.isNotEmpty;

    // The label pill keeps its own merged Semantics node (named exactly as
    // before), while the optional why-affordance is a *sibling* Semantics
    // node — nesting it inside the container would merge it into the
    // "AI-generated content" label and hide it from assistive queries.
    return Container(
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
          Semantics(
            label: spoken,
            container: true,
            child: ExcludeSemantics(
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
                      model == null || model.isEmpty
                          ? label
                          : '$label · $model',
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
          if (showWhy)
            Semantics(
              label: reasonSemanticsLabel,
              button: true,
              child: Tooltip(
                message: why,
                triggerMode: TooltipTriggerMode.tap,
                child: Padding(
                  padding: EdgeInsets.only(left: compact ? 4 : 6),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: compact ? 10 : 13,
                    color: tint.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

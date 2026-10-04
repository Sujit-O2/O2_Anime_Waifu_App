import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Which boundary of competence a surface needs stated (P13 / SAFETY-009).
enum AiDisclaimerKind {
  /// Mental-health shaped surfaces (therapist, emotional AI, mood screens).
  mentalHealth,

  /// General advice surfaces (life advice, coaching, relationship help).
  generalAdvice,

  /// Money-shaped surfaces (investment companion, budget coach).
  financial,
}

/// Persistent "this is not a professional" notice for AI advice surfaces.
///
/// The app's system prompt actively forbids the companion from admitting it is
/// an AI, which makes an in-conversation disclosure useless — the model will
/// never volunteer one. So the boundary has to be stated by the *app*, next to
/// the advice, on every surface that touches mental health or life decisions.
///
/// Copy is deliberately short, non-alarmist and one-directional: say what the
/// companion is not, and say who to go to for the decisions that matter. It does
/// not claim the companion is useless, and it does not diagnose.
class AiDisclaimerBanner extends StatelessWidget {
  const AiDisclaimerBanner({
    super.key,
    this.kind = AiDisclaimerKind.generalAdvice,
    this.dense = false,
    this.margin = EdgeInsets.zero,
  });

  final AiDisclaimerKind kind;

  /// Tighter padding/type for use inside a card or a list tile.
  final bool dense;

  final EdgeInsetsGeometry margin;

  /// One-sentence boundary statement.
  static String shortCopy(AiDisclaimerKind kind) {
    switch (kind) {
      case AiDisclaimerKind.mentalHealth:
        return 'Your companion is an AI, not a licensed therapist or doctor.';
      case AiDisclaimerKind.generalAdvice:
        return 'Your companion is an AI, not a licensed adviser.';
      case AiDisclaimerKind.financial:
        return 'Your companion is an AI, not a financial adviser.';
    }
  }

  /// The escalation path — who a human should go to instead.
  static String detailCopy(AiDisclaimerKind kind) {
    switch (kind) {
      case AiDisclaimerKind.mentalHealth:
        return 'For a crisis, or any medical or mental-health decision, please '
            'talk to a qualified professional or your local emergency number. '
            'Nothing here is a diagnosis.';
      case AiDisclaimerKind.generalAdvice:
        return 'Treat this as one perspective, not a verdict. Check medical, '
            'legal and financial decisions with a qualified human first.';
      case AiDisclaimerKind.financial:
        return 'Nothing here is financial advice or a recommendation to buy '
            'or sell. Check anything you might act on with a licensed adviser '
            'before committing money.';
    }
  }

  /// Full text as spoken by a screen reader.
  static String semanticsLabel(AiDisclaimerKind kind) =>
      '${shortCopy(kind)} ${detailCopy(kind)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = theme.colorScheme.primary;
    return Semantics(
      label: semanticsLabel(kind),
      container: true,
      child: ExcludeSemantics(
        child: Container(
          margin: margin,
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 10 : 12,
            vertical: dense ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tint.withValues(alpha: 0.22)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: dense ? 14 : 16,
                color: tint.withValues(alpha: 0.85),
              ),
              SizedBox(width: dense ? 8 : 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shortCopy(kind),
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.82,
                        ),
                        fontSize: dense ? 11 : 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detailCopy(kind),
                      style: GoogleFonts.outfit(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.55,
                        ),
                        fontSize: dense ? 10 : 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

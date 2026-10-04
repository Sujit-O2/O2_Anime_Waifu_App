/// AL6 — Animation-library decision record.
///
/// `flutter_animate` is NOT a dependency of this project (checked
/// 2026-10-04: absent from `pubspec.yaml`), and adding it would grow the
/// APK for zero behavioral gain: every chained animation in the app is
/// already served by owned [AnimationController]s (see
/// `OwnedAnimationMixin`, AL33) plus declarative transitions
/// (`FadeSlideTransition`, `AnimatedBackground`).
///
/// Decision: SKIP adding `flutter_animate`. Revisit only if a new screen
/// needs a >4-step chained sequence, in which case add the dep and migrate
/// that screen alone. This file is the executable marker of that decision:
/// [AnimateDecision.rationale] is referenced by the enhancement tracker.
library;

/// Decision record for AL6 (flutter_animate): intentionally skipped.
abstract final class AnimateDecision {
  /// Why `flutter_animate` was not adopted (AL6).
  static const String rationale =
      'flutter_animate skipped: existing AnimationController + '
      'OwnedAnimationMixin cover all chained animations without new deps.';

  /// Revisit threshold: adopt only for >4-step chained sequences.
  static const int revisitThresholdSteps = 4;
}

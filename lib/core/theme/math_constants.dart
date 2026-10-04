/// AL29 — Documented math / physics constants for animations.
///
/// Every non-obvious numeric constant used by particle systems, orbs, and
/// transitions lives here with its derivation, so future editors know why
/// `0.35 + 0.25 * …` flickers instead of guessing.
library;

/// Documented animation math constants (AL29).
abstract final class AnimMath {
  /// Full circle in radians (2π ≈ 6.2832).
  ///
  /// Random headings are drawn from `[0, tau)` so particle velocity covers
  /// every direction uniformly: `theta = rng.nextDouble() * AnimMath.tau`.
  static const double tau = 6.283185307179586;

  /// Half circle in radians (π). A `[0, pi)` range covers each axis once;
  /// used for wobble phases where direction sign is applied separately.
  static const double pi = 3.141592653589793;

  /// Golden-ratio conjugate (≈ 0.618) for hue stepping.
  ///
  /// Successive hues spaced by `360° / φ` never cluster, so procedurally
  /// generated particle colors stay visually distinct without a palette.
  static const double goldenConjugate = 0.618033988749895;

  /// Frame budget for 60fps particle updates (16ms).
  ///
  /// The particle loop skips integration when the elapsed time since the
  /// last frame exceeds [_frameBudgetMs] × 2, trading smoothness for a
  /// stable frame rate on low-end devices.
  static const int frameBudgetMs = 16;

  /// Interaction throttle for pointer-driven particles (33ms ≈ 30fps).
  ///
  /// Pointer updates faster than this are coalesced; humans cannot perceive
  /// finer interaction granularity and each update costs a full rebuild.
  static const int interactionThrottleMs = 33;

  /// Flicker depth for ember particles (`0.35 + 0.25 * wave`).
  ///
  /// Keeps brightness in `[0.35, 0.60]` so embers pulse visibly but never
  /// fully extinguish or clip to white.
  static const double emberFlickerBase = 0.35;

  /// Flicker amplitude paired with [emberFlickerBase].
  static const double emberFlickerAmplitude = 0.25;

  /// Twinkle floor for star particles (`0.2 + 0.6 * wave`).
  ///
  /// Range `[0.2, 0.8]`: stars dim to a faint glow at minimum and stay
  /// below full opacity at maximum for a soft cinematic field.
  static const double starTwinkleBase = 0.2;

  /// Twinkle amplitude paired with [starTwinkleBase].
  static const double starTwinkleAmplitude = 0.6;

  /// Colon blink floor for the launcher clock (`0.35 + 0.65 * value`).
  ///
  /// The colon never drops below 35% opacity so the time stays legible
  /// mid-blink for low-vision users.
  static const double colonBlinkFloor = 0.35;

  /// Colon blink swing paired with [colonBlinkFloor].
  static const double colonBlinkSwing = 0.65;
}

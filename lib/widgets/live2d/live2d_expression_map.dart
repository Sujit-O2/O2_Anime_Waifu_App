/// Deterministic expression indices for the bundled Lisette Live2D model
/// (`assets/models/lisette/`).
///
/// `Lisette.model3.json` registers expressions in two blocks:
///
///  * **0–15** — the original rig expressions (mouth-free, default 1s fade),
///    used whenever the companion is *not* speaking so idle motions keep
///    animating the mouth.
///  * **16–81** — generated lip-sync composites `ls_{mood}_{level}`
///    (6 moods × 11 mouth levels, `ParamMouthOpenY` Overwrite blend, 40ms
///    fade) applied while TTS speech is active.
///
/// Only one expression is visible at a time, so the composites bundle the
/// mood parameters together with the mouth level; stale parameters revert to
/// motion-driven values on their own once the active expression stops
/// referencing them.
library;

import 'package:anime_waifu/models/companion/companion_state.dart';

/// Mood set that has generated lip-sync composites.
///
/// Order is part of the on-disk layout: composite index = base + mood.index
/// * [kLive2DMouthLevels] + level.
enum Live2DMood { neutral, happy, excited, sad, angry, focused }

/// Original (mouth-free) expression index per mood, matching the first 16
/// entries of `Lisette.model3.json`.
const Map<Live2DMood, int> kLive2DMoodExpressionIndex = {
  Live2DMood.neutral: 0, // neutral
  Live2DMood.happy: 12, // shy
  Live2DMood.excited: 14, // tongue_out
  Live2DMood.sad: 10, // sad
  Live2DMood.angry: 1, // angry_face_expression
  Live2DMood.focused: 11, // sans_eye_glow
};

/// First index of the generated `ls_{mood}_{level}` composites.
const int kLive2DSpeechExpressionBase = 16;

/// Mouth quantization levels (0.0 … 1.0 inclusive, step 0.1).
const int kLive2DMouthLevels = 11;

/// Composite expression index for [mood] at mouth [level] (0-based, clamped).
int live2DSpeechExpressionIndex(Live2DMood mood, int level) =>
    kLive2DSpeechExpressionBase +
    mood.index * kLive2DMouthLevels +
    level.clamp(0, kLive2DMouthLevels - 1);

/// Quantizes `AvatarLipSyncService.mouthOpen` (0..1) to a mouth level index.
int live2DMouthLevel(double mouthOpen) =>
    (mouthOpen.clamp(0.0, 1.0) * (kLive2DMouthLevels - 1)).round();

/// Maps the autonomous companion's affect/mode pair onto a [Live2DMood].
Live2DMood live2DMoodFromCompanion(CompanionAffect affect, CompanionMode mode) {
  switch (affect) {
    case CompanionAffect.happy:
      return Live2DMood.happy;
    case CompanionAffect.excited:
      return Live2DMood.excited;
    case CompanionAffect.surprised:
      // Lisette has no dedicated surprised face; the cheek-blush reads best.
      return Live2DMood.happy;
    case CompanionAffect.sad:
      return Live2DMood.sad;
    case CompanionAffect.sleepy:
    case CompanionAffect.relaxed:
    case CompanionAffect.focused:
      return Live2DMood.focused;
    case CompanionAffect.neutral:
      switch (mode) {
        case CompanionMode.idle:
          return Live2DMood.neutral;
        case CompanionMode.planning:
        case CompanionMode.paused:
          return Live2DMood.focused;
        case CompanionMode.executing:
          return Live2DMood.happy;
        case CompanionMode.awaitingApproval:
          return Live2DMood.excited;
        case CompanionMode.error:
          return Live2DMood.angry;
      }
  }
}

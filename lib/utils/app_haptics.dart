
// TODO(#296) Consolidate duplicate AppHaptics vs O2Haptics — consider
// merging into single O2Haptics (lib/utils/o2_haptics.dart) which is
// kIsWeb-aware and has richer patterns (warning, celebration, notification).
// This file re-exports O2Haptics for migration; prefer importing
// 'package:anime_waifu/utils/o2_haptics.dart' directly.
export 'package:anime_waifu/utils/o2_haptics.dart' show O2Haptics;

// #262: the duplicate AppHaptics class below was removed — O2Haptics
// (lib/utils/o2_haptics.dart) is now the single implementation. This file
// only re-exports it for backward-compat.

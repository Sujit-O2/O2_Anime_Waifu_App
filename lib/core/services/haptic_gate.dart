import 'package:anime_waifu/utils/app_logger.dart';
/// AL23 — Global haptic gate: every haptic honors the user preference.
///
/// [HapticGate.enabled] mirrors `SettingsProvider.hapticFeedbackEnabled`
/// (kept as a process-global so services without a [BuildContext] —
///
/// background handlers, repositories — can consult it without a Provider
/// lookup). [SettingsProvider.toggleHapticFeedback] writes through here;
/// [O2Haptics] and [HapticFeedbackService] read from here.
library;

/// Process-global haptic preference mirror (AL23).
///
/// Defaults to enabled; synced from prefs at boot by `SettingsProvider`.
abstract final class HapticGate {
  static bool _enabled = true;

  /// Whether haptics may fire. Set from the persisted preference.
  static bool get enabled => _enabled;

  /// Syncs the gate from the persisted preference value.
  static void sync(bool enabled) {
    _enabled = enabled;
  }

  /// Runs [effect] only when haptics are enabled (AL23).
  static void run(void Function() effect) {
    if (!_enabled) return;
    try {
      effect();
    } catch (_, st) {
      // Haptics are best-effort; never crash callers.
    }
  }
}

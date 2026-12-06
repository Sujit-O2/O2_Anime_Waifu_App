// Pure-Dart detection state machine for the `all_companions.onnx` wake-word
// model (LiveKit 3-stage pipeline). The service feeds it the ACTIVE
// companion's per-class score only.
//
// Training spec (recommended settings):
//   - Detection threshold: 0.47  (direct wake probability for the active class)
//   - Confirmation: 3 consecutive detections above threshold
//   - Audio window: 1.0 s sliding, 0.5 s step
//
// A high [fastPassThreshold] fires immediately on a single very confident
// detection, so a clear "Zerotwo" doesn't wait out the 3-frame quorum, while
// the 3-consecutive rule still kills noise bursts that hover near the gate.

class WakeConfirmationEngine {
  WakeConfirmationEngine({
    required this.threshold,
    this.fastPassThreshold = 0.96,
    this.consecutiveNeeded = 3,
    this.cooldown,
  });

  /// Minimum softmax probability to count a frame toward confirmation.
  final double threshold;

  /// A single frame at or above this fires instantly (fast path).
  final double fastPassThreshold;

  /// How many consecutive `threshold`-crossing frames are required otherwise.
  final int consecutiveNeeded;

  /// Minimum time between two real triggers (anti-retrigger).
  final Duration? cooldown;

  int _streak = 0;
  DateTime? _lastFireAt;
  int fireCount = 0;
  String lastReason = 'idle';

  bool get inCooldown =>
      cooldown != null &&
      _lastFireAt != null &&
      DateTime.now().difference(_lastFireAt!) < cooldown!;

  /// Feed one inference probability. Returns `true` if this frame fired.
  bool process(double wakeProb) {
    if (inCooldown) {
      lastReason = 'cooldown';
      return false;
    }
    if (wakeProb >= fastPassThreshold) {
      lastReason = 'fastpass';
      _streak = 0;
      _fire();
      return true;
    }
    if (wakeProb >= threshold) {
      _streak++;
      lastReason = 'confirm $_streak/$consecutiveNeeded';
      if (_streak >= consecutiveNeeded) {
        _streak = 0;
        _fire();
        return true;
      }
      return false;
    }
    _streak = 0;
    lastReason = 'below';
    return false;
  }

  void _fire() {
    _lastFireAt = DateTime.now();
    fireCount++;
  }

  /// Abort any in-progress confirmation streak (e.g. after an external fire).
  void reset() {
    _streak = 0;
    lastReason = _lastFireAt == null ? 'idle' : 'armed';
  }
}

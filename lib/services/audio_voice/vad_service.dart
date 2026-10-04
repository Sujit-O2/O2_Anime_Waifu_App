// ignore_for_file: lines_longer_than_80_chars
/// AE2 — Voice Activity Detection (VAD) threshold service.
///
/// ## Purpose
/// Running the 3-stage ONNX wake-word pipeline (mel → embed → classify) on
/// every audio chunk burns CPU and battery even when the room is silent.
/// [VadService] adds a configurable RMS energy gate:
///
/// * While the microphone is quiet the classifier is skipped entirely.
/// * Hysteresis ([silenceWindowsToSleep] / [voiceWindowsToWake]) prevents
///   rapid toggling when the user speaks just below threshold.
///
/// ## Integration with WakeWordService
/// ```dart
/// final _vad = VadService();
///
/// // In _onAudioChunk:
/// _vad.feedWindow(ringBuffer.rms());
/// if (!_vad.shouldInfer) return; // skip ONNX pipeline
/// ```
///
/// ## Standalone amplitude check
/// Use [isVoiceActive] when you only have a list of raw amplitudes (e.g. from
/// the microphone plugin's amplitude stream) rather than a pre-computed RMS:
/// ```dart
/// if (_vad.isVoiceActive(amplitudes)) startListening();
/// ```
library;

import 'dart:math' as math;

// ─────────────────────────────────────────────────────────────────────────────
// VadState
// ─────────────────────────────────────────────────────────────────────────────

/// Internal hysteresis state of [VadService].
enum VadState {
  /// Engine is actively inferring (or just started).
  active,

  /// Engine is suspended: consecutive silent windows exceeded
  /// [VadService.silenceWindowsToSleep].
  suspended,
}

// ─────────────────────────────────────────────────────────────────────────────
// VadService
// ─────────────────────────────────────────────────────────────────────────────

/// Voice Activity Detection gate for the on-device wake-word engine.
///
/// Call [feedWindow] with the RMS energy of the latest audio window on every
/// audio chunk.  Read [shouldInfer] to decide whether to run inference.
///
/// All public setters clamp their arguments to sane ranges so a bad value
/// from SharedPreferences can never silence the engine entirely.
class VadService {
  /// Creates a [VadService].
  ///
  /// Parameters:
  /// * [silenceThresholdRms]   — RMS below which a window is "silent".
  ///                             Default 0.004 (empirically good for 16 kHz
  ///                             16-bit PCM in a quiet room).
  /// * [sensitivityMultiplier] — Scales the threshold.  >1 = stricter (needs
  ///                             louder audio to count as voiced), <1 = more
  ///                             permissive.  Persisted via [PrefsKeys].
  /// * [silenceWindowsToSleep] — Consecutive silent windows before inference
  ///                             is suspended.  Default 12 (≈ 12 × 800 ms =
  ///                             9.6 s, so a brief pause does not suspend).
  /// * [voiceWindowsToWake]    — Consecutive voiced windows required to
  ///                             resume inference after suspension.  Default 2
  ///                             (≈ 2 × 800 ms = 1.6 s).
  /// * [enabled]               — Whether the gate is active at all.
  VadService({
    double silenceThresholdRms = _kDefaultThreshold,
    double sensitivityMultiplier = 1.0,
    int silenceWindowsToSleep = _kDefaultSilenceWindows,
    int voiceWindowsToWake = _kDefaultVoiceWindows,
    bool enabled = true,
  })  : _baseThreshold = silenceThresholdRms.clamp(
            _kMinThreshold, _kMaxThreshold),
        _sensitivity = sensitivityMultiplier.clamp(
            _kMinSensitivity, _kMaxSensitivity),
        _silenceWindowsToSleep = silenceWindowsToSleep.clamp(1, 120),
        _voiceWindowsToWake = voiceWindowsToWake.clamp(1, 30),
        _enabled = enabled;

  // ── Defaults ─────────────────────────────────────────────────────────────

  static const double _kDefaultThreshold    = 0.004;
  static const double _kMinThreshold        = 0.0001;
  static const double _kMaxThreshold        = 0.5;
  static const double _kMinSensitivity      = 0.1;
  static const double _kMaxSensitivity      = 10.0;
  static const int    _kDefaultSilenceWindows = 12;
  static const int    _kDefaultVoiceWindows   = 2;

  // ── Configuration ─────────────────────────────────────────────────────────

  double _baseThreshold;
  double _sensitivity;
  int    _silenceWindowsToSleep;
  int    _voiceWindowsToWake;
  bool   _enabled;

  /// Base RMS threshold before sensitivity scaling.
  double get baseThreshold => _baseThreshold;
  set baseThreshold(double v) {
    _baseThreshold = v.clamp(_kMinThreshold, _kMaxThreshold);
  }

  /// Sensitivity multiplier (AE3).
  ///
  /// A value of 1.0 (default) uses the base threshold unchanged.
  /// Increase to make the gate stricter; decrease to make it more lenient.
  ///
  /// Exposed to the settings UI via [PrefsKeys.wakeVadSensitivity].
  double get sensitivityMultiplier => _sensitivity;
  set sensitivityMultiplier(double v) {
    _sensitivity = v.clamp(_kMinSensitivity, _kMaxSensitivity);
  }

  /// Effective RMS threshold after sensitivity scaling.
  ///
  /// A window whose RMS is below this value is considered silent.
  double get effectiveThreshold => _baseThreshold * _sensitivity;

  /// Number of consecutive silent windows before inference is suspended.
  int get silenceWindowsToSleep => _silenceWindowsToSleep;
  set silenceWindowsToSleep(int v) {
    _silenceWindowsToSleep = v.clamp(1, 120);
  }

  /// Number of consecutive voiced windows required to resume after suspension.
  int get voiceWindowsToWake => _voiceWindowsToWake;
  set voiceWindowsToWake(int v) {
    _voiceWindowsToWake = v.clamp(1, 30);
  }

  /// Whether the VAD gate is active.
  ///
  /// When `false`, [shouldInfer] always returns `true` and [feedWindow] is a
  /// no-op (the engine always runs regardless of audio energy).
  bool get enabled => _enabled;
  set enabled(bool v) {
    _enabled = v;
    if (!v) _resetHysteresis();
  }

  // ── State ─────────────────────────────────────────────────────────────────

  VadState _state = VadState.active;
  int _silentWindows  = 0;
  int _voicedWindows  = 0;

  /// Current VAD hysteresis state.
  VadState get state => _state;

  /// Whether the engine should run inference on the current window.
  ///
  /// Returns `true` when:
  /// * [enabled] is `false`, **or**
  /// * The VAD state is [VadState.active].
  bool get shouldInfer => !_enabled || _state == VadState.active;

  /// Whether inference is currently suspended due to silence.
  bool get isSuspended => _state == VadState.suspended;

  /// Number of times the engine has been suspended for silence.
  int suspendCount = 0;

  // ── Core API ──────────────────────────────────────────────────────────────

  /// Feeds the RMS energy of one audio window into the state machine.
  ///
  /// After this call, read [shouldInfer] to decide whether to run ONNX
  /// inference.  Returns `true` if the window was voiced.
  ///
  /// [windowRms] should come from [AudioCircularBuffer.rms()] rather than
  /// being recomputed, to avoid a second pass over the audio data.
  bool feedWindow(double windowRms) {
    if (!_enabled) return true;

    final voiced = windowRms >= effectiveThreshold;

    if (voiced) {
      _voicedWindows++;
      _silentWindows = 0;

      if (_state == VadState.suspended &&
          _voicedWindows >= _voiceWindowsToWake) {
        _state = VadState.active;
        _voicedWindows = 0;
      }
    } else {
      _silentWindows++;
      _voicedWindows = 0;

      if (_state == VadState.active &&
          _silentWindows >= _silenceWindowsToSleep) {
        _state = VadState.suspended;
        suspendCount++;
      }
    }

    return voiced;
  }

  /// Convenience method: returns `true` when the RMS of [amplitudes] exceeds
  /// [effectiveThreshold].
  ///
  /// Does **not** advance the state machine — use [feedWindow] for that.
  /// Intended for lightweight one-shot checks (e.g. in speech-plugin
  /// amplitude callbacks) where you do not maintain a ring buffer.
  ///
  /// [amplitudes] is a list of normalised PCM samples in the range [-1, 1]
  /// (as produced by `flutter_sound` or similar plugins).
  bool isVoiceActive(List<double> amplitudes) {
    if (amplitudes.isEmpty) return false;
    final rms = _rmsOf(amplitudes);
    return rms >= effectiveThreshold;
  }

  /// Resets the state machine to [VadState.active] without changing config.
  ///
  /// Call this whenever the audio pipeline is restarted (e.g. after
  /// [WakeWordService.stop] + [WakeWordService.start]) so pre-silence
  /// embedding history cannot contribute to the next detection.
  void reset() => _resetHysteresis();

  // ── Private helpers ────────────────────────────────────────────────────────

  void _resetHysteresis() {
    _state = VadState.active;
    _silentWindows = 0;
    _voicedWindows = 0;
  }

  /// Computes RMS from a raw amplitude list without a [Float32List] allocation.
  static double _rmsOf(List<double> amplitudes) {
    var sum = 0.0;
    for (final v in amplitudes) {
      sum += v * v;
    }
    return math.sqrt(sum / amplitudes.length);
  }
}

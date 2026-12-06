import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/wake/wake_confirmation_engine.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ══════════════════════════════════════════════════════════════════════════════
// WakeWordService — all_companions.onnx  (LiveKit 3-stage pipeline)
//
// Model spec (from ONNX inspection):
//   Stage 1 — melspectrogram.onnx
//     INPUT  : 'input'      float32, shape [batch, N_audio_samples]
//     OUTPUT : 'output'     float32, shape [batch, 1, n_frames, 32]
//              (32 mel-bins, ~80 ms frame / 10 ms hop at 16 kHz)
//
//   Stage 2 — embedding_model.onnx
//     INPUT  : 'input_1'   float32, shape [batch, 76, 32, 1]
//     OUTPUT : 'conv2d_19' float32, shape [batch, 1, 1, 96]
//
//   Stage 3 — all_companions.onnx  (multi-companion classifier, replaces the
//             old single-class zerotwo.onnx)
//     INPUT  : 'embeddings' float32, shape [batch, 16, 96]
//     OUTPUT : 'score'      float32, shape [batch, 4]   (per-class probability
//              0-1; class order = ONNX metadata `class_names` / [_labels]:
//              [zero_two, rem, celty, mikasa])
//     Only the ACTIVE profile's class score feeds the confirmation engine,
//     so saying another companion's name does not wake the selected one.
//
// Audio timing @ 16 kHz:
//   • 1 mel frame  = 10 ms  (hop = 160 samples)
//   • 1 embedding  covers 76 frames = 760 ms  (stride = 8 frames = 80 ms step)
//   • Classifier window = 16 embeddings = 1.28 s
//   • Each incoming chunk triggers one new embedding -> classifier runs when ring full
//
// Detection thresholds:
//   • Default  : 0.80  (high-confidence — real wake utterances score ~0.99)
//   • Strict mode  : 0.88  (near-zero false positives)
//   • Fast-pass    : 0.92  (single very-confident frame fires immediately)
//   • Confirmation : 2 consecutive frames >= threshold  (2 x 80 ms = 160 ms)
//   • Score range  : 0.0 (definitely not) → 1.0 (certain wake word)
// ══════════════════════════════════════════════════════════════════════════════

typedef WakeWordCallback = void Function(int keywordIndex);

/// Composite disposable for the wake-word service's async resources (AE4).
///
/// Owns every [StreamSubscription] and [Timer] the service allocates so
/// teardown is atomic. Inline `sub?.cancel()` calls scattered across
/// `start`/`stop`/`dispose` are how a restart race leaves a second live audio
/// subscription feeding `_onAudioChunk` (doubling inference rate). With
/// [disposeAll] the whole set is cancelled in one await, and adding to an
/// already-disposed registry cancels immediately instead of resurrecting it.
class WakeDisposableRegistry {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final List<Timer> _timers = [];
  bool _disposed = false;

  /// Whether [disposeAll] has run.
  bool get isDisposed => _disposed;

  /// Live subscription count (diagnostics).
  int get subscriptionCount => _subscriptions.length;

  /// Live timer count (diagnostics).
  int get timerCount => _timers.length;

  /// Tracks [subscription], cancelling it immediately if already disposed.
  void addSubscription(StreamSubscription<dynamic> subscription) {
    if (_disposed) {
      // Late-arriving subscription from a callback that raced teardown.
      unawaited(subscription.cancel());
      return;
    }
    _subscriptions.add(subscription);
  }

  /// Tracks [timer], cancelling it immediately if already disposed.
  void addTimer(Timer timer) {
    if (_disposed) {
      timer.cancel();
      return;
    }
    _timers.add(timer);
  }

  /// Replaces the tracked timer, cancelling the previous one.
  ///
  /// Used for the restart debounce so a re-entrant `start()` cannot leave two
  /// restart timers armed.
  void replaceTimer(Timer timer) {
    cancelTimers();
    addTimer(timer);
  }

  /// Cancels every tracked timer without touching subscriptions.
  void cancelTimers() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }

  /// Cancels every tracked subscription and timer, awaiting the cancellations.
  ///
  /// Safe to call more than once.
  Future<void> disposeAll() async {
    if (_disposed) return;
    _disposed = true;
    cancelTimers();
    final subs = List<StreamSubscription<dynamic>>.from(_subscriptions);
    _subscriptions.clear();
    for (final s in subs) {
      try {
        await s.cancel();
      } on Object catch (e, st) {
        AppLogger.error('WakeWord', 'subscription cancel failed', e, st);
      }
    }
  }
}

/// Fixed-capacity circular buffer for mono `Float32` audio (AE1).
/// ~1600-sample chunks. A sliding window (`Float32List` + `setRange` on every
/// chunk) rewrites up to 12800 floats per chunk — roughly 8x the incoming data
/// volume, all of it on the platform thread.
///
/// [FloatRingBuffer] writes each incoming sample exactly once into a rotating
/// slot and advances a read cursor, so ingestion is O(chunk). The
/// chronological view is materialised only by [snapshot], which the pipeline
/// calls at most once per inference (not per chunk).
///
/// Not thread-safe by design: audio ingestion and inference are both serialised
/// on the platform isolate via [_inferenceInFlight].
class FloatRingBuffer {
  FloatRingBuffer(this.capacity)
    : assert(capacity > 0, 'capacity must be positive'),
      _buffer = Float32List(capacity);

  /// Maximum number of samples retained.
  final int capacity;

  final Float32List _buffer;

  /// Next slot to write.
  int _writeIndex = 0;

  /// Samples currently held, saturating at [capacity].
  int _filled = 0;

  /// Samples currently held.
  int get filled => _filled;

  /// Whether the buffer has reached [capacity].
  bool get isFull => _filled >= capacity;

  /// Samples still needed before the buffer is full.
  int get remaining => capacity - _filled;

  /// Appends [samples], overwriting the oldest data once full.
  void write(Float32List samples) {
    if (samples.isEmpty) return;

    if (samples.length >= capacity) {
      // The incoming chunk alone fills the buffer: keep only its tail.
      _buffer.setRange(0, capacity, samples, samples.length - capacity);
      _writeIndex = 0;
      _filled = capacity;
      return;
    }

    final firstRun = capacity - _writeIndex;
    if (firstRun >= samples.length) {
      _buffer.setRange(_writeIndex, _writeIndex + samples.length, samples);
    } else {
      // Wrap: split across the end and the start of the buffer.
      _buffer.setRange(_writeIndex, capacity, samples);
      _buffer.setRange(0, samples.length - firstRun, samples, firstRun);
    }

    _writeIndex = (_writeIndex + samples.length) % capacity;
    _filled = math.min(_filled + samples.length, capacity);
  }

  /// Drops all buffered audio.
  void clear() {
    _buffer.fillRange(0, capacity, 0.0);
    _writeIndex = 0;
    _filled = 0;
  }

  /// Oldest-to-newest copy of the retained samples (O(filled)).
  ///
  /// Only the last [capacity] samples can ever be returned; when fewer are
  /// buffered the result is shorter than [capacity].
  Float32List snapshot() {
    final n = _filled;
    final out = Float32List(n);
    if (n == 0) return out;
    if (n < capacity) {
      // Not yet wrapped: the retained samples sit at the front.
      out.setRange(0, n, _buffer);
      return out;
    }
    // Wrapped: the oldest samples start at the write pointer and run to the
    // end, then the newest occupy the front of the buffer.
    final tail = capacity - _writeIndex;
    out.setRange(0, tail, _buffer, _writeIndex);
    out.setRange(tail, capacity, _buffer, 0);
    return out;
  }

  /// Root-mean-square of the retained samples without allocating (AE2).
  double rms() {
    final n = _filled;
    if (n == 0) return 0.0;
    var sum = 0.0;
    if (n < capacity) {
      for (var i = 0; i < n; i++) {
        final v = _buffer[i];
        sum += v * v;
      }
    } else {
      for (var i = _writeIndex; i < capacity; i++) {
        final v = _buffer[i];
        sum += v * v;
      }
      for (var i = 0; i < _writeIndex; i++) {
        final v = _buffer[i];
        sum += v * v;
      }
    }
    return math.sqrt(sum / n);
  }
}

class WakeWordService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  static WakeWordService? _instance;
  factory WakeWordService() => _instance ??= WakeWordService._();
  WakeWordService._();

  // ── Model assets ─────────────────────────────────────────────────────────
  static const String _melAsset = 'assets/wakeword/melspectrogram.onnx';
  static const String _embedAsset = 'assets/wakeword/embedding_model.onnx';
  static const String _clsAsset = 'assets/wakeword/all_companions.onnx';

  // ── ONNX sessions ─────────────────────────────────────────────────────────
  final OnnxRuntime _ort = OnnxRuntime();
  OrtSession? _melSession;
  OrtSession? _embedSession;
  OrtSession? _clsSession;

  // ── Audio channel (native Android AudioRecord @16 kHz) ─────────────────────
  static const EventChannel _audioChannel = EventChannel(
    'com.example.anime_waifu/wake_audio',
  );

  /// Owns every [StreamSubscription] and [Timer] the service allocates (AE4).
  ///
  /// Previously each resource was cancelled inline, which is exactly how a
  /// restart race leaves a second live subscription feeding `_onAudioChunk`
  /// (double-rate inference). [WakeDisposableRegistry] makes the set atomic:
  /// [disposeAll] cancels everything, and adding an already-disposed registry is
  /// a no-op so a late callback cannot resurrect it.
  final WakeDisposableRegistry _disposables = WakeDisposableRegistry();

  /// Kept for the audio subscription so [stop] can await its cancellation
  /// before the registry is torn down.
  StreamSubscription<dynamic>? _audioSub;

  // ── Detection broadcast stream ─────────────────────────────────────────────
  final StreamController<String> _detectionController =
      StreamController<String>.broadcast();

  /// Emits the detected keyword label (e.g. 'rem') on each wake event.
  Stream<String> get onDetected => _detectionController.stream;

  // ── State ─────────────────────────────────────────────────────────────────
  bool _running = false;
  bool _initialized = false;
  bool _initializing = false;
  bool _inferenceInFlight = false;

  /// FEAT-VOX-004: optional battery-adaptive power manager. When attached,
  /// the classifier is gated by [WakePowerManager.shouldInfer] so low
  /// battery / screen-off can throttle inference (duty cycling).
  dynamic _powerManager;

  /// Attaches a [WakePowerManager]-compatible object exposing
  /// `bool shouldInfer(int chunkIndex)`. Passing null detaches.
  void attachPowerManager(dynamic manager) => _powerManager = manager;

  /// Chunk counter consumed by the power manager's rate limiter.
  int _powerChunkIndex = 0;
  WakeWordCallback? _onDetected;

  // ── Audio window ─────────────────────────────────────────────────────────
  static const int _sampleRate = 16000;

  // We feed the mel model a 12800-sample (800 ms) context so it produces >= 80
  // frames. 76 of those are consumed per embed invocation.
  static const int _melWindowSamples = 12800; // 80 mel frames @ 10 ms/frame

  /// Fixed-capacity circular buffer backing the mel window (AE1).
  ///
  /// Audio arrives as ~100 ms chunks (1600 samples) and the mel window is
  /// 12800 samples. A naive sliding window re-copies the whole buffer on every
  /// chunk (`setRange` of 12800 floats, ~8x more writes than the incoming
  /// data). [FloatRingBuffer] instead writes each sample exactly once and
  /// tracks a read cursor, so per-chunk allocation and copying is O(chunk)
  /// rather than O(window).
  final FloatRingBuffer _audioRing = FloatRingBuffer(_melWindowSamples);

  int _samplesInWindow = 0;

  // ── Voice activity detection (AE2) ───────────────────────────────────────

  /// RMS below this counts as silence; the classifier is skipped entirely.
  static const double _vadSilenceRms = 0.010;

  /// Consecutive silent windows before the engine is put to sleep.
  static const int _vadSilenceWindowsToSleep = 12; // ~12 x 800 ms

  /// Consecutive voiced windows required before inference is re-armed.
  static const int _vadVoiceWindowsToWake = 2;

  int _silentWindows = 0;
  int _voicedWindows = 0;
  bool _vadSuspended = false;

  /// Number of times the classifier was suspended for silence (AE2 metric).
  int vadSuspendCount = 0;

  /// True while the engine is skipping inference because the mic is silent.
  bool get isVadSuspended => _vadSuspended;

  /// Sensitivity multiplier applied to [\_vadSilenceRms] (AE3).
  ///
  /// >1 makes the gate stricter (needs louder speech to resume), <1 more
  /// permissive. Persisted by the settings screen so users can trade battery
  /// against missed wake words.
  double _sensitivity = 1.0;

  double get vadSensitivity => _sensitivity;

  /// Sets the wake-word sensitivity (AE3). Clamped to a sane 0.25..4.0 range so
  /// a bad value can never silence the engine entirely or disable the gate.
  set vadSensitivity(double value) {
    _sensitivity = value.clamp(0.25, 4.0);
  }

  /// Restores the persisted VAD sensitivity (AE3).
  ///
  /// Called once at init so the setting survives a restart. Fail-open to 1.0
  /// when prefs are unavailable (e.g. before `PrefsCache.ensureInitialized`).
  void loadPersistedSensitivity({double fallback = 1.0}) {
    try {
      final raw = PrefsCache.instance.getDouble(PrefsKeys.wakeVadSensitivity);
      _sensitivity = (raw ?? fallback).clamp(0.25, 4.0);
      _vadEnabled =
          PrefsCache.instance.getBool(PrefsKeys.wakeVadEnabled) ?? true;
    } on Object catch (e, st) {
      _sensitivity = fallback.clamp(0.25, 4.0);
      _vadEnabled = true;
      AppLogger.warn('WakeWord', 'could not load VAD prefs: $e');
      AppLogger.error('WakeWord', 'could not load VAD prefs', e, st);
    }
  }

  /// Persists the current VAD sensitivity + enabled flag (AE3).
  Future<void> persistSensitivity() async {
    try {
      await PrefsCache.instance.setDouble(
        PrefsKeys.wakeVadSensitivity,
        _sensitivity,
      );
      await PrefsCache.instance.setBool(PrefsKeys.wakeVadEnabled, _vadEnabled);
    } on Object catch (e, st) {
      AppLogger.warn('WakeWord', 'could not persist VAD prefs: $e');
      AppLogger.error('WakeWord', 'could not persist VAD prefs', e, st);
    }
  }

  /// Whether the VAD silence gate is active (AE2/AE3).
  bool _vadEnabled = true;

  bool get vadEnabled => _vadEnabled;

  /// Enables/disables the silence gate and persists the choice (AE2/AE3).
  Future<void> setVadEnabled(bool value) async {
    _vadEnabled = value;
    if (!value) _vadSuspended = false;
    await persistSensitivity();
  }

  /// Sets and persists the sensitivity in one call (AE3).
  Future<void> setSensitivityAndPersist(double value) async {
    vadSensitivity = value;
    await persistSensitivity();
  }

  /// Current silence threshold in RMS units, after sensitivity scaling.
  double get vadThreshold => _vadSilenceRms * _sensitivity;

  /// Feeds one chunk into the ring and reports whether it was voiced.
  ///
  /// Returns true when the chunk contained energy above the VAD threshold.
  /// The ring is updated regardless so the mel window stays continuous when
  /// the engine resumes.
  bool _pushChunk(Float32List samples) {
    _audioRing.write(samples);
    if (_samplesInWindow + samples.length <= _melWindowSamples) {
      _samplesInWindow += samples.length;
    } else {
      _samplesInWindow = _melWindowSamples;
    }
    return _vadEnergyAboveThreshold();
  }

  bool _vadEnergyAboveThreshold() {
    if (_audioRing.filled < _melWindowSamples) return true;
    final rms = _computeRms(_audioRing.snapshot());
    return rms >= vadThreshold;
  }

  /// Advances the VAD state machine and reports whether inference should run.
  ///
  /// Hysteresis ([_vadSilenceWindowsToSleep] vs [_vadVoiceWindowsToWake])
  /// prevents rapid toggling when the user is speaking at a quiet volume.
  bool _vadShouldInfer() {
    if (!_vadEnabled) {
      _vadSuspended = false;
      _silentWindows = 0;
      _voicedWindows = 0;
      return true;
    }
    final voiced = _vadEnergyAboveThreshold();
    if (voiced) {
      _voicedWindows++;
      _silentWindows = 0;
      if (_vadSuspended && _voicedWindows >= _vadVoiceWindowsToWake) {
        _vadSuspended = false;
        _voicedWindows = 0;
        _embeddingCount = 0;
        _embeddingHead = 0;
        _embeddingRing.fillRange(0, _embeddingRing.length, 0.0);
        _log('VAD resumed (speech detected)');
      }
      return !_vadSuspended;
    }

    _silentWindows++;
    _voicedWindows = 0;
    if (!_vadSuspended && _silentWindows >= _vadSilenceWindowsToSleep) {
      _vadSuspended = true;
      vadSuspendCount++;
      // Reset the embedding history so pre-silence audio cannot contribute to
      // the next classification.
      _embeddingCount = 0;
      _embeddingHead = 0;
      _embeddingRing.fillRange(0, _embeddingRing.length, 0.0);
      _engine.reset();
      _log('VAD suspended (silence) — skipping classifier to save battery');
    }
    return false;
  }

  // ── Embedding ring buffer (16 x 96) ──────────────────────────────────────
  static const int _embeddingWindowSize = 16;
  static const int _embeddingDim = 96;
  final Float32List _embeddingRing = Float32List(
    _embeddingWindowSize * _embeddingDim,
  );
  int _embeddingCount = 0; // 0 -> 16; stays 16 once full
  int _embeddingHead = 0; // write pointer

  // ── Energy gate ────────────────────────────────────────────────────────────
  double _energyFloor = 0.012;

  // ── Recent audio buffer (2 s STT hand-off window) ─────────────────────────
  static const int _recentAudioCapacity = _sampleRate * 2;
  final Float32List _recentAudioRing = Float32List(_recentAudioCapacity);
  int _recentAudioWriteIndex = 0;
  int _recentAudioCount = 0;

  // ── Detection thresholds + confirmation engine ────────────────────────────
  // Real wake utterances score ~0.99 on their companion's class head.
  // 0.86 = high-confidence default — filters environmental noise and false wakes.
  // Raise to 0.90 via setStrictMode(true) for strict zero-false-positive filtering.
  double _detectionThreshold = 0.86;
  double _fastPassThreshold = 0.96;
  int _consecutiveNeeded = 3;
  Duration _cooldown = const Duration(seconds: 5);
  late WakeConfirmationEngine _engine = _buildEngine();

  WakeConfirmationEngine _buildEngine() => WakeConfirmationEngine(
    threshold: _detectionThreshold,
    fastPassThreshold: _fastPassThreshold,
    consecutiveNeeded: _consecutiveNeeded,
    cooldown: _cooldown,
  );

  // ── Compat API ────────────────────────────────────────────────────────────
  /// Wake-word class order of `all_companions.onnx` (output index -> label).
  ///
  /// MUST match the model's `class_names` ONNX metadata and
  /// `WaifuProfiles.all` order: [zero_two, rem, celty, mikasa]. Reordering
  /// this list silently breaks every profile's wake word.
  static const List<String> _labels = ['zero_two', 'rem', 'celty', 'mikasa'];
  List<String> get loadedKeywords => _labels;
  bool get isRunning => _running;
  bool get isStrictMode => _isStrictMode;
  void configure({String? accessKeyOverride}) {}
  void testTriggerByIndex(int i) {
    final label = (i >= 0 && i < _labels.length) ? _labels[i] : 'zero_two';
    if (!_detectionController.isClosed) _detectionController.add(label);
    _onDetected?.call(i);
  }

  // ── Active profile (all_companions class selection) ───────────────────────
  String? _activeProfileIdOverride;
  int _lastActiveKeywordIndex = -1;

  /// Maps any persona/profile id (legacy names included) to its
  /// `all_companions.onnx` output index; unknown ids fall back to zero_two.
  static int keywordIndexForProfileId(String? profileId) {
    final idx = _labels.indexOf(WaifuProfiles.normalize(profileId));
    return idx >= 0 ? idx : 0;
  }

  /// Explicitly pins the wake-word class (profile switch / tests). A null or
  /// empty id clears the pin and tracking resumes from
  /// [WaifuProfiles.currentId] on every inference.
  void setActiveProfileId(String? profileId) {
    _activeProfileIdOverride = (profileId == null || profileId.trim().isEmpty)
        ? null
        : profileId.trim();
    _lastActiveKeywordIndex = -1;
    _engine.reset();
  }

  /// Output index of the currently selected companion's wake word.
  int get activeKeywordIndex {
    try {
      return keywordIndexForProfileId(
        _activeProfileIdOverride ?? WaifuProfiles.currentId(),
      );
    } on Object catch (_) {
      return 0;
    }
  }

  /// Label of the currently selected companion's wake word.
  String get activeKeywordLabel => _labels[activeKeywordIndex];

  Float32List getRecentAudio() {
    final result = Float32List(_recentAudioCount);
    if (_recentAudioCount == 0) return result;
    final start =
        (_recentAudioWriteIndex - _recentAudioCount) % _recentAudioCapacity;
    for (int i = 0; i < _recentAudioCount; i++) {
      result[i] = _recentAudioRing[(start + i) % _recentAudioCapacity];
    }
    return result;
  }

  static bool enableDebugLogging = kDebugMode;
  bool _isStrictMode = false;

  // ── Strict / Relaxed mode ──────────────────────────────────────────────────
  void setStrictMode(bool strict) {
    _isStrictMode = strict;
    if (strict) {
      _detectionThreshold = 0.90; // near-zero false wakes
      _fastPassThreshold = 0.98;
      _consecutiveNeeded = 3;
      _cooldown = const Duration(seconds: 6);
      _energyFloor = 0.016;
    } else {
      _detectionThreshold = 0.86; // default — real wake utterances score ~0.99
      _fastPassThreshold = 0.96;
      _consecutiveNeeded = 3;
      _cooldown = const Duration(seconds: 5);
      _energyFloor = 0.012;
    }
    _engine = _buildEngine();
    _log(
      'Thresholds -> ${strict ? 'STRICT' : 'RELAXED'} '
      '(thr=$_detectionThreshold fp=$_fastPassThreshold '
      'consec=$_consecutiveNeeded cooldown=${_cooldown.inSeconds}s '
      'energy=$_energyFloor)',
    );
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// AC2: callback-based permission denial instead of hard rethrow.
  ///
  /// [onPermissionDenied] is invoked when a [PlatformException] with a
  /// permission-related code is thrown during ONNX session creation.  This
  /// lets callers display a rational dialog rather than crashing. If no
  /// callback is provided the exception is still swallowed and the service
  /// stays uninitialised (UI must check [isRunning]).
  Future<void> init(
    WakeWordCallback onDetected, {
    bool startImmediately = true,

    /// AC2: optional callback invoked when microphone / storage permission is
    /// denied at the platform level.  Receives the [PlatformException] that
    /// triggered the denial.
    void Function(PlatformException e)? onPermissionDenied,
  }) async {
    _onDetected = onDetected;
    if (_initializing || _initialized) {
      _log(
        'init: SKIP (initializing=$_initializing initialized=$_initialized)',
      );
      return;
    }
    _initializing = true;
    try {
      _melSession = await _ort.createSessionFromAsset(_melAsset);
      _log('melspectrogram.onnx loaded OK');
      _embedSession = await _ort.createSessionFromAsset(_embedAsset);
      _log('embedding_model.onnx loaded OK');
      _clsSession = await _ort.createSessionFromAsset(_clsAsset);
      _log(
        'all_companions.onnx loaded OK  (threshold=$_detectionThreshold '
        'keywords=$_labels active=$activeKeywordLabel)',
      );
      _initialized = true;
    } on PlatformException catch (e, st) {
      _initialized = false;
      _log('init FAILED PlatformException: $e');
      AppLogger.error('WakeWord', 'init FAILED PlatformException', e, st);
      // AC2: detect permission codes and route to callback instead of throw.
      final isPermission =
          e.code == 'permission_denied' ||
          e.code == 'PERMISSION_DENIED' ||
          (e.message?.toLowerCase().contains('permission') ?? false) ||
          (e.message?.toLowerCase().contains('record_audio') ?? false);
      if (isPermission && onPermissionDenied != null) {
        onPermissionDenied(e);
        // Do not rethrow — service stays uninitialised; caller handles it.
      } else {
        rethrow;
      }
    } on FormatException catch (e, st) {
      _initialized = false;
      _log('init FAILED FormatException: $e');
      AppLogger.error('WakeWord', 'init FAILED FormatException', e, st);
      rethrow;
    } catch (e, st) {
      _initialized = false;
      _log('init FAILED: $e');
      AppLogger.error('WakeWord', 'init FAILED', e, st);
      rethrow;
    } finally {
      _initializing = false;
    }
    // AE5: ambient noise auto-calibration — runs once per device, before start.
    if (_initialized) await _runAutoCalibration();
    if (startImmediately && _initialized) await start();
  }

  // ── AE5: Auto-Calibration ─────────────────────────────────────────────────

  /// Measures the ambient noise floor once and persists it so [_energyFloor]
  /// is tuned to the user's real environment instead of a fixed 0.004 default.
  ///
  /// Skipped on every subsequent launch once [PrefsKeys.wakeCalibrationDone]
  /// is `true`.  If the audio channel is unavailable the method fails silently
  /// — the service continues with the hardcoded default.
  Future<void> _runAutoCalibration() async {
    try {
      final alreadyDone =
          PrefsCache.getBool(PrefsKeys.wakeCalibrationDone) ?? false;
      if (alreadyDone) {
        // Restore previously measured floor so the engine benefits across
        // launches even if calibration is skipped.
        final saved = PrefsCache.getDouble(PrefsKeys.wakeNoiseFloorRms);
        if (saved != null && saved > 0.0) {
          _energyFloor = saved;
          _log(
            'AE5 calibration: restored noise floor = '
            '${saved.toStringAsFixed(5)}',
          );
        }
        return;
      }

      _log('AE5 calibration: sampling ambient noise for 2 s…');

      // Collect raw audio from the EventChannel for exactly 2 s.
      final collectedSamples = <double>[];
      final completer = Completer<void>();

      StreamSubscription<dynamic>? sub;
      Timer? timeout;

      timeout = Timer(const Duration(seconds: 2), () {
        sub?.cancel();
        if (!completer.isCompleted) completer.complete();
      });

      sub = _audioChannel.receiveBroadcastStream().listen(
        (dynamic data) {
          try {
            if (data is Uint8List) {
              final bd = data.buffer.asByteData(
                data.offsetInBytes,
                data.lengthInBytes,
              );
              final n = data.lengthInBytes ~/ 2;
              for (int i = 0; i < n; i++) {
                collectedSamples.add(
                  bd.getInt16(i * 2, Endian.little) / 32768.0,
                );
              }
            } else if (data is List) {
              for (final v in data) {
                collectedSamples.add(
                  ((v as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
                );
              }
            }
          } on Object catch (e, st) {
            AppLogger.error('WakeWord', 'AE5 calibration sample error', e, st);
          }
        },
        onError: (dynamic e) {
          if (!completer.isCompleted) completer.completeError(e as Object);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );

      await completer.future;
      timeout.cancel();
      await sub.cancel();

      if (collectedSamples.isEmpty) {
        _log('AE5 calibration: no samples collected — keeping default floor');
        return;
      }

      // Compute RMS of all collected samples.
      double sumSq = 0.0;
      for (final s in collectedSamples) {
        sumSq += s * s;
      }
      final noiseFloor = math.sqrt(sumSq / collectedSamples.length);

      // Apply a safety margin: use 1.8× the measured noise floor so ambient noise doesn't trigger wake word
      final calibratedFloor = (noiseFloor * 1.8).clamp(0.010, 0.035);

      _energyFloor = calibratedFloor;
      _log(
        'AE5 calibration: rms=${noiseFloor.toStringAsFixed(5)} '
        'floor=${calibratedFloor.toStringAsFixed(5)} '
        'samples=${collectedSamples.length}',
      );

      await PrefsCache.setDouble(PrefsKeys.wakeNoiseFloorRms, calibratedFloor);
      await PrefsCache.setBool(PrefsKeys.wakeCalibrationDone, true);
    } on Object catch (e, st) {
      AppLogger.warn('WakeWord', 'AE5 calibration failed: $e');
      AppLogger.error('WakeWord', 'AE5 calibration failed', e, st);
      // Non-fatal: the engine continues with the existing _energyFloor default.
    }
  }

  Future<void> start() async {
    if (_initializing || _running) {
      _log('start: SKIP (initializing=$_initializing running=$_running)');
      return;
    }
    if (!_initialized ||
        _melSession == null ||
        _embedSession == null ||
        _clsSession == null) {
      _log('start: sessions not ready - reinitialising...');
      final onDet = _onDetected;
      if (onDet != null) await init(onDet);
      return;
    }
    _audioRing.clear();
    _samplesInWindow = 0;
    _embeddingRing.fillRange(0, _embeddingRing.length, 0.0);
    _embeddingCount = 0;
    _embeddingHead = 0;
    _inferenceInFlight = false;
    _vadSuspended = false;
    _silentWindows = 0;
    _voicedWindows = 0;
    _engine.reset();
    _recentAudioWriteIndex = 0;
    _recentAudioCount = 0;
    _disposables.cancelTimers();

    final sub = _audioChannel.receiveBroadcastStream().listen(
      _onAudioChunk,
      onError: (dynamic e) {
        _log('Audio error: $e');
        _running = false;
        _scheduleRestart();
      },
      onDone: () {
        _log('Audio stream ended unexpectedly');
        _running = false;
        _scheduleRestart();
      },
    );
    _audioSub = sub;
    // AE4: the subscription is owned by the registry so a concurrent
    // stop()/dispose() tears it down atomically with the timers.
    _disposables.addSubscription(sub);
    _running = true;
    _log(
      'STARTED - listening for "$activeKeywordLabel" (active profile) '
      '(thr=$_detectionThreshold consec=$_consecutiveNeeded)',
    );
  }

  Future<void> stop() async {
    if (!_running && _audioSub == null) return;
    _running = false;
    _disposables.cancelTimers();
    final sub = _audioSub;
    _audioSub = null;
    await sub?.cancel();
    _engine.reset();
    _inferenceInFlight = false;
    _audioRing.clear();
    _samplesInWindow = 0;
    _vadSuspended = false;
    _silentWindows = 0;
    _voicedWindows = 0;
    _log('STOPPED');
  }

  Future<void> dispose() async {
    await stop();
    // AE4: cancel every tracked subscription/timer in one pass so no late
    // audio callback can re-arm the engine after teardown.
    await _disposables.disposeAll();
    for (final s in [_melSession, _embedSession, _clsSession]) {
      try {
        await s?.close();
      } catch (e, st) {
        if (kDebugMode)
          AppLogger.debug('Auto', '[WakeWord] session close failed: $e');
        AppLogger.error('WakeWord', 'session close failed', e, st);
      }
    }
    _melSession = null;
    _embedSession = null;
    _clsSession = null;
    _initialized = false;
    _onDetected = null;
    _instance = null;
    try {
      await _detectionController.close();
    } catch (e, st) {
      AppLogger.error('WakeWord', 'detection controller close failed', e, st);
    }
  }

  // ── Private: audio ingestion ───────────────────────────────────────────────

  void _scheduleRestart() {
    // AE4: replaceTimer cancels any previously armed restart timer, so a
    // re-entrant start() cannot leave two timers racing to restart the engine.
    _disposables.replaceTimer(
      Timer(const Duration(seconds: 2), () {
        if (!_running && _initialized && _onDetected != null) {
          _log('Auto-restarting...');
          unawaited(
            start().catchError((Object e, StackTrace st) {
              _log('Restart failed: $e');
              AppLogger.error('WakeWord', 'Restart failed', e, st);
            }),
          );
        }
      }),
    );
  }

  void _onAudioChunk(dynamic data) {
    if (!_running ||
        _melSession == null ||
        _embedSession == null ||
        _clsSession == null)
      return;
    try {
      final Float32List samples;
      if (data is Uint8List) {
        final bd = data.buffer.asByteData(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        final n = data.lengthInBytes ~/ 2;
        samples = Float32List(n);
        for (int i = 0; i < n; i++) {
          samples[i] = bd.getInt16(i * 2, Endian.little) / 32768.0;
        }
      } else if (data is List) {
        samples = Float32List(data.length);
        for (int i = 0; i < data.length; i++) {
          samples[i] = ((data[i] as num?)?.toDouble() ?? 0.0)
              .clamp(-1.0, 1.0)
              .toDouble();
        }
      } else {
        return;
      }
      if (samples.isEmpty) return;

      _appendRecentAudio(samples);

      // Append into the fixed-capacity ring (AE1: O(chunk), no window slide)
      // and let the VAD state machine decide whether inference is worth it
      // (AE2: skip the 3-stage ONNX pipeline while the room is silent).
      _pushChunk(samples);

      if (_samplesInWindow < _melWindowSamples) return;

      final rms = _audioRing.rms();
      if (enableDebugLogging) {
        _logV(
          'rms=${rms.toStringAsFixed(5)} embCount=$_embeddingCount '
          'vadSuspended=$_vadSuspended',
        );
      }

      // Energy floor: near-digital-silence never reaches the classifier.
      if (rms < _energyFloor) {
        _engine.reset();
        return;
      }

      // VAD hysteresis gate (AE2).
      if (!_vadShouldInfer()) return;

      // FEAT-VOX-004: battery-adaptive duty cycling (optional).
      if (_powerManager != null) {
        _powerChunkIndex++;
        if (!_powerManager.shouldInfer(_powerChunkIndex)) return;
      }

      if (_inferenceInFlight) return;
      _inferenceInFlight = true;
      final copy = _audioRing.snapshot();
      // #247: don't swallow inference errors — a crash inside the
      // fire-and-forget future would otherwise pass silently.
      unawaited(
        _processAsync(copy, rms).catchError((Object e, StackTrace st) {
          _log('processAsync error: $e');
          AppLogger.error('WakeWord', 'processAsync error', e, st);
        }),
      );
    } on FormatException catch (e, st) {
      _log('onAudioChunk FormatException: $e');
      AppLogger.error('WakeWord', 'onAudioChunk FormatException', e, st);
    } on PlatformException catch (e, st) {
      _log('onAudioChunk PlatformException: $e');
      AppLogger.error('WakeWord', 'onAudioChunk PlatformException', e, st);
    } catch (e, st) {
      _log('onAudioChunk error: $e');
      AppLogger.error('WakeWord', 'onAudioChunk error', e, st);
    }
  }

  void _appendRecentAudio(Float32List samples) {
    final incoming = samples.length;
    if (incoming >= _recentAudioCapacity) {
      _recentAudioRing.setRange(
        0,
        _recentAudioCapacity,
        samples,
        incoming - _recentAudioCapacity,
      );
      _recentAudioWriteIndex = 0;
      _recentAudioCount = _recentAudioCapacity;
      return;
    }
    final firstPart = math.min(
      incoming,
      _recentAudioCapacity - _recentAudioWriteIndex,
    );
    _recentAudioRing.setRange(
      _recentAudioWriteIndex,
      _recentAudioWriteIndex + firstPart,
      samples,
    );
    final remaining = incoming - firstPart;
    if (remaining > 0) {
      _recentAudioRing.setRange(0, remaining, samples, firstPart);
    }
    _recentAudioWriteIndex =
        (_recentAudioWriteIndex + incoming) % _recentAudioCapacity;
    _recentAudioCount = math.min(
      _recentAudioCapacity,
      _recentAudioCount + incoming,
    );
  }

  double _computeRms(Float32List audio) {
    double sum = 0;
    for (int i = 0; i < audio.length; i++) sum += audio[i] * audio[i];
    return math.sqrt(sum / audio.length);
  }

  // ── 3-Stage Inference Pipeline ─────────────────────────────────────────────

  Future<void> _processAsync(Float32List audio, double rms) async {
    try {
      if (!_running) return;

      // Stage 1: audio -> mel frames
      final melFlat = await _runMelStage(audio);
      if (melFlat == null) return;

      // Stage 2: mel frames -> 96-dim embedding
      final embedding = await _runEmbedStage(melFlat);
      if (embedding == null) return;

      _pushEmbedding(embedding);

      // Stage 3: 16 embeddings -> score  (only once ring is full)
      if (_embeddingCount < _embeddingWindowSize) return;

      final scores = await _runClassifierStage();
      if (scores == null) return;

      // Active-profile-only: feed the confirmation engine just the selected
      // companion's class score. Other companions' scores are logged for
      // diagnosis but never fire a wake for the current profile.
      final activeIndex = activeKeywordIndex;
      if (activeIndex != _lastActiveKeywordIndex) {
        // Profile switched mid-streak: prior frames scored a different
        // class head, so they must not count toward this confirmation.
        _lastActiveKeywordIndex = activeIndex;
        _engine.reset();
      }
      final score = scores[activeIndex];

      if (enableDebugLogging) {
        _logV(
          'scores=${scores.map((s) => s.toStringAsFixed(3)).join(',')} '
          'active=${_labels[activeIndex]} score=${score.toStringAsFixed(4)} '
          'thr=$_detectionThreshold eng=${_engine.lastReason}',
        );
      }

      _processConfirmation(score, activeIndex);
    } catch (e, st) {
      _log('Process error: $e\n$st');
      AppLogger.error('WakeWord', 'Process error', e, st);
    } finally {
      _inferenceInFlight = false;
    }
  }

  /// Stage 1 - melspectrogram.onnx
  /// Input  : [1, N]             -> raw audio
  /// Output : [1, 1, frames, 32] -> mel frames (flattened)
  Future<Float32List?> _runMelStage(Float32List audio) async {
    OrtValue? input;
    try {
      final melSession = _melSession;
      if (melSession == null) return null;
      input = await OrtValue.fromList(audio, [1, audio.length]);
      final outputs = await melSession.run({'input': input});
      final out = outputs['output'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) {
        try {
          await v.dispose();
        } catch (e, st) {
          AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st);
        }
      }
      return flat;
    } on PlatformException catch (e, st) {
      _log('Mel stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Mel stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Mel stage error: $e');
      AppLogger.error('WakeWord', 'Mel stage error', e, st);
      return null;
    } finally {
      try {
        await input?.dispose();
      } catch (e, st) {
        AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st);
      }
    }
  }

  /// Stage 2 - embedding_model.onnx
  /// Takes last 76 mel frames from melFlat, reshapes to [1, 76, 32, 1].
  /// Output is [1, 1, 1, 96] -> return the 96-dim embedding vector.
  Future<Float32List?> _runEmbedStage(Float32List melFlat) async {
    const int framesNeeded = 76;
    const int bins = 32;
    final int nFrames = melFlat.length ~/ bins;
    if (nFrames < framesNeeded) {
      _logV('Mel produced $nFrames frames < $framesNeeded needed');
      return null;
    }
    final int frameOffset = nFrames - framesNeeded;
    final embedInput = Float32List(framesNeeded * bins);
    for (int f = 0; f < framesNeeded; f++) {
      for (int b = 0; b < bins; b++) {
        embedInput[f * bins + b] = melFlat[(frameOffset + f) * bins + b];
      }
    }
    OrtValue? input;
    try {
      final embedSession = _embedSession;
      if (embedSession == null) return null;
      input = await OrtValue.fromList(embedInput, [1, framesNeeded, bins, 1]);
      final outputs = await embedSession.run({'input_1': input});
      final out = outputs['conv2d_19'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) {
        try {
          await v.dispose();
        } catch (e, st) {
          AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st);
        }
      }
      if (flat.length < _embeddingDim) {
        _log('Embed output too short: ${flat.length}');
        return null;
      }
      // Return only the last 96 values (the actual embedding).
      return Float32List.sublistView(flat, flat.length - _embeddingDim);
    } on PlatformException catch (e, st) {
      _log('Embed stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Embed stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Embed stage error: $e');
      AppLogger.error('WakeWord', 'Embed stage error', e, st);
      return null;
    } finally {
      try {
        await input?.dispose();
      } catch (e, st) {
        AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st);
      }
    }
  }

  /// Push a 96-dim embedding into the ring buffer (oldest entry overwritten).
  void _pushEmbedding(Float32List embedding) {
    final offset = _embeddingHead * _embeddingDim;
    _embeddingRing.setRange(offset, offset + _embeddingDim, embedding);
    _embeddingHead = (_embeddingHead + 1) % _embeddingWindowSize;
    if (_embeddingCount < _embeddingWindowSize) _embeddingCount++;
  }

  /// Build ordered [16, 96] window from ring buffer (oldest -> newest).
  Float32List _buildEmbeddingWindow() {
    final out = Float32List(_embeddingWindowSize * _embeddingDim);
    final oldest = _embeddingHead; // head = oldest when ring is full
    for (int i = 0; i < _embeddingWindowSize; i++) {
      final src = ((oldest + i) % _embeddingWindowSize) * _embeddingDim;
      final dst = i * _embeddingDim;
      out.setRange(dst, dst + _embeddingDim, _embeddingRing, src);
    }
    return out;
  }

  /// Stage 3 - all_companions.onnx
  /// Input  : [1, 16, 96] -> embedding window
  /// Output : [1, 4]      -> per-companion wake scores (0-1, direct
  /// probabilities; order per [_labels]). Short outputs are zero-padded so
  /// the active index is always readable.
  Future<List<double>?> _runClassifierStage() async {
    final window = _buildEmbeddingWindow();
    OrtValue? input;
    try {
      final clsSession = _clsSession;
      if (clsSession == null) return null;
      input = await OrtValue.fromList(window, [
        1,
        _embeddingWindowSize,
        _embeddingDim,
      ]);
      final outputs = await clsSession.run({'embeddings': input});
      final out = outputs['score'] ?? outputs.values.first;
      final raw = await out.asList();
      final flat = _flattenToFloat32(raw);
      for (final v in outputs.values) {
        try {
          await v.dispose();
        } catch (e, st) {
          AppLogger.error('WakeWord', 'OrtValue dispose failed', e, st);
        }
      }
      if (flat.isEmpty) return null;
      return List<double>.generate(
        _labels.length,
        (i) => i < flat.length ? flat[i].toDouble().clamp(0.0, 1.0) : 0.0,
      );
    } on PlatformException catch (e, st) {
      _log('Classifier stage PlatformException: $e');
      AppLogger.error('WakeWord', 'Classifier stage PlatformException', e, st);
      return null;
    } catch (e, st) {
      _log('Classifier stage error: $e');
      AppLogger.error('WakeWord', 'Classifier stage error', e, st);
      return null;
    } finally {
      try {
        await input?.dispose();
      } catch (e, st) {
        AppLogger.error('WakeWord', 'OrtValue input dispose failed', e, st);
      }
    }
  }

  void _processConfirmation(double score, int keywordIndex) {
    if (_engine.process(score)) {
      _log(
        'Wake word DETECTED '
        '(keyword=${_labels[keywordIndex]} '
        'score=${score.toStringAsFixed(4)} reason=${_engine.lastReason})',
      );
      _fire(keywordIndex);
    }
  }

  void _fire(int keywordIndex) {
    final callback = _onDetected;
    if (!_running || callback == null) return;
    _log('Wake word DETECTED - firing callback');
    final idx = (keywordIndex >= 0 && keywordIndex < _labels.length)
        ? keywordIndex
        : 0;
    final label = _labels[idx];
    if (!_detectionController.isClosed) _detectionController.add(label);
    try {
      callback(idx);
    } catch (e, st) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[WakeWord] onDetected callback failed: $e');
      AppLogger.error('WakeWord', 'onDetected callback failed', e, st);
    }
  }

  // ── Utilities ─────────────────────────────────────────────────────────────

  /// Recursively flatten a nested list from ONNX runtime into Float32List.
  static Float32List _flattenToFloat32(List<dynamic> raw) {
    final values = <double>[];
    void walk(dynamic v) {
      if (v is List) {
        for (final e in v) walk(e);
      } else if (v is num) {
        values.add(v.toDouble());
      }
    }

    walk(raw);
    final out = Float32List(values.length);
    for (int i = 0; i < values.length; i++) out[i] = values[i];
    return out;
  }

  // ── Logging ────────────────────────────────────────────────────────────────
  void _log(String msg) => AppLogger.debug('Auto', '[WakeWord] $msg');
  void _logV(String msg) {
    if (enableDebugLogging) AppLogger.debug('Auto', '[WakeWord] $msg');
  }

  // ── Test-only facades ──────────────────────────────────────────────────────

  @visibleForTesting
  static Float32List flattenForTest(List<dynamic> raw) =>
      _flattenToFloat32(raw);

  @visibleForTesting
  bool testProcessProbability(double prob) => _engine.process(prob);

  @visibleForTesting
  void setTestCallback(WakeWordCallback cb) {
    _onDetected = cb;
    _initialized = true;
  }

  @visibleForTesting
  int get testFireCount => _engine.fireCount;
}

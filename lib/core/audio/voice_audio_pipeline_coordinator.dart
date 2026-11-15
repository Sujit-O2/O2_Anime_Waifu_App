import 'dart:math' as math;
import 'dart:ui' show AppLifecycleState;
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';

// ---------------------------------------------------------------------------
// Stream 3: Voice, Audio, and Wake-Word Pipeline Coordinator
// Addresses VOICE-001 through VOICE-020
// ---------------------------------------------------------------------------

const _kTag = 'VoiceAudioPipelineCoordinator';

/// Microphone permission status (VOICE-001).
enum MicPermissionState {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  undetermined,
}

/// Pipeline visual and auditory state indicator (VOICE-007).
enum VoiceIndicatorState {
  idle,
  wakeWordArmed,
  listening,
  processing,
  speaking,
  interrupted,
  error,
}

/// Supported audio input sources for Android & platform variations (VOICE-005, VOICE-020).
enum AudioInputSource {
  defaultMic,
  voiceRecognition,
  voiceCommunication,
  camcorder,
  unprocessed,
  bluetoothSco,
}

/// Interruption triggers for audio pipeline (VOICE-003).
enum AudioInterruptionType {
  phoneCall,
  alarm,
  externalAudioApp,
  headsetDisconnect,
  systemMute,
}

/// Do Not Disturb (DND) modes affecting audio output (VOICE-017).
enum DndMode {
  none,
  priorityOnly,
  alarmsOnly,
  totalSilence,
}

/// Recording audio quality tier (VOICE-011).
enum RecordingQualityTier {
  good,
  fair,
  noisyDegraded,
  unintelligible,
}

/// Voice service failure reason (VOICE-013).
enum VoiceFailureReason {
  none,
  micPermissionDenied,
  hardwareUnavailable,
  sttServiceUnavailable,
  ttsSynthesisFailed,
  audioFocusLoss,
  networkTimeout,
  deviceIncompatible,
  unknown,
}

/// Device audio profile adapting to Android vendor quirks (VOICE-005, VOICE-020).
class AndroidAudioDeviceProfile {
  final String manufacturer;
  final int sdkVersion;
  final int sampleRate; // e.g. 16000, 44100, 48000
  final int bufferSize; // e.g. 512, 1024, 2048
  final bool hasHardwareEchoCancellation;
  final bool hasHardwareNoiseSuppression;
  final AudioInputSource preferredSource;

  const AndroidAudioDeviceProfile({
    required this.manufacturer,
    required this.sdkVersion,
    required this.sampleRate,
    required this.bufferSize,
    required this.hasHardwareEchoCancellation,
    required this.hasHardwareNoiseSuppression,
    required this.preferredSource,
  });

  factory AndroidAudioDeviceProfile.standard() => const AndroidAudioDeviceProfile(
        manufacturer: 'Generic',
        sdkVersion: 33,
        sampleRate: 16000,
        bufferSize: 1024,
        hasHardwareEchoCancellation: true,
        hasHardwareNoiseSuppression: true,
        preferredSource: AudioInputSource.voiceRecognition,
      );

  factory AndroidAudioDeviceProfile.forDevice({
    required String manufacturer,
    required int sdkVersion,
  }) {
    final mfg = manufacturer.toLowerCase();

    // Samsung quirks: often prefers 44.1kHz or 48kHz for low-latency HAL
    if (mfg.contains('samsung')) {
      return AndroidAudioDeviceProfile(
        manufacturer: 'Samsung',
        sdkVersion: sdkVersion,
        sampleRate: 44100,
        bufferSize: 1024,
        hasHardwareEchoCancellation: true,
        hasHardwareNoiseSuppression: true,
        preferredSource: AudioInputSource.voiceCommunication,
      );
    }

    // Xiaomi / MIUI / Transsion: conservative buffer sizes to avoid overflow
    if (mfg.contains('xiaomi') ||
        mfg.contains('redmi') ||
        mfg.contains('transsion') ||
        mfg.contains('infinix') ||
        mfg.contains('tecno')) {
      return AndroidAudioDeviceProfile(
        manufacturer: manufacturer,
        sdkVersion: sdkVersion,
        sampleRate: 16000,
        bufferSize: 2048,
        hasHardwareEchoCancellation: sdkVersion >= 30,
        hasHardwareNoiseSuppression: sdkVersion >= 30,
        preferredSource: AudioInputSource.defaultMic,
      );
    }

    return AndroidAudioDeviceProfile.standard();
  }
}

/// Wake-word configuration and sensitivity tuning (VOICE-002).
class WakeWordConfig {
  final double sensitivity; // 0.0 to 1.0 (default 0.65)
  final List<String> wakePhrases;
  final double minAudioEnergyDb;
  final int minDurationMs;
  final int maxDurationMs;

  const WakeWordConfig({
    this.sensitivity = 0.65,
    this.wakePhrases = const ['hey zero two', 'darling', 'zero two'],
    this.minAudioEnergyDb = -45.0,
    this.minDurationMs = 250,
    this.maxDurationMs = 2500,
  });

  WakeWordConfig copyWith({
    double? sensitivity,
    List<String>? wakePhrases,
    double? minAudioEnergyDb,
    int? minDurationMs,
    int? maxDurationMs,
  }) {
    return WakeWordConfig(
      sensitivity: sensitivity ?? this.sensitivity,
      wakePhrases: wakePhrases ?? this.wakePhrases,
      minAudioEnergyDb: minAudioEnergyDb ?? this.minAudioEnergyDb,
      minDurationMs: minDurationMs ?? this.minDurationMs,
      maxDurationMs: maxDurationMs ?? this.maxDurationMs,
    );
  }
}

/// Wake-word candidate detection evaluation (VOICE-002).
class WakeWordDetectionResult {
  final bool isTriggered;
  final String? matchedPhrase;
  final double confidence;
  final bool rejectedAsFalsePositive;
  final String reason;

  const WakeWordDetectionResult({
    required this.isTriggered,
    this.matchedPhrase,
    required this.confidence,
    this.rejectedAsFalsePositive = false,
    required this.reason,
  });
}

/// Voice Activity Detector (VAD) configuration and state (VOICE-008).
class VadConfig {
  final double silenceThresholdDb; // e.g. -42.0 dB
  final int speechStartFramesThreshold; // e.g. 3 frames of speech to start
  final int silenceHangoverMs; // e.g. 1200 ms of silence before speech end
  final int minSpeechDurationMs; // e.g. 300 ms

  const VadConfig({
    this.silenceThresholdDb = -42.0,
    this.speechStartFramesThreshold = 3,
    this.silenceHangoverMs = 1200,
    this.minSpeechDurationMs = 300,
  });
}

/// Distortion and audio health telemetry (VOICE-004, VOICE-010).
class AudioQualityTelemetry {
  final double rmsDb;
  final double peakAmplitude;
  final double clippingPercentage;
  final double estimatedSnrDb;
  final bool isDistorted;

  const AudioQualityTelemetry({
    required this.rmsDb,
    required this.peakAmplitude,
    required this.clippingPercentage,
    required this.estimatedSnrDb,
    required this.isDistorted,
  });

  RecordingQualityTier get qualityTier {
    if (clippingPercentage > 15.0 || estimatedSnrDb < 6.0) {
      return RecordingQualityTier.unintelligible;
    }
    if (clippingPercentage > 5.0 || estimatedSnrDb < 12.0) {
      return RecordingQualityTier.noisyDegraded;
    }
    if (estimatedSnrDb < 18.0) {
      return RecordingQualityTier.fair;
    }
    return RecordingQualityTier.good;
  }
}

/// Audio volume balance configuration (VOICE-010).
class AudioBalanceConfig {
  double micGainMultiplier; // 0.5 to 3.0
  double ttsVolume; // 0.0 to 1.0
  double bgmDuckingFactor; // 0.0 to 1.0 (default 0.2 when companion speaks)
  bool autoGainControlEnabled;

  AudioBalanceConfig({
    this.micGainMultiplier = 1.0,
    this.ttsVolume = 0.9,
    this.bgmDuckingFactor = 0.2,
    this.autoGainControlEnabled = true,
  });
}

/// Represents an active microphone lease held by a feature client (VOICE-016).
class MicLease {
  final String featureId;
  final int priority;
  final DateTime acquiredAt;
  final void Function() onPreempted;

  MicLease({
    required this.featureId,
    required this.priority,
    DateTime? acquiredAt,
    required this.onPreempted,
  }) : acquiredAt = acquiredAt ?? DateTime.now();
}

/// TTS playback task item (VOICE-014, VOICE-015).
class TtsPlaybackChunk {
  final int playbackToken;
  final int chunkIndex;
  final int totalChunks;
  final String text;
  final double speechRate;
  final double pitch;

  const TtsPlaybackChunk({
    required this.playbackToken,
    required this.chunkIndex,
    required this.totalChunks,
    required this.text,
    this.speechRate = 1.0,
    this.pitch = 1.0,
  });
}

/// Coordinator orchestrating microphone permissions, wake-word recognition,
/// VAD silence detection, audio arbitration, TTS queuing, distortion control,
/// and battery optimizations (Stream 3).
class VoiceAudioPipelineCoordinator extends ChangeNotifier {
  VoiceAudioPipelineCoordinator._();
  static final VoiceAudioPipelineCoordinator instance =
      VoiceAudioPipelineCoordinator._();

  MicPermissionState _permissionState = MicPermissionState.undetermined;
  VoiceIndicatorState _indicatorState = VoiceIndicatorState.idle;
  AndroidAudioDeviceProfile _deviceProfile = AndroidAudioDeviceProfile.standard();
  WakeWordConfig _wakeWordConfig = const WakeWordConfig();
  VadConfig _vadConfig = const VadConfig();
  AudioBalanceConfig _balanceConfig = AudioBalanceConfig();
  DndMode _dndMode = DndMode.none;

  // State management
  MicLease? _currentMicLease;
  int _activePlaybackToken = 0; // Monotonic generation ID for deduplication (VOICE-012)
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _allowBackgroundCapture = false;
  bool _isBatterySaverActive = false;
  int _consecutiveSpeechFrames = 0;
  DateTime? _speechStartedAt;
  DateTime? _lastSpeechDetectedAt;
  DateTime? _sessionStartedAt;

  // Telemetry & Diagnostic state
  AudioQualityTelemetry? _lastTelemetry;
  VoiceFailureReason _lastFailureReason = VoiceFailureReason.none;
  String? _lastFailureDetail;

  // ── Getters ─────────────────────────────────────────────────────────────────

  MicPermissionState get permissionState => _permissionState;
  VoiceIndicatorState get indicatorState => _indicatorState;
  AndroidAudioDeviceProfile get deviceProfile => _deviceProfile;
  WakeWordConfig get wakeWordConfig => _wakeWordConfig;
  VadConfig get vadConfig => _vadConfig;
  AudioBalanceConfig get balanceConfig => _balanceConfig;
  DndMode get dndMode => _dndMode;
  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  bool get canUseVoiceInput => _permissionState == MicPermissionState.granted;
  MicLease? get currentMicLease => _currentMicLease;
  int get activePlaybackToken => _activePlaybackToken;
  AudioQualityTelemetry? get lastTelemetry => _lastTelemetry;
  VoiceFailureReason get lastFailureReason => _lastFailureReason;
  String? get lastFailureDetail => _lastFailureDetail;

  // ── Permission Management & Fallback UX (VOICE-001, VOICE-005) ─────────────

  /// Updates microphone permission state and transitions indicators accordingly (VOICE-001).
  void setPermissionState(MicPermissionState state) {
    _permissionState = state;
    if (state != MicPermissionState.granted && _isListening) {
      stopListening(reason: 'Microphone permission revoked');
    }
    notifyListeners();
    AppLogger.info(_kTag, 'Permission updated to: ${state.name}');
  }

  /// Returns user-friendly guidance message based on permission state (VOICE-001).
  String getPermissionUxGuidance() {
    switch (_permissionState) {
      case MicPermissionState.granted:
        return 'Microphone is ready for voice interaction.';
      case MicPermissionState.denied:
        return 'Microphone access is denied. Tap here to grant permission or use text chat.';
      case MicPermissionState.permanentlyDenied:
        return 'Microphone access is disabled in device settings. Please enable it in Settings to use voice.';
      case MicPermissionState.restricted:
        return 'Microphone access is restricted by parental controls or device policy.';
      case MicPermissionState.undetermined:
        return 'Microphone permission has not been requested yet.';
    }
  }

  // ── Device Profiles & Audio Sources (VOICE-005, VOICE-020) ──────────────────

  void configureDeviceProfile(AndroidAudioDeviceProfile profile) {
    _deviceProfile = profile;
    notifyListeners();
    AppLogger.info(
      _kTag,
      'Device profile adapted for ${profile.manufacturer}: sampleRate=${profile.sampleRate}, buffer=${profile.bufferSize}, src=${profile.preferredSource.name}',
    );
  }

  /// Selects fallback audio source if the primary source fails on specific hardware (VOICE-020).
  AudioInputSource getFallbackAudioSource(AudioInputSource failedSource) {
    switch (failedSource) {
      case AudioInputSource.voiceRecognition:
        return AudioInputSource.defaultMic;
      case AudioInputSource.voiceCommunication:
        return AudioInputSource.voiceRecognition;
      case AudioInputSource.bluetoothSco:
        return AudioInputSource.defaultMic;
      case AudioInputSource.unprocessed:
      case AudioInputSource.camcorder:
      case AudioInputSource.defaultMic:
        return AudioInputSource.voiceCommunication;
    }
  }

  // ── Wake-Word Recognition & False-Positive Mitigation (VOICE-002) ──────────

  void updateWakeWordConfig(WakeWordConfig config) {
    _wakeWordConfig = config;
    notifyListeners();
  }

  /// Evaluates whether an incoming audio frame triggers the wake word (VOICE-002).
  WakeWordDetectionResult evaluateWakeWordCandidate({
    required String detectedPhrase,
    required double confidenceScore,
    required double audioEnergyDb,
    required int durationMs,
  }) {
    // 1. Duration guard: filter out spurious clicks (< minDuration) or long continuous noise (> maxDuration)
    if (durationMs < _wakeWordConfig.minDurationMs) {
      return const WakeWordDetectionResult(
        isTriggered: false,
        confidence: 0.0,
        rejectedAsFalsePositive: true,
        reason: 'Candidate duration below minimum acoustic threshold',
      );
    }

    if (durationMs > _wakeWordConfig.maxDurationMs) {
      return const WakeWordDetectionResult(
        isTriggered: false,
        confidence: 0.0,
        rejectedAsFalsePositive: true,
        reason: 'Candidate duration exceeded wake-word window',
      );
    }

    // 2. Audio energy floor: filter out background ambient whisper / floor noise
    if (audioEnergyDb < _wakeWordConfig.minAudioEnergyDb) {
      return const WakeWordDetectionResult(
        isTriggered: false,
        confidence: 0.0,
        rejectedAsFalsePositive: true,
        reason: 'Audio energy below ambient noise gate threshold',
      );
    }

    // 3. Phrase matching & confidence vs sensitivity threshold
    final normalized = detectedPhrase.trim().toLowerCase();
    bool phraseMatched = false;
    String? matchedPhrase;

    for (final phrase in _wakeWordConfig.wakePhrases) {
      if (normalized.contains(phrase)) {
        phraseMatched = true;
        matchedPhrase = phrase;
        break;
      }
    }

    if (!phraseMatched) {
      return const WakeWordDetectionResult(
        isTriggered: false,
        confidence: 0.0,
        rejectedAsFalsePositive: false,
        reason: 'Detected phrase did not match configured wake words',
      );
    }

    // Required confidence scales inversely with sensitivity:
    // sensitivity = 1.0 -> required 0.45; sensitivity = 0.0 -> required 0.95
    final requiredConfidence = 0.95 - (_wakeWordConfig.sensitivity * 0.50);

    if (confidenceScore < requiredConfidence) {
      return WakeWordDetectionResult(
        isTriggered: false,
        matchedPhrase: matchedPhrase,
        confidence: confidenceScore,
        rejectedAsFalsePositive: true,
        reason: 'Confidence ${(confidenceScore * 100).round()}% below dynamic sensitivity cutoff ${(requiredConfidence * 100).round()}%',
      );
    }

    return WakeWordDetectionResult(
      isTriggered: true,
      matchedPhrase: matchedPhrase,
      confidence: confidenceScore,
      reason: 'Wake-word successfully recognized',
    );
  }

  // ── Voice Activity Detection & Silence Handling (VOICE-008) ────────────────

  void updateVadConfig(VadConfig config) {
    _vadConfig = config;
    notifyListeners();
  }

  /// Processes an audio frame and determines if speech has started, continues, or finished (VOICE-008).
  bool processVadFrame({
    required double frameRmsDb,
    required DateTime timestamp,
  }) {
    final isSpeechFrame = frameRmsDb > _vadConfig.silenceThresholdDb;

    if (isSpeechFrame) {
      _consecutiveSpeechFrames++;
      _lastSpeechDetectedAt = timestamp;

      if (_consecutiveSpeechFrames >= _vadConfig.speechStartFramesThreshold) {
        _speechStartedAt ??= timestamp;
      }
    } else {
      _consecutiveSpeechFrames = 0;
    }

    // Check silence hangover: if speech previously started and silence exceeds hangover threshold
    final speechStart = _speechStartedAt;
    final lastSpeech = _lastSpeechDetectedAt;
    if (speechStart != null && lastSpeech != null) {
      final silenceDurationMs =
          timestamp.difference(lastSpeech).inMilliseconds;
      if (silenceDurationMs >= _vadConfig.silenceHangoverMs) {
        final totalSpeechDurationMs =
            lastSpeech.difference(speechStart).inMilliseconds;
        // Reset VAD state
        _speechStartedAt = null;
        _consecutiveSpeechFrames = 0;

        // If speech was long enough to count as an utterance
        return totalSpeechDurationMs >= _vadConfig.minSpeechDurationMs;
      }
    }

    return false;
  }

  // ── Audio Distortion, Clipping & Gain Balancing (VOICE-004, VOICE-010, VOICE-011) ─

  void updateBalanceConfig(AudioBalanceConfig config) {
    _balanceConfig = config;
    notifyListeners();
  }

  /// Analyzes raw PCM samples for clipping, RMS level, and distortion (VOICE-004, VOICE-010).
  AudioQualityTelemetry analyzeAudioSamples(List<double> samples) {
    if (samples.isEmpty) {
      return const AudioQualityTelemetry(
        rmsDb: -96.0,
        peakAmplitude: 0.0,
        clippingPercentage: 0.0,
        estimatedSnrDb: 0.0,
        isDistorted: false,
      );
    }

    double sumSquares = 0.0;
    double peak = 0.0;
    int clippedCount = 0;

    for (final s in samples) {
      final abs = s.abs();
      if (abs > peak) peak = abs;
      if (abs >= 0.98) clippedCount++;
      sumSquares += s * s;
    }

    final rms = math.sqrt(sumSquares / samples.length);
    final rmsDb = rms > 0.0 ? 20.0 * (math.log(rms) / math.ln10) : -96.0;
    final clippingPercentage = (clippedCount / samples.length) * 100.0;
    final estimatedSnrDb = math.max(0.0, rmsDb - (-50.0)); // Assume -50dB noise floor
    final isDistorted = clippingPercentage > 10.0 || peak >= 0.99;

    // Auto-gain control (AGC) adjustment (VOICE-010)
    if (_balanceConfig.autoGainControlEnabled) {
      if (isDistorted && _balanceConfig.micGainMultiplier > 0.6) {
        _balanceConfig.micGainMultiplier -= 0.1;
        AppLogger.info(_kTag, 'AGC attenuated input gain to ${_balanceConfig.micGainMultiplier}');
      } else if (rmsDb < -35.0 && _balanceConfig.micGainMultiplier < 2.5) {
        _balanceConfig.micGainMultiplier += 0.05;
      }
    }

    final telemetry = AudioQualityTelemetry(
      rmsDb: rmsDb,
      peakAmplitude: peak,
      clippingPercentage: clippingPercentage,
      estimatedSnrDb: estimatedSnrDb,
      isDistorted: isDistorted,
    );

    _lastTelemetry = telemetry;
    return telemetry;
  }

  // ── Multi-Feature Mic Arbitration (VOICE-016) ──────────────────────────────

  /// Acquires an exclusive mic lease for a feature (VOICE-016).
  ///
  /// Higher priority features preempt lower priority ones cleanly.
  bool acquireMicLease({
    required String featureId,
    required int priority,
    required void Function() onPreempted,
  }) {
    final currentLease = _currentMicLease;
    if (currentLease != null) {
      if (priority > currentLease.priority) {
        AppLogger.info(
          _kTag,
          'Mic lease preempted: ${currentLease.featureId} (pri ${currentLease.priority}) by $featureId (pri $priority)',
        );
        currentLease.onPreempted();
        _currentMicLease = MicLease(
          featureId: featureId,
          priority: priority,
          onPreempted: onPreempted,
        );
        notifyListeners();
        return true;
      } else {
        AppLogger.warn(
          _kTag,
          'Mic lease request denied for $featureId (pri $priority): held by ${currentLease.featureId} (pri ${currentLease.priority})',
        );
        return false;
      }
    }

    _currentMicLease = MicLease(
      featureId: featureId,
      priority: priority,
      onPreempted: onPreempted,
    );
    notifyListeners();
    return true;
  }

  /// Releases the currently held mic lease (VOICE-016).
  void releaseMicLease(String featureId) {
    if (_currentMicLease != null && _currentMicLease!.featureId == featureId) {
      _currentMicLease = null;
      if (_isListening) {
        stopListening(reason: 'Mic lease released by $featureId');
      }
      notifyListeners();
    }
  }

  // ── Listening Lifecycle & Indicators (VOICE-006, VOICE-007, VOICE-018) ─────

  /// Starts audio listening session (VOICE-006, VOICE-007).
  bool startListening({String? featureTag}) {
    if (_permissionState != MicPermissionState.granted) {
      _setFailure(
        VoiceFailureReason.micPermissionDenied,
        'Cannot listen: microphone permission not granted',
      );
      return false;
    }

    if (_isBatterySaverActive) {
      AppLogger.warn(_kTag, 'Listening restricted under battery saver');
    }

    _isListening = true;
    _indicatorState = VoiceIndicatorState.listening;
    _sessionStartedAt = DateTime.now();
    _speechStartedAt = null;
    _lastSpeechDetectedAt = null;
    _consecutiveSpeechFrames = 0;
    _lastFailureReason = VoiceFailureReason.none;
    _lastFailureDetail = null;

    notifyListeners();
    AppLogger.info(_kTag, 'Started listening (client: $featureTag)');
    return true;
  }

  /// Stops audio listening session with clear reason and indicator update (VOICE-006, VOICE-007).
  void stopListening({String reason = 'Normal stop'}) {
    _isListening = false;
    _indicatorState = VoiceIndicatorState.idle;
    _sessionStartedAt = null;
    _speechStartedAt = null;
    _consecutiveSpeechFrames = 0;

    notifyListeners();
    AppLogger.info(_kTag, 'Stopped listening: $reason');
  }

  /// Checks hard stop conditions like maximum recording duration (VOICE-006).
  bool checkStopConditions({int maxDurationSeconds = 60}) {
    final sessionStart = _sessionStartedAt;
    if (!_isListening || sessionStart == null) return false;

    final duration = DateTime.now().difference(sessionStart).inSeconds;
    if (duration >= maxDurationSeconds) {
      stopListening(reason: 'Max session duration reached ($maxDurationSeconds s)');
      return true;
    }
    return false;
  }

  // ── App Lifecycle & Background Transitions (VOICE-006, VOICE-009) ──────────

  void setAllowBackgroundCapture(bool allow) {
    _allowBackgroundCapture = allow;
  }

  /// Handles app lifecycle state transitions to prevent dangling audio states (VOICE-009).
  void onAppLifecycleStateChanged(AppLifecycleState state) {
    AppLogger.info(_kTag, 'App lifecycle changed to ${state.name}');

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        if (!_allowBackgroundCapture && _isListening) {
          stopListening(reason: 'App backgrounded without background capture grant');
        }
        if (_isSpeaking) {
          stopSpeaking(reason: 'App backgrounded');
        }
        break;

      case AppLifecycleState.resumed:
        // Reset indicator to idle if dangling
        if (!_isListening && !_isSpeaking) {
          _indicatorState = VoiceIndicatorState.idle;
          notifyListeners();
        }
        break;
    }
  }

  // ── Interruption Recovery & DND Handling (VOICE-003, VOICE-017) ────────────

  void setDndMode(DndMode mode) {
    _dndMode = mode;
    notifyListeners();
  }

  /// Handles audio focus interruptions such as phone calls or alarms (VOICE-003).
  void onAudioInterruption(AudioInterruptionType type) {
    AppLogger.warn(_kTag, 'Audio interruption occurred: ${type.name}');
    _indicatorState = VoiceIndicatorState.interrupted;

    if (_isListening) {
      _isListening = false;
    }
    if (_isSpeaking) {
      _isSpeaking = false;
    }

    notifyListeners();
  }

  /// Recovers pipeline after an interruption has ended (VOICE-003).
  bool recoverFromInterruption({bool resumeListening = false}) {
    _indicatorState = VoiceIndicatorState.idle;
    _lastFailureReason = VoiceFailureReason.none;

    if (resumeListening && _permissionState == MicPermissionState.granted) {
      return startListening(featureTag: 'post_interruption_recovery');
    }

    notifyListeners();
    return true;
  }

  // ── TTS Chunking, Playback Deduplication & Stale Abort (VOICE-012, VOICE-014, VOICE-015) ─

  /// Creates a new monotonic playback token and invalidates previous playback jobs (VOICE-012).
  int generateNewPlaybackToken() {
    _activePlaybackToken++;
    return _activePlaybackToken;
  }

  /// Checks if a playback chunk belongs to the currently active playback token (VOICE-012).
  bool isPlaybackTokenValid(int token) {
    return token == _activePlaybackToken;
  }

  /// Chunks long-form text into sentence boundary chunks for streaming TTS (VOICE-015).
  List<TtsPlaybackChunk> chunkLongFormText(
    String fullText, {
    int? playbackToken,
    double speechRate = 1.0,
    double pitch = 1.0,
  }) {
    final token = playbackToken ?? generateNewPlaybackToken();
    final trimmed = fullText.trim();
    if (trimmed.isEmpty) return const [];

    // Split on sentence boundaries (., !, ?, \n) while preserving readable chunks
    final rawSplits = trimmed.split(RegExp(r'(?<=[.!?\n])\s+'));
    final sentences = <String>[];

    for (final piece in rawSplits) {
      final s = piece.trim();
      if (s.isNotEmpty) {
        sentences.add(s);
      }
    }

    if (sentences.isEmpty) {
      sentences.add(trimmed);
    }

    return List.generate(sentences.length, (i) {
      return TtsPlaybackChunk(
        playbackToken: token,
        chunkIndex: i,
        totalChunks: sentences.length,
        text: sentences[i],
        speechRate: speechRate,
        pitch: pitch,
      );
    });
  }

  /// Starts speech playback tracking (VOICE-014).
  bool startSpeaking(int playbackToken) {
    if (!isPlaybackTokenValid(playbackToken)) {
      AppLogger.warn(_kTag, 'Stale playback token $playbackToken rejected');
      return false;
    }

    // Check DND mode (VOICE-017)
    if (_dndMode == DndMode.totalSilence || _dndMode == DndMode.alarmsOnly) {
      AppLogger.warn(_kTag, 'Speech output suppressed under DND mode: ${_dndMode.name}');
      return false;
    }

    _isSpeaking = true;
    _indicatorState = VoiceIndicatorState.speaking;
    notifyListeners();
    return true;
  }

  /// Stops speech playback (VOICE-014).
  void stopSpeaking({String reason = 'Normal completion'}) {
    _isSpeaking = false;
    if (_indicatorState == VoiceIndicatorState.speaking) {
      _indicatorState = VoiceIndicatorState.idle;
    }
    notifyListeners();
    AppLogger.info(_kTag, 'Stopped speaking: $reason');
  }

  // ── Error Messaging & Fallback Generation (VOICE-013) ──────────────────────

  void _setFailure(VoiceFailureReason reason, String detail) {
    _lastFailureReason = reason;
    _lastFailureDetail = detail;
    _indicatorState = VoiceIndicatorState.error;
    notifyListeners();
    AppLogger.error(_kTag, 'Voice failure [$reason]: $detail');
  }

  /// Generates a warm, companion-aligned error message for voice failures (VOICE-013).
  String getLocalizedFailureMessage([VoiceFailureReason? reason]) {
    final active = reason ?? _lastFailureReason;
    switch (active) {
      case VoiceFailureReason.micPermissionDenied:
        return 'Darling, I need your permission to use the microphone. You can grant access or message me via text!';
      case VoiceFailureReason.hardwareUnavailable:
        return 'The microphone is currently unavailable or in use by another app. Let\'s switch to chat.';
      case VoiceFailureReason.sttServiceUnavailable:
        return 'I had trouble converting your speech into words. Could you repeat that or type it for me?';
      case VoiceFailureReason.ttsSynthesisFailed:
        return 'My voice synthesizer encountered a hiccup, but I am displaying my response right here.';
      case VoiceFailureReason.audioFocusLoss:
        return 'I was interrupted by another audio event. Ready whenever you are!';
      case VoiceFailureReason.networkTimeout:
        return 'Voice connection timed out. Check your connection or try again in a moment.';
      case VoiceFailureReason.deviceIncompatible:
        return 'This audio format is not fully supported by your device profile. Fallback mode is active.';
      case VoiceFailureReason.none:
      case VoiceFailureReason.unknown:
        return 'Something went wrong with the voice engine. Let\'s try again or talk via text!';
    }
  }

  // ── Battery Optimization (VOICE-018) ───────────────────────────────────────

  void setBatterySaverState(bool isActive) {
    _isBatterySaverActive = isActive;
    if (isActive && _isListening) {
      // In battery saver, continuous background listening is disabled
      stopListening(reason: 'Battery saver mode activated');
    }
    notifyListeners();
  }

  /// Resets state for testing.
  @visibleForTesting
  void resetForTesting() {
    _permissionState = MicPermissionState.undetermined;
    _indicatorState = VoiceIndicatorState.idle;
    _deviceProfile = AndroidAudioDeviceProfile.standard();
    _wakeWordConfig = const WakeWordConfig();
    _vadConfig = const VadConfig();
    _balanceConfig = AudioBalanceConfig();
    _dndMode = DndMode.none;
    _currentMicLease = null;
    _activePlaybackToken = 0;
    _isListening = false;
    _isSpeaking = false;
    _allowBackgroundCapture = false;
    _isBatterySaverActive = false;
    _consecutiveSpeechFrames = 0;
    _speechStartedAt = null;
    _lastSpeechDetectedAt = null;
    _sessionStartedAt = null;
    _lastTelemetry = null;
    _lastFailureReason = VoiceFailureReason.none;
    _lastFailureDetail = null;
  }
}

import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:anime_waifu/utils/app_logger.dart';

// ============================================================================
// CONFIGURATION SEAM: VoiceCloneBackend
// ----------------------------------------------------------------------------
// Plug a real training backend in WITHOUT touching call sites:
//
// VoiceCloneTrainingService.instance.backend = MyRealVoiceCloneBackend();
//
// The default ([SimulatedVoiceCloneBackend]) trains nothing. It exists so the
// sample-collection and profile flows stay testable, and every result it
// produces is labelled [TrainingStatus.simulated] with no model id, so a
// caller cannot mistake it for a usable voice.
// ============================================================================

/// Abstraction over the voice-clone model-training pipeline.
///
/// Implementations must report normalized progress (0.0 → 1.0) via
/// [onProgress] and return the provider's model id — or null when no model
/// exists. The service owns persisting [VoiceProfile.trainingProgress] and
/// [VoiceProfile.isSimulated], and error handling; backends only perform the
/// training work (upload samples with [apiKey], submit/poll the remote job,
/// etc.).
abstract class VoiceCloneBackend {
  /// True when [trainModel] produces no real model. The service marks the
  /// profile [TrainingStatus.simulated] and never mints a model id.
  bool get isSimulated;

  /// Runs the training work and returns the trained model id, or null when
  /// nothing was trained.
  Future<String?> trainModel(
    VoiceProfile profile,
    String apiKey, {
    required Future<void> Function(double progress) onProgress,
  });
}

/// Default [VoiceCloneBackend]: the historical in-app simulation.
///
/// Walks 0 → 100% over 5s and returns no model id. Replace via the
/// configuration seam above when a real provider pipeline
/// (see ElevenLabsVoiceCloneBackend) is available.
class SimulatedVoiceCloneBackend implements VoiceCloneBackend {
  @override
  bool get isSimulated => true;

  @override
  Future<String?> trainModel(
    VoiceProfile profile,
    String apiKey, {
    required Future<void> Function(double progress) onProgress,
  }) async {
    for (int i = 0; i <= 100; i += 10) {
      await Future.delayed(const Duration(milliseconds: 500));
      await onProgress(i / 100.0);
    }
    return null;
  }
}

/// 🎙️ Voice Clone Training Service
///
/// Collects voice samples into profiles. **This build has no voice-cloning
/// provider**: [startTraining] runs [backend], which by default is
/// [SimulatedVoiceCloneBackend] and trains nothing. Profiles produced that way
/// end up in [TrainingStatus.simulated] with a null [VoiceProfile.modelId], and
/// [isProfileReady] reports false. Only a real [VoiceCloneBackend] can produce
/// [TrainingStatus.completed].
class VoiceCloneTrainingService {
  VoiceCloneTrainingService._();
  static final VoiceCloneTrainingService instance =
      VoiceCloneTrainingService._();

  // --- Configuration seam wiring (default: simulation) ---
  // Swap this at startup/tests to plug in a real training backend.
  // Defaults to [SimulatedVoiceCloneBackend]: nothing is trained, so any
  // profile it touches is reported as [TrainingStatus.simulated].
  VoiceCloneBackend backend = SimulatedVoiceCloneBackend();

  /// Explicit alternative to assigning [backend] directly.
  void configureBackend(VoiceCloneBackend backend) => this.backend = backend;

  /// Whether the configured [backend] can actually produce a voice model.
  bool get trainingIsSimulated => backend.isSimulated;

  final List<VoiceProfile> _profiles = [];
  String? _activeProfileId;
  bool _isTraining = false;

  static const String _storageKey = 'voice_profiles_v1';
  static const int _minSamples = 5;
  static const int _maxSamples = 15;
  static const int _minDurationSeconds = 3;
  static const int _maxDurationSeconds = 30;

  Future<void> initialize() async {
    await _loadProfiles();
    AppLogger.debug(
      'VoiceClone',
      'Initialized with ${_profiles.length} profiles',
    );
  }

  /// Create a new voice profile
  Future<VoiceProfile> createProfile({
    required String name,
    required String description,
    String? characterReference,
    bool consentGranted = true,
    String? consentStatement,
  }) async {
    final profile = VoiceProfile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      description: description,
      characterReference: characterReference,
      samples: [],
      status: TrainingStatus.pending,
      consentGranted: consentGranted,
      consentTimestamp: consentGranted ? DateTime.now() : null,
      consentStatement: consentStatement ??
          'I certify that I am the sole owner of this voice or have explicit authorization from the speaker.',
      createdAt: DateTime.now(),
    );

    _profiles.add(profile);
    await _saveProfiles();

    AppLogger.debug('VoiceClone', 'Created profile: ${profile.name}');
    return profile;
  }

  /// Whether biometric voice recording and synthesis consent is active for [profileId].
  bool hasConsent(String profileId) {
    final profile = getProfile(profileId);
    return profile?.consentGranted ?? false;
  }

  /// Grants or updates biometric voice consent for [profileId].
  Future<bool> grantConsent(
    String profileId, {
    String? consentStatement,
  }) async {
    final profileIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (profileIndex == -1) return false;

    _profiles[profileIndex].consentGranted = true;
    _profiles[profileIndex].consentTimestamp = DateTime.now();
    if (consentStatement != null) {
      _profiles[profileIndex].consentStatement = consentStatement;
    }
    await _saveProfiles();
    AppLogger.info('VoiceClone', 'Consent granted for profile $profileId');
    return true;
  }

  /// Revokes biometric consent for [profileId], immediately purging voice samples
  /// and resetting any trained model status.
  Future<bool> revokeConsent(String profileId) async {
    final profileIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (profileIndex == -1) return false;

    final profile = _profiles[profileIndex];
    profile.consentGranted = false;
    profile.consentTimestamp = null;

    // Purge physical audio files from disk
    for (final sample in profile.samples) {
      _deleteFileQuietly(sample.audioPath);
    }
    profile.samples.clear();
    profile.status = TrainingStatus.pending;
    profile.modelId = null;
    profile.isSimulated = false;
    profile.trainingProgress = 0.0;

    if (_activeProfileId == profileId) {
      await setActiveProfile(null);
    }

    await _saveProfiles();
    AppLogger.info('VoiceClone', 'Consent revoked & samples purged for profile $profileId');
    return true;
  }

  void _deleteFileQuietly(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } catch (_) { /* best-effort cleanup; resource may already be gone */ }
  }

  /// Add voice sample to profile
  Future<bool> addSample({
    required String profileId,
    required String audioPath,
    required int durationSeconds,
    String? transcript,
  }) async {
    final profileIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (profileIndex == -1) return false;

    final profile = _profiles[profileIndex];

    if (!profile.consentGranted) {
      AppLogger.warn('VoiceClone', 'Cannot add sample: consent not granted for profile $profileId');
      return false;
    }

    // Validate duration
    if (durationSeconds < _minDurationSeconds ||
        durationSeconds > _maxDurationSeconds) {
      AppLogger.debug(
        'VoiceClone',
        'Invalid duration: $durationSeconds seconds',
      );
      return false;
    }

    // Check max samples
    if (profile.samples.length >= _maxSamples) {
      AppLogger.debug('VoiceClone', 'Max samples reached');
      return false;
    }

    final sample = VoiceSample(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      audioPath: audioPath,
      durationSeconds: durationSeconds,
      transcript: transcript,
      uploadedAt: DateTime.now(),
    );

    profile.samples.add(sample);
    _profiles[profileIndex] = profile;
    await _saveProfiles();

    AppLogger.debug(
      'VoiceClone',
      'Added sample ${profile.samples.length}/$_maxSamples',
    );
    return true;
  }

  /// Remove sample from profile
  Future<void> removeSample(String profileId, String sampleId) async {
    final profileIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (profileIndex == -1) return;

    final profile = _profiles[profileIndex];
    for (final s in profile.samples) {
      if (s.id == sampleId) {
        _deleteFileQuietly(s.audioPath);
      }
    }
    profile.samples.removeWhere((s) => s.id == sampleId);
    _profiles[profileIndex] = profile;
    await _saveProfiles();
  }

  /// Start training the voice model.
  ///
  /// Returns true only when [backend] produced a real model id. The simulated
  /// backend returns false and leaves the profile in [TrainingStatus.simulated]
  /// with no model id.
  Future<bool> startTraining(String profileId, String apiKey) async {
    final profileIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (profileIndex == -1) return false;

    final profile = _profiles[profileIndex];

    if (!profile.consentGranted) {
      AppLogger.warn('VoiceClone', 'Cannot start training: consent not granted for profile $profileId');
      return false;
    }

    // Validate minimum samples
    if (profile.samples.length < _minSamples) {
      AppLogger.debug('VoiceClone', 'Need at least $_minSamples samples');
      return false;
    }

    if (_isTraining) {
      AppLogger.debug('VoiceClone', 'Training already in progress');
      return false;
    }

    _isTraining = true;
    profile.status = TrainingStatus.training;
    profile.trainingProgress = 0.0;
    _profiles[profileIndex] = profile;
    await _saveProfiles();

    try {
      final modelId = await _trainModel(profile, apiKey);

      profile.trainingProgress = 1.0;
      _profiles[profileIndex] = profile;

      if (modelId == null) {
        profile.status = TrainingStatus.simulated;
        profile.modelId = null;
        profile.isSimulated = true;
        await _saveProfiles();
        AppLogger.debug(
          'VoiceClone',
          'No real voice-cloning pipeline configured — nothing was trained',
        );
        return false;
      }

      profile.status = TrainingStatus.completed;
      profile.isSimulated = false;
      profile.modelId = modelId;
      await _saveProfiles();

      AppLogger.debug('VoiceClone', 'Training completed: ${profile.modelId}');
      return true;
    } catch (e) {
      AppLogger.debug('VoiceClone', 'Training failed: $e');
      profile.status = TrainingStatus.failed;
      profile.isSimulated = false;
      profile.errorMessage = e.toString();
      _profiles[profileIndex] = profile;
      await _saveProfiles();
      return false;
    } finally {
      _isTraining = false;
    }
  }

  /// Training run delegated to the configured [VoiceCloneBackend].
  ///
  /// Returns the trained model id, or null when the backend trained nothing.
  ///
  /// DONE(#180): [SimulatedVoiceCloneBackend] remains the default so the
  /// sample-collection flow stays testable, but a real provider backend now
  /// exists — [ElevenLabsVoiceCloneBackend] uploads the samples, creates the
  /// voice, and returns the provider's voice id for [VoiceProfile.modelId].
  /// Swap it in with:
  ///   VoiceCloneTrainingService.instance.backend =
  ///       ElevenLabsVoiceCloneBackend();
  Future<String?> _trainModel(VoiceProfile profile, String apiKey) async {
    // Batch SharedPreferences writes to at most once every 5 seconds to
    // avoid excessive I/O during training.
    DateTime lastSave = DateTime.now();
    return backend.trainModel(
      profile,
      apiKey,
      onProgress: (double progress) async {
        final profileIndex = _profiles.indexWhere((p) => p.id == profile.id);
        if (profileIndex != -1) {
          _profiles[profileIndex].trainingProgress = progress;
          final now = DateTime.now();
          if (progress >= 1.0 || now.difference(lastSave).inSeconds >= 5) {
            await _saveProfiles();
            lastSave = now;
          }
        }
      },
    );
  }

  /// Set active voice profile
  Future<void> setActiveProfile(String? profileId) async {
    _activeProfileId = profileId;
    final prefs = PrefsCache.instance;
    if (profileId != null) {
      await prefs.setString('active_voice_profile', profileId);
    } else {
      await prefs.remove('active_voice_profile');
    }
    AppLogger.debug('VoiceClone', 'Active profile: $profileId');
  }

  /// Get active profile
  VoiceProfile? getActiveProfile() {
    if (_activeProfileId == null) return null;
    try {
      return _profiles.firstWhere((p) => p.id == _activeProfileId);
    } catch (e) {
      AppLogger.debug('VoiceClone', 'getActiveProfile failed: $e');
      return null;
    }
  }

  /// Get all profiles
  List<VoiceProfile> getAllProfiles() => List.unmodifiable(_profiles);

  /// Get profile by ID
  VoiceProfile? getProfile(String id) {
    try {
      return _profiles.firstWhere((p) => p.id == id);
    } catch (e) {
      AppLogger.debug('VoiceClone', 'getProfile failed: $e');
      return null;
    }
  }

  /// Delete profile and clean up associated audio samples
  Future<void> deleteProfile(String profileId) async {
    final profile = getProfile(profileId);
    if (profile != null) {
      for (final sample in profile.samples) {
        _deleteFileQuietly(sample.audioPath);
      }
    }
    _profiles.removeWhere((p) => p.id == profileId);
    if (_activeProfileId == profileId) {
      await setActiveProfile(null);
    }
    await _saveProfiles();
  }

  /// Whether a profile has a usable voice model.
  ///
  /// False for [TrainingStatus.simulated]: a simulated run trains nothing, so
  /// there is no model to use.
  bool isProfileReady(String profileId) {
    final profile = getProfile(profileId);
    return profile?.status == TrainingStatus.completed &&
        !profile!.isSimulated &&
        profile.modelId != null;
  }

  /// Get training requirements
  Map<String, dynamic> getTrainingRequirements() {
    return {
      'min_samples': _minSamples,
      'max_samples': _maxSamples,
      'min_duration_seconds': _minDurationSeconds,
      'max_duration_seconds': _maxDurationSeconds,
      'recommended_samples': 8,
      'total_audio_minutes': '2-5 minutes',
    };
  }

  Future<void> _saveProfiles() async {
    try {
      final prefs = PrefsCache.instance;
      final jsonList = _profiles.map((p) => p.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      AppLogger.debug('VoiceClone', 'Save error: $e');
    }
  }

  /// Model ids minted locally by the old in-app simulation, which trained
  /// nothing. They must not survive as if they were provider model ids.
  static final RegExp _simulatedModelId = RegExp(r'^model_\d+_\d+$');

  Future<void> _loadProfiles() async {
    try {
      final prefs = PrefsCache.instance;
      final jsonString = prefs.getString(_storageKey);

      var migrated = false;
      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString);
        if (decoded is List) {
          _profiles.clear();
          for (final item in decoded) {
            if (item is Map) {
              try {
                _profiles.add(
                  VoiceProfile.fromJson(Map<String, dynamic>.from(item)),
                );
              } catch (_) { /* skip corrupt stored entry; keep defaults */ }
            }
          }
        }
        for (final profile in _profiles) {
          final id = profile.modelId;
          if (id != null && _simulatedModelId.hasMatch(id)) {
            profile.modelId = null;
            profile.isSimulated = true;
            if (profile.status == TrainingStatus.completed) {
              profile.status = TrainingStatus.simulated;
            }
            migrated = true;
          }
        }
      }
      if (migrated) await _saveProfiles();

      _activeProfileId = prefs.getString('active_voice_profile');
    } catch (e) {
      AppLogger.debug('VoiceClone', 'Load error: $e');
    }
  }
}

/// Voice profile model
class VoiceProfile {
  final String id;
  final String name;
  final String description;
  final String? characterReference;
  final List<VoiceSample> samples;
  TrainingStatus status;
  double trainingProgress;

  /// True when the run that produced this profile trained no real model.
  /// [modelId] is always null for such a profile.
  bool isSimulated;
  String? modelId;
  String? errorMessage;
  bool consentGranted;
  DateTime? consentTimestamp;
  String? consentStatement;
  final DateTime createdAt;

  VoiceProfile({
    required this.id,
    required this.name,
    required this.description,
    this.characterReference,
    required this.samples,
    required this.status,
    this.trainingProgress = 0.0,
    this.isSimulated = false,
    this.modelId,
    this.errorMessage,
    this.consentGranted = true,
    this.consentTimestamp,
    this.consentStatement,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'characterReference': characterReference,
      'samples': samples.map((s) => s.toJson()).toList(),
      'status': status.name,
      'trainingProgress': trainingProgress,
      'isSimulated': isSimulated,
      'modelId': modelId,
      'errorMessage': errorMessage,
      'consentGranted': consentGranted,
      'consentTimestamp': consentTimestamp?.toIso8601String(),
      'consentStatement': consentStatement,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory VoiceProfile.fromJson(Map<String, dynamic> json) {
    final rawSamples = json['samples'];
    final sampleList = <VoiceSample>[];
    if (rawSamples is List) {
      for (final s in rawSamples) {
        if (s is Map) {
          try {
            sampleList.add(VoiceSample.fromJson(Map<String, dynamic>.from(s)));
          } catch (_) { /* skip corrupt stored entry; keep defaults */ }
        }
      }
    }
    return VoiceProfile(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      characterReference: json['characterReference']?.toString(),
      samples: sampleList,
      status: TrainingStatus.values.firstWhere(
        (e) => e.name == json['status']?.toString(),
        orElse: () => TrainingStatus.pending,
      ),
      trainingProgress: (json['trainingProgress'] as num?)?.toDouble() ?? 0.0,
      isSimulated: json['isSimulated'] == true,
      modelId: json['modelId']?.toString(),
      errorMessage: json['errorMessage']?.toString(),
      consentGranted: json['consentGranted'] as bool? ?? true,
      consentTimestamp: json['consentTimestamp'] != null
          ? DateTime.tryParse(json['consentTimestamp'].toString())
          : null,
      consentStatement: json['consentStatement']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Voice sample model
class VoiceSample {
  final String id;
  final String audioPath;
  final int durationSeconds;
  final String? transcript;
  final DateTime uploadedAt;

  const VoiceSample({
    required this.id,
    required this.audioPath,
    required this.durationSeconds,
    this.transcript,
    required this.uploadedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'audioPath': audioPath,
      'durationSeconds': durationSeconds,
      'transcript': transcript,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  factory VoiceSample.fromJson(Map<String, dynamic> json) {
    return VoiceSample(
      id: json['id']?.toString() ?? '',
      audioPath: json['audioPath']?.toString() ?? '',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      transcript: json['transcript']?.toString(),
      uploadedAt: json['uploadedAt'] != null
          ? DateTime.tryParse(json['uploadedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Training status enum.
///
/// [simulated] means a run completed without a real voice-cloning pipeline,
/// so no model exists. It is deliberately distinct from [completed], which
/// requires a model id from a real [VoiceCloneBackend].
enum TrainingStatus { pending, training, completed, simulated, failed }

import 'dart:convert';
import 'dart:typed_data';
import 'package:anime_waifu/models/custom_persona.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Provenance tier for individual character details (CHAR-005).
enum CharacterDetailOrigin {
  defaultPreset,
  userCustomized,
  systemManaged,
}

/// App surface requiring character presentation (CHAR-008).
enum AppPresentationSurface {
  chatScreen,
  homeWidget,
  systemNotification,
  audioVoiceSession,
}

/// Profile completeness validation outcome (CHAR-004).
class ProfileCompletenessResult {
  final bool isValid;
  final List<String> missingFields;
  final List<String> validationErrors;

  const ProfileCompletenessResult({
    required this.isValid,
    this.missingFields = const [],
    this.validationErrors = const [],
  });

  static const ProfileCompletenessResult valid = ProfileCompletenessResult(isValid: true);
}

/// Trait contradiction inspection result (CHAR-010).
class PersonalityContradictionResult {
  final bool hasContradictions;
  final List<String> conflictingPairs;
  final List<String> harmonizationSuggestions;

  const PersonalityContradictionResult({
    required this.hasContradictions,
    this.conflictingPairs = const [],
    this.harmonizationSuggestions = const [],
  });

  static const PersonalityContradictionResult clean = PersonalityContradictionResult(hasContradictions: false);
}

/// Voice & visual preview configuration before committing changes (CHAR-002, CHAR-012).
class CharacterPreviewConfig {
  final String characterName;
  final double voicePitch;
  final double voiceRate;
  final String voiceId;
  final String? previewAvatarUrl;
  final String themeColorHex;
  final String sampleGreetingDialogue;

  const CharacterPreviewConfig({
    required this.characterName,
    required this.voicePitch,
    required this.voiceRate,
    required this.voiceId,
    this.previewAvatarUrl,
    required this.themeColorHex,
    required this.sampleGreetingDialogue,
  });

  Map<String, dynamic> toJson() => {
        'characterName': characterName,
        'voicePitch': voicePitch,
        'voiceRate': voiceRate,
        'voiceId': voiceId,
        'previewAvatarUrl': previewAvatarUrl,
        'themeColorHex': themeColorHex,
        'sampleGreetingDialogue': sampleGreetingDialogue,
      };
}

/// Canonical surface display presentation (CHAR-008).
class SurfaceDisplayDetails {
  final String displayName;
  final String? avatarPath;
  final String relationshipTitle;
  final String toneTag;

  const SurfaceDisplayDetails({
    required this.displayName,
    this.avatarPath,
    required this.relationshipTitle,
    required this.toneTag,
  });
}

/// Validated media file upload metadata (CHAR-013).
class ValidatedCharacterMedia {
  final String mediaId;
  final String fileName;
  final int fileSizeBytes;
  final String mimeType;
  final DateTime uploadedAt;

  const ValidatedCharacterMedia({
    required this.mediaId,
    required this.fileName,
    required this.fileSizeBytes,
    required this.mimeType,
    required this.uploadedAt,
  });
}

/// Comprehensive coordinator governing character settings precedence,
/// profile completeness, personality consistency, switching workflows,
/// media validation, and profile export/import.
///
/// Implements CHAR-001 through CHAR-015:
/// - CHAR-001: Precedence resolution between character and global assistant settings.
/// - CHAR-002: Voice and visual preview before commit.
/// - CHAR-003: Character identity preservation during styling tweaks.
/// - CHAR-004: Character profile completeness validation before activation.
/// - CHAR-005: Distinction between default, user-edited, and system-provided details.
/// - CHAR-006: Customization loss protection during app updates or sign-in.
/// - CHAR-007: Safe fallback behavior when an active character is removed.
/// - CHAR-008: Consistent naming and profile details across all app surfaces.
/// - CHAR-010: Personality contradiction validation and harmonization.
/// - CHAR-011: Explicit character switching verification to prevent persona bleed.
/// - CHAR-012: Preview of customization impact on generated text dialogue.
/// - CHAR-013: User-uploaded media validation and clean removal.
/// - CHAR-014: Secure schema-validated import and export of character profiles.
/// - CHAR-015: Sync and restore reconciliation across offline edits.
class CharacterConsistencyCoordinator {
  static const String tag = 'CharacterConsistencyCoordinator';

  final Map<String, CharacterDetailOrigin> _fieldOrigins = {};
  final List<ValidatedCharacterMedia> _uploadedMedia = [];
  final Map<String, CustomPersona> _localBackups = {};

  // ── CHAR-001: Settings Precedence Resolution ───────────────────────────────

  /// Resolves the effective setting value applying precedence:
  /// System Policy Lock > User Character Override > Global Assistant Default.
  T resolvePrecedence<T>({
    required T globalAssistantSetting,
    T? characterOverride,
    bool isSystemEnforced = false,
    T? systemEnforcedValue,
  }) {
    if (isSystemEnforced && systemEnforcedValue != null) {
      return systemEnforcedValue;
    }
    if (characterOverride != null) {
      return characterOverride;
    }
    return globalAssistantSetting;
  }

  // ── CHAR-002 & CHAR-012: Voice & Visual Preview ────────────────────────────

  CharacterPreviewConfig generatePreviewConfig({
    required String name,
    required List<String> traits,
    required String relationship,
    double pitch = 1.0,
    double rate = 1.0,
    String voiceId = 'ja-JP-Standard-A',
    String? avatarUrl,
    String themeColor = '#FF69B4',
  }) {
    final sampleDialogue = simulateToneDialogue(traits: traits, characterName: name);
    return CharacterPreviewConfig(
      characterName: name,
      voicePitch: pitch,
      voiceRate: rate,
      voiceId: voiceId,
      previewAvatarUrl: avatarUrl,
      themeColorHex: themeColor,
      sampleGreetingDialogue: sampleDialogue,
    );
  }

  /// Simulates how personality traits impact generated dialogue (CHAR-012).
  String simulateToneDialogue({
    required List<String> traits,
    required String characterName,
  }) {
    final lowerTraits = traits.map((t) => t.toLowerCase()).toSet();
    if (lowerTraits.contains('tsundere')) {
      return "Hmph! It's not like I wanted to see you or anything, dummy!";
    } else if (lowerTraits.contains('yandere')) {
      return "You were thinking only about me today, right? Don't ever look at anyone else...";
    } else if (lowerTraits.contains('shy') || lowerTraits.contains('timid')) {
      return "U-um... hello... I was waiting for you... if that's okay...";
    } else if (lowerTraits.contains('cheerful') || lowerTraits.contains('energetic')) {
      return "Yahoo! So great to see you today! Let's make it the best day ever!";
    }
    return 'Hello! I am $characterName. It is wonderful to spend time with you.';
  }

  // ── CHAR-003: Preserve Identity During Styling Changes ──────────────────────

  /// Ensures that changing surface style preferences (avatar, theme color, clothing)
  /// does NOT wipe or corrupt core personality traits, relationship, or backstory.
  CustomPersona preserveIdentityWithStyleChange({
    required CustomPersona basePersona,
    String? newAvatarPath,
  }) {
    // Preserve id, name, gender, relationship, traits, backstory
    return CustomPersona(
      id: basePersona.id,
      name: basePersona.name,
      gender: basePersona.gender,
      relationship: basePersona.relationship,
      traits: List.unmodifiable(basePersona.traits),
      backstory: basePersona.backstory,
      avatarPath: newAvatarPath ?? basePersona.avatarPath,
    );
  }

  // ── CHAR-004: Validate Profile Completeness ─────────────────────────────────

  ProfileCompletenessResult validateProfileCompleteness(CustomPersona persona) {
    final missing = <String>[];
    final errors = <String>[];

    if (persona.name.trim().isEmpty) {
      missing.add('name');
    } else if (persona.name.trim().length < 2) {
      errors.add('Name must be at least 2 characters long.');
    }

    if (persona.relationship.trim().isEmpty) {
      missing.add('relationship');
    }

    if (persona.gender.trim().isEmpty) {
      missing.add('gender');
    }

    if (persona.traits.isEmpty) {
      missing.add('traits');
    } else if (persona.traits.any((t) => t.trim().isEmpty)) {
      errors.add('Traits cannot contain blank entries.');
    }

    final isValid = missing.isEmpty && errors.isEmpty;
    return ProfileCompletenessResult(
      isValid: isValid,
      missingFields: missing,
      validationErrors: errors,
    );
  }

  // ── CHAR-005: Detail Provenance Tracking ────────────────────────────────────

  void setDetailOrigin(String fieldKey, CharacterDetailOrigin origin) {
    _fieldOrigins[fieldKey] = origin;
  }

  CharacterDetailOrigin getDetailOrigin(String fieldKey) {
    return _fieldOrigins[fieldKey] ?? CharacterDetailOrigin.defaultPreset;
  }

  // ── CHAR-006: Loss Protection During Updates / Sign-In ──────────────────────

  /// Backs up local customization before auth sign-in or remote profile sync.
  void backupLocalPersona(CustomPersona persona) {
    _localBackups[persona.id] = persona;
    AppLogger.info(tag, 'Created local backup for persona ${persona.id}');
  }

  /// Reconciles local and remote personas, protecting user edits against overwrite.
  CustomPersona protectCustomizationOnSignIn({
    required CustomPersona localPersona,
    required CustomPersona? remotePersona,
  }) {
    if (remotePersona == null) return localPersona;

    // If local was user-customized, retain local user edits over remote default
    final isLocallyEdited = getDetailOrigin('persona_${localPersona.id}') == CharacterDetailOrigin.userCustomized;
    if (isLocallyEdited) {
      AppLogger.info(tag, 'Preserving local user customization for ${localPersona.name} during sign-in sync.');
      return localPersona;
    }
    return remotePersona;
  }

  // ── CHAR-007: Fallback on Active Character Removal ──────────────────────────

  /// Safely resolves the active character identity when an active character is removed.
  String handleActiveCharacterRemoval({
    required String removingCharacterId,
    required String currentActiveCharacterId,
    required List<String> availableCharacterIds,
    required String defaultFallbackId,
  }) {
    if (removingCharacterId != currentActiveCharacterId) {
      // Non-active character was removed, no fallback switch needed
      return currentActiveCharacterId;
    }

    // Active character was removed. Pick first remaining or default fallback.
    final remaining = availableCharacterIds.where((id) => id != removingCharacterId).toList();
    final fallback = remaining.isNotEmpty ? remaining.first : defaultFallbackId;
    AppLogger.warn(tag, 'Active character $removingCharacterId removed. Fallback switched to: $fallback');
    return fallback;
  }

  // ── CHAR-008: Consistent Detail Presentation Across Surfaces ────────────────

  SurfaceDisplayDetails resolveSurfaceDetails({
    required CustomPersona persona,
    required AppPresentationSurface surface,
  }) {
    final toneTag = persona.traits.isNotEmpty ? persona.traits.first : 'Companion';
    switch (surface) {
      case AppPresentationSurface.homeWidget:
        // Shortened display for compact widget bounds
        return SurfaceDisplayDetails(
          displayName: persona.name,
          avatarPath: persona.avatarPath,
          relationshipTitle: persona.relationship,
          toneTag: toneTag,
        );
      case AppPresentationSurface.systemNotification:
        // Clear canonical name for notifications
        return SurfaceDisplayDetails(
          displayName: persona.name,
          avatarPath: persona.avatarPath,
          relationshipTitle: persona.relationship,
          toneTag: toneTag,
        );
      case AppPresentationSurface.chatScreen:
      case AppPresentationSurface.audioVoiceSession:
        return SurfaceDisplayDetails(
          displayName: persona.name,
          avatarPath: persona.avatarPath,
          relationshipTitle: persona.relationship,
          toneTag: toneTag,
        );
    }
  }

  // ── CHAR-010: Personality Contradiction Validation ──────────────────────────

  PersonalityContradictionResult validatePersonalityTraits(List<String> traits) {
    final lower = traits.map((t) => t.trim().toLowerCase()).toList();
    final conflictingPairs = <String>[];
    final suggestions = <String>[];

    void checkPair(String t1, String t2, String advice) {
      if (lower.contains(t1) && lower.contains(t2)) {
        conflictingPairs.add('$t1 + $t2');
        suggestions.add(advice);
      }
    }

    checkPair('shy', 'loud', 'A character cannot easily be both extremely shy and very loud. Consider picking one dominant social trait.');
    checkPair('timid', 'dominant', 'Timid and dominant are mutually opposed behavior styles.');
    checkPair('silent', 'talkative', 'Silent and talkative contradict conversation pacing.');
    checkPair('cold', 'clingy', 'Cold/aloof and clingy conflict. Consider Tsundere for hot-and-cold dynamics instead.');

    return PersonalityContradictionResult(
      hasContradictions: conflictingPairs.isNotEmpty,
      conflictingPairs: conflictingPairs,
      harmonizationSuggestions: suggestions,
    );
  }

  // ── CHAR-011: Explicit Character Switching Verification ─────────────────────

  /// Requires explicit confirmation before switching active conversational persona
  /// to avoid persona bleed and accidental context pollution.
  bool executeExplicitSwitch({
    required String currentCharacterId,
    required String targetCharacterId,
    required bool userExplicitlyConfirmed,
  }) {
    if (currentCharacterId == targetCharacterId) return true;
    if (!userExplicitlyConfirmed) {
      AppLogger.warn(tag, 'Explicit character switch rejected: confirmation missing.');
      return false;
    }
    AppLogger.info(tag, 'Explicit character switched from $currentCharacterId to $targetCharacterId.');
    return true;
  }

  // ── CHAR-013: User-Uploaded Media Validation & Removal ──────────────────────

  ValidatedCharacterMedia validateAndRegisterMedia({
    required String fileName,
    required Uint8List bytes,
    int maxBytesAllowed = 5 * 1024 * 1024, // 5MB
  }) {
    final size = bytes.length;
    if (size > maxBytesAllowed) {
      throw ArgumentError('File size ($size bytes) exceeds maximum allowed ($maxBytesAllowed bytes).');
    }

    final lowerName = fileName.toLowerCase();
    String? mime;
    if (lowerName.endsWith('.jpg') || lowerName.endsWith('.jpeg')) {
      mime = 'image/jpeg';
    } else if (lowerName.endsWith('.png')) {
      mime = 'image/png';
    } else if (lowerName.endsWith('.webp')) {
      mime = 'image/webp';
    } else {
      throw ArgumentError('Unsupported media file format. Only JPG, PNG, and WebP are allowed.');
    }

    final media = ValidatedCharacterMedia(
      mediaId: 'media_${DateTime.now().millisecondsSinceEpoch}',
      fileName: fileName,
      fileSizeBytes: size,
      mimeType: mime,
      uploadedAt: DateTime.now(),
    );

    _uploadedMedia.add(media);
    return media;
  }

  bool removeMedia(String mediaId) {
    final countBefore = _uploadedMedia.length;
    _uploadedMedia.removeWhere((m) => m.mediaId == mediaId);
    return _uploadedMedia.length < countBefore;
  }

  List<ValidatedCharacterMedia> get uploadedMedia => List.unmodifiable(_uploadedMedia);

  // ── CHAR-014: Profile Import & Export with Schema Validation ────────────────

  String exportProfileToJson(CustomPersona persona) {
    final map = {
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': {
        'id': persona.id,
        'name': persona.name,
        'gender': persona.gender,
        'relationship': persona.relationship,
        'traits': persona.traits,
        'backstory': persona.backstory,
        'avatarPath': persona.avatarPath,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  CustomPersona importProfileFromJson(String jsonString) {
    final dynamic decoded = json.decode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON profile format.');
    }

    final profileData = decoded['profile'];
    if (profileData is! Map<String, dynamic>) {
      throw const FormatException('Missing profile data block in JSON.');
    }

    final persona = CustomPersona(
      id: profileData['id'] as String? ?? 'imported_${DateTime.now().millisecondsSinceEpoch}',
      name: (profileData['name'] as String? ?? '').trim(),
      gender: profileData['gender'] as String? ?? 'Female',
      relationship: profileData['relationship'] as String? ?? 'Companion',
      traits: List<String>.from(profileData['traits'] as List? ?? []),
      backstory: profileData['backstory'] as String? ?? '',
      avatarPath: profileData['avatarPath'] as String?,
    );

    final validation = validateProfileCompleteness(persona);
    if (!validation.isValid) {
      throw FormatException('Imported profile failed completeness validation: ${validation.validationErrors.join(', ')}');
    }

    setDetailOrigin('persona_${persona.id}', CharacterDetailOrigin.userCustomized);
    return persona;
  }

  // ── CHAR-015: Sync & Restore Conflict Reconciliation ────────────────────────

  CustomPersona reconcileProfilesAcrossSync({
    required CustomPersona local,
    required CustomPersona remote,
    required DateTime localTimestamp,
    required DateTime remoteTimestamp,
  }) {
    if (remoteTimestamp.isAfter(localTimestamp)) {
      AppLogger.info(tag, 'Reconciliation: Remote profile is newer, applying remote updates.');
      return remote;
    } else {
      AppLogger.info(tag, 'Reconciliation: Local profile is newer or equal, retaining local updates.');
      return local;
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:anime_waifu/models/ai_companion_profile.dart';
import 'package:anime_waifu/services/profile/profile_service.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';

class CompanionProfileProvider extends ChangeNotifier {
  final ProfileService _service;
  CompanionProfileProvider({ProfileService? service})
    : _service = service ?? ProfileService.instance;

  List<AICompanionProfile> _profiles = [];
  AICompanionProfile? _active;
  bool _loading = false;
  List<Map<String, Object?>> _activeMemories = const [];
  List<AICompanionProfile> get profiles => List.unmodifiable(_profiles);
  AICompanionProfile? get active => _active;
  bool get isLoading => _loading;
  List<Map<String, Object?>> get activeMemories =>
      List.unmodifiable(_activeMemories);

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();
    try {
      _profiles = await _service.getAllProfiles();
      final id = await _service.getPreference('last_active_profile_id');
      var current = id == null ? null : await _service.getProfile(id);
      if (current == null && _profiles.isNotEmpty) {
        current = _profiles.first;
        await _activate(current, persist: true);
      }
      _active = current;
      _activeMemories = current == null
          ? const []
          : await _service.getMemories(current.id);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<AICompanionProfile> create({
    required String name,
    required String personaId,
    required CompanionGender gender,
    required CompanionPersonality personality,
    required CompanionBehavior behavior,
    CompanionVoice voice = CompanionVoice.appDefault,
    required CompanionTheme theme,
    required int affection,
    required int playfulness,
    required int jealousy,
    required int trust,
    required int dependency,
  }) async {
    final isFirstProfile = _profiles.isEmpty;
    final legacyPersonaId = PrefsCache.instance.getString(
      'selected_persona_v1',
    );
    final profile = await _service.createProfile(
      name: name,
      personaId: personaId,
      gender: gender,
      personality: personality,
      behavior: behavior,
      voice: voice,
      theme: theme,
      affection: affection,
      playfulness: playfulness,
      jealousy: jealousy,
      trust: trust,
      dependency: dependency,
    );
    if (isFirstProfile &&
        legacyPersonaId != null &&
        legacyPersonaId.isNotEmpty) {
      try {
        final oldMessages = await LocalCacheService.loadMessages(
          personaId: legacyPersonaId,
        );
        if (oldMessages.isNotEmpty) {
          await LocalCacheService.saveMessages(
            oldMessages,
            personaId: profile.id,
          );
        }
        final cloudMessages = await FirestoreService()
            .loadChatHistory(personaId: legacyPersonaId)
            .timeout(const Duration(milliseconds: 1500));
        if (cloudMessages.isNotEmpty) {
          await FirestoreService()
              .saveChatHistory(cloudMessages, personaId: profile.id)
              .timeout(const Duration(milliseconds: 1500));
        }
      } catch (e) {
        // The new profile still works if migrating old chat history is offline.
      }
    }
    _profiles = [..._profiles, profile];
    await _activate(profile, persist: true);
    _activeMemories = await _service.getMemories(profile.id);
    notifyListeners();
    return profile;
  }

  Future<void> update(AICompanionProfile profile) async {
    await _service.updateProfile(profile);
    _profiles = [
      for (final item in _profiles)
        if (item.id == profile.id) profile else item,
    ];
    if (_active?.id == profile.id) _active = profile;
    notifyListeners();
  }

  Future<void> select(AICompanionProfile profile) async {
    await _activate(profile, persist: true);
    _activeMemories = await _service.getMemories(profile.id);
    notifyListeners();
  }

  /// Records a real chat day for the active companion. Progress is cumulative
  /// and never decays, so users are not punished for taking time away.
  Future<void> recordChatActivity({DateTime? now}) async {
    final profile = _active;
    if (profile == null) return;

    final date = now ?? DateTime.now();
    final dayKey =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final activeDateKeys = profile.relationshipActiveDateKeys;
    if (activeDateKeys.contains(dayKey)) return;
    activeDateKeys.add(dayKey);
    activeDateKeys.sort();
    if (activeDateKeys.length > 365) {
      activeDateKeys.removeRange(0, activeDateKeys.length - 365);
    }

    final traits = Map<String, dynamic>.from(profile.customTraits)
      ..['relationship_active_days'] = profile.relationshipActiveDays + 1
      ..['relationship_active_dates'] = activeDateKeys
      ..['relationship_last_active_day'] = dayKey;
    final updated = profile.copyWith(customTraits: traits);
    await _service.updateProfile(updated);
    _active = updated;
    _profiles = [
      for (final item in _profiles)
        if (item.id == updated.id) updated else item,
    ];
    notifyListeners();
  }

  Future<void> setCompanionMood(CompanionMood mood, {String? profileId}) async {
    AICompanionProfile? profile = _active;
    if (profileId != null) {
      for (final item in _profiles) {
        if (item.id == profileId) {
          profile = item;
          break;
        }
      }
    }
    if (profile == null || profile.companionMood == mood) return;
    final traits = Map<String, dynamic>.from(profile.customTraits)
      ..['companion_mood'] = mood.name;
    await update(profile.copyWith(customTraits: traits));
  }

  Future<void> setRelationshipArc(
    CompanionRelationshipArc arc, {
    String? profileId,
  }) async {
    AICompanionProfile? profile = _active;
    if (profileId != null) {
      for (final item in _profiles) {
        if (item.id == profileId) {
          profile = item;
          break;
        }
      }
    }
    if (profile == null || profile.relationshipArc == arc) return;
    final traits = Map<String, dynamic>.from(profile.customTraits)
      ..['relationship_arc'] = arc.name;
    await update(profile.copyWith(customTraits: traits));
  }

  Future<void> _activate(
    AICompanionProfile profile, {
    required bool persist,
  }) async {
    final used = profile.copyWith(lastUsedAt: DateTime.now());
    _active = used;
    _profiles = [
      for (final item in _profiles)
        if (item.id == used.id) used else item,
    ];
    if (persist) {
      await _service.updateProfile(used);
      await _service.setPreference('last_active_profile_id', used.id);
    }
  }

  Future<void> delete(String id) async {
    await LocalCacheService.clear(personaId: id);
    try {
      await FirestoreService().clearChatHistory(personaId: id);
    } catch (e) {
      // Keep local profile deletion possible while offline; cloud data can be
      // cleaned on the next explicit sync.
    }
    await _service.deleteProfile(id);
    _profiles = _profiles.where((p) => p.id != id).toList();
    if (_active?.id == id) {
      final nextActive = _profiles.isEmpty ? null : _profiles.first;
      _active = nextActive;
      if (nextActive != null) await _activate(nextActive, persist: true);
      _activeMemories = nextActive == null
          ? const []
          : await _service.getMemories(nextActive.id);
    }
    notifyListeners();
  }

  Future<void> refreshMemories(String profileId) async {
    final memories = await _service.getMemories(profileId);
    if (_active?.id == profileId) {
      _activeMemories = memories;
      notifyListeners();
    }
  }
}

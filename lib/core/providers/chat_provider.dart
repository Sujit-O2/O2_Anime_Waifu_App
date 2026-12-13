import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import '../../models/chat_message.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// ChatProvider
///
/// Single source of truth for all chat-related state. The UI and
/// _ChatHomePageState methods read/write through this provider instead of
/// maintaining their own duplicate variables.
/// ─────────────────────────────────────────────────────────────────────────────
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/repositories/chat_storage_repository.dart';
import 'package:anime_waifu/core/repositories/persona_repository.dart';

class ChatProvider extends ChangeNotifier {
  final ChatStorageRepository _storageRepo;
  final PersonaRepository _personaRepo;

  ChatProvider({
    ChatStorageRepository? storageRepo,
    PersonaRepository? personaRepo,
  }) : _storageRepo = storageRepo ?? ChatStorageRepository(),
       _personaRepo = personaRepo ?? PersonaRepository();
  // ── Message lists ──────────────────────────────────────────────────────────
  // These expose the live backing lists on purpose: callers legitimately mutate
  // them in place (chat_home_page pin/unpin + edit, reaction_picker_sheet
  // reaction edits). Returning an unmodifiable copy broke those flows with
  // "Unsupported operation: Cannot add to an unmodifiable list".
  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => _messages;
  final List<ChatMessage> _pastMessages = [];
  List<ChatMessage> get pastMessages =>
      _pastMessages; // older messages from prev session
  final List<ChatMessage> _pinnedMessages = [];
  List<ChatMessage> get pinnedMessages => _pinnedMessages;

  // ── Busy / speaking state ──────────────────────────────────────────────────
  bool _isBusy = false;
  bool get isBusy => _isBusy;
  set isBusy(bool v) {
    if (_isBusy == v) return;
    _isBusy = v;
    notifyListeners();
  }

  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;
  set isSpeaking(bool v) {
    if (_isSpeaking == v) return;
    _isSpeaking = v;
    notifyListeners();
  }

  // ── Voice text (partial STT result shown as ghost bubble) ──────────────────
  String _currentVoiceText = '';
  String get currentVoiceText => _currentVoiceText;
  set currentVoiceText(String v) {
    if (_currentVoiceText == v) return;
    _currentVoiceText = v;
    notifyListeners();
  }

  // ── Pull-to-refresh counter ────────────────────────────────────────────────
  int _swipeCount = 0;
  int get swipeCount => _swipeCount;
  set swipeCount(int value) {
    if (_swipeCount == value) return;
    _swipeCount = value;
    notifyListeners();
  }

  // ── User message counter ───────────────────────────────────────────────────
  int userMessageCount = 0;

  // ── Chat search ────────────────────────────────────────────────────────────
  bool _isChatSearchActive = false;
  bool get isChatSearchActive => _isChatSearchActive;
  set isChatSearchActive(bool v) {
    if (_isChatSearchActive == v) return;
    _isChatSearchActive = v;
    notifyListeners();
  }

  String _chatSearchQuery = '';
  String get chatSearchQuery => _chatSearchQuery;
  set chatSearchQuery(String v) {
    if (_chatSearchQuery == v) return;
    _chatSearchQuery = v;
    notifyListeners();
  }

  // ── Quick reply chips ──────────────────────────────────────────────────────
  List<String> _quickReplies = [];
  List<String> get quickReplies => _quickReplies;
  set quickReplies(List<String> v) {
    _quickReplies = v;
    notifyListeners();
  }

  // ── Mood / sticker ────────────────────────────────────────────────────────
  String _currentMoodLabel = 'Happy 😊';
  String get currentMoodLabel => _currentMoodLabel;
  set currentMoodLabel(String v) {
    if (_currentMoodLabel == v) return;
    _currentMoodLabel = v;
    notifyListeners();
  }

  final String currentStickerEmotion = 'neutral';

  // ── Phase 2 prompt extras (personality + memory + context + jealousy) ──────
  String phase2PromptExtras = '';

  // ── Memory cache ───────────────────────────────────────────────────────────
  String cachedMemoryBlock = '';

  // ── Image attachment for vision ────────────────────────────────────────────
  File? _selectedImage;
  File? get selectedImage => _selectedImage;
  set selectedImage(File? v) {
    _selectedImage = v;
    notifyListeners();
  }

  // ── Custom rules / prompt overrides (loaded from Firestore) ────────────────
  String customRules = '';
  String waifuPromptOverride = '';

  // ── API key status ─────────────────────────────────────────────────────────
  String _apiKeyStatus = 'Checking...';
  String get apiKeyStatus => _apiKeyStatus;
  set apiKeyStatus(String v) {
    if (_apiKeyStatus == v) return;
    _apiKeyStatus = v;
    notifyListeners();
  }

  // ── Persona ────────────────────────────────────────────────────────────────
  String _selectedPersona = PrefsCache.isInitialized
      ? (PrefsCache.instance.getString('selected_persona_v1') ?? 'Default')
      : 'Default';
  String get selectedPersona => _selectedPersona;
  set selectedPersona(String v) {
    if (_selectedPersona == v) return;
    _selectedPersona = v;
    notifyListeners();
  }

  String? _activeCompanionProfileId;
  String get chatHistoryId => _activeCompanionProfileId ?? _selectedPersona;

  void setActiveCompanionProfile(String? profileId) {
    if (_activeCompanionProfileId == profileId) return;
    _activeCompanionProfileId = profileId;
    notifyListeners();
  }

  /// Canonical waifu id ('zero_two' | 'rem' | 'celty' | 'mikasa').
  String get waifuId => WaifuProfiles.normalize(_selectedPersona);

  /// Full re-skin profile for the active persona.
  WaifuProfile get waifu => _personaRepo.getWaifuById(_selectedPersona);

  // ── Sleep mode ─────────────────────────────────────────────────────────────
  bool _sleepModeEnabled = false;
  bool get sleepModeEnabled => _sleepModeEnabled;
  set sleepModeEnabled(bool v) {
    if (_sleepModeEnabled == v) return;
    _sleepModeEnabled = v;
    notifyListeners();
  }

  bool get isSleepTime {
    if (!_sleepModeEnabled) return false;
    final now = DateTime.now();
    return now.hour >= 0 && now.hour < 7;
  }

  // ── Notification state ─────────────────────────────────────────────────────
  List<Map<String, String>> notifHistory = [];
  bool hasUnreadNotifs = false;
  bool showInAppNotif = false;
  String inAppNotifText = '';

  // ── Idle / proactive timers state ──────────────────────────────────────────
  bool idleTimerEnabled = true;
  bool idleBlockedUntilUserMessage = false;
  int idleConsumedAtUserMessageCount = -1;
  int idleDurationSeconds = 600;
  int proactiveIntervalSeconds = 1800; // 30 min — battery optimized
  bool proactiveEnabled = true;
  bool proactiveRandomEnabled = true;

  /// Restore persisted idle/proactive/persona/sleep settings from disk.
  /// Called once at provider creation via `ChatProvider()..loadPersistedState()`.
  Future<void> loadPersistedState() async {
    try {
      final state = await _storageRepo.loadChatPersistedState();
      idleTimerEnabled = state['idle_timer_enabled'] as bool;
      idleDurationSeconds = state['idle_duration_seconds'] as int;
      proactiveIntervalSeconds = state['proactive_interval_seconds'] as int;
      proactiveEnabled = state['proactive_enabled'] as bool;
      proactiveRandomEnabled = state['proactive_random_enabled'] as bool;
      _selectedPersona = state['selected_persona_v1'] as String;
      _sleepModeEnabled = state['sleep_mode_enabled_v1'] as bool;
      notifyListeners();
    } catch (e, st) {
      AppLogger.error('ChatProvider', 'Failed to load persisted state', e, st);
    }
  }

  // ── Convenience: add a message and notify ──────────────────────────────────
  void addMessage(ChatMessage msg) {
    _messages.add(msg);
    notifyListeners();
  }

  void clearMessages() {
    _messages.clear();
    _pastMessages.clear();
    _pinnedMessages.clear();
    userMessageCount = 0;
    notifyListeners();
  }

  /// Reloads chat messages for [historyId] (or current [chatHistoryId]).
  /// Clears in-memory messages and loads history from Firestore / LocalCacheService.
  Future<void> reloadChatHistory({String? historyId}) async {
    final targetId = historyId ?? chatHistoryId;
    _messages.clear();
    _pastMessages.clear();
    _pinnedMessages.clear();
    userMessageCount = 0;

    List<ChatMessage> saved = [];
    try {
      saved = await FirestoreService()
          .loadChatHistory(personaId: targetId)
          .timeout(const Duration(milliseconds: 1500));
      if (saved.isEmpty) {
        final local = await LocalCacheService.loadMessages(personaId: targetId);
        if (local.isNotEmpty) {
          saved = local;
          unawaited(
            FirestoreService().saveChatHistory(saved, personaId: targetId),
          );
        }
      } else {
        unawaited(LocalCacheService.saveMessages(saved, personaId: targetId));
      }
    } catch (e) {
      try {
        saved = await LocalCacheService.loadMessages(personaId: targetId);
      } catch (_) {
        // best-effort: failure is non-critical
      }
    }

    const recentLimit = 40;
    if (saved.length > recentLimit) {
      _pastMessages.addAll(saved.sublist(0, saved.length - recentLimit));
      _messages.addAll(saved.sublist(saved.length - recentLimit));
    } else {
      _messages.addAll(saved);
    }
    notifyListeners();
  }

  /// Remove messages by ID from both active and past lists.
  void deleteMessages(Set<String> idsToDelete) {
    _messages.removeWhere((m) => idsToDelete.contains(m.id));
    _pastMessages.removeWhere((m) => idsToDelete.contains(m.id));
    _pinnedMessages.removeWhere((m) => idsToDelete.contains(m.id));
    notifyListeners();
  }

  void insertPastMessages() {
    if (_pastMessages.isNotEmpty) {
      _messages.insertAll(0, _pastMessages);
      _pastMessages.clear();
      swipeCount = 0;
      notifyListeners();
    }
  }

  /// Remove the attached image.
  void removeSelectedImage() {
    _selectedImage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _messages.clear();
    _pastMessages.clear();
    _pinnedMessages.clear();
    _selectedImage = null;
    super.dispose();
  }
}

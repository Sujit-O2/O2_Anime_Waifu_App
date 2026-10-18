import 'package:flutter/foundation.dart' show ChangeNotifier, kDebugMode;
import 'package:anime_waifu/core/services/achievement_guard.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

export 'package:anime_waifu/widgets/achievement_badge.dart'
    show AchievementBadge;

/// Achievement definitions — all badge IDs that can be unlocked.
class AchievementDef {
  final String id;
  final String title;
  final String emoji;
  final String description;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.emoji,
    required this.description,
  });
}

/// Service for loading and displaying earned achievement badges.
///
/// This is the ONE source of truth for badges: the catalogue below plus the
/// `badges` field on `achievements/{uid}`. Every unlock in the app funnels
/// through [unlock], which is the only place [AchievementGuard] is consulted,
/// and [FirestoreService.unlockAchievement] delegates here so no call site can
/// sidestep the allow-list or the burst throttle.
class AchievementsService extends ChangeNotifier {
  static final AchievementsService instance = AchievementsService._internal();

  List<String> _unlocked = [];
  List<String> get unlocked => _unlocked;

  late final Future<void> _ready;
  Future<void> get ready => _ready;

  AchievementsService._internal() {
    // AL10: allow-list known badge ids for the client-side guard.
    AchievementGuard.registerCatalog(all.map((d) => d.id));
    _ready = load();
  }

  Future<void> load() async {
    _unlocked = await FirestoreService().loadAchievements();
    notifyListeners();
    await _grantDerivedBadges();
  }

  bool isUnlocked(String id) => _unlocked.contains(id);

  /// Unlock an achievement and notify listeners.
  ///
  /// AL10: the request passes through [AchievementGuard] (unknown ids and
  /// unlock bursts are rejected locally). Authoritative scoring must move to
  /// Cloud Functions — see the rules snippet in `achievement_guard.dart`.
  ///
  /// When the guard rejects the request the unlock is DROPPED, not queued or
  /// retried. Every badge in the catalogue is a monotonic threshold that the
  /// owning service re-evaluates on its next natural event (the next
  /// `addPoints`, the next chat save, the next `load()`), so a dropped unlock is
  /// granted by the following evaluation. Queueing instead would let a
  /// scripted unlock-all burst grow an unbounded backlog of writes and would
  /// also risk the same drop for a genuinely new badge.
  Future<bool> unlock(String id) async {
    // A redundant request must not spend burst budget: it would let a caller
    // that re-asserts 5 already-owned badges starve a real unlock for a minute.
    if (_unlocked.contains(id)) return false;
    if (_unlocked.isEmpty) {
      try {
        await _ready;
      } catch (e, st) {
        AppLogger.warn('Achievements', 'await ready failed: $e', e, st);
      }
      if (_unlocked.contains(id)) return false;
    }
    return _unlockNow(id);
  }

  /// Guard + write, assuming the in-memory list is already up to date.
  Future<bool> _unlockNow(String id) async {
    if (!AchievementGuard.check(id)) return false;
    final wasNew = await FirestoreService().writeAchievementUnlock(id);
    if (wasNew) {
      _unlocked = List<String>.of(_unlocked)..add(id);
      notifyListeners();
    }
    return wasNew;
  }

  /// Badges whose only possible signal is data already persisted elsewhere.
  ///
  /// Re-evaluated on every [load] so a threshold that was crossed while
  /// offline — or whose unlock was dropped by the rate limiter — is granted on
  /// the next read rather than being lost forever.
  Future<void> _grantDerivedBadges() async {
    try {
      final profile = await FirestoreService().loadProfile();
      final raw = profile['anniversaryDate']?.toString() ?? '';
      final start = DateTime.tryParse(raw);
      if (start != null && DateTime.now().difference(start).inDays >= 30) {
        await _unlockNow('anniversary_1');
      }
    } catch (e, st) {
      AppLogger.warn('Achievements', 'anniversary badge check failed: $e', e, st);
    }
  }

  // ── All defined achievements ───────────────────────────────────────────────

  static const List<AchievementDef> all = [
    AchievementDef(
      id: 'first_message',
      title: 'First Words',
      emoji: '💬',
      description: 'Send your first message to Zero Two',
    ),
    AchievementDef(
      id: 'chat_100',
      title: '100 Chats',
      emoji: '🏆',
      description: 'Send 100 messages total',
    ),
    AchievementDef(
      id: 'first_100_pts',
      title: 'Getting Closer',
      emoji: '💕',
      description: 'Reach 100 affection points',
    ),
    AchievementDef(
      id: '500_pts',
      title: 'Sweet Bond',
      emoji: '💖',
      description: 'Reach 500 affection points',
    ),
    AchievementDef(
      id: '1000_pts',
      title: 'Unbreakable',
      emoji: '💞',
      description: 'Reach 1,000 affection points',
    ),
    AchievementDef(
      id: '7_day_streak',
      title: 'Weekly Loyal',
      emoji: '🔥',
      description: 'Chat 7 days in a row',
    ),
    AchievementDef(
      id: '30_day_streak',
      title: 'Monthly Devotion',
      emoji: '♾️',
      description: 'Chat 30 days in a row',
    ),
    AchievementDef(
      id: 'first_memory_saved',
      title: 'Never Forgotten',
      emoji: '🧠',
      description: 'First memory fact saved',
    ),
    AchievementDef(
      id: 'first_custom_quest',
      title: 'Quest Creator',
      emoji: '🎯',
      description: 'Create your first custom quest',
    ),
    AchievementDef(
      id: 'all_daily_quests',
      title: 'Perfect Day',
      emoji: '✅',
      description: 'Complete all daily quests in one day',
    ),
    AchievementDef(
      id: 'first_secret_note',
      title: 'Secret Keeper',
      emoji: '🔒',
      description: 'Write your first secret note',
    ),
    AchievementDef(
      id: 'mood_7_entries',
      title: 'Mood Tracker',
      emoji: '😊',
      description: 'Log your mood 7 times',
    ),
    AchievementDef(
      id: 'anniversary_1',
      title: 'One Month Together',
      emoji: '🎂',
      description: 'Use the app for 30 days',
    ),
  ];

  static AchievementDef? getById(String id) {
    try {
      return all.firstWhere((a) => a.id == id);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[Achievements] getById failed: $e');
      return null;
    }
  }
}

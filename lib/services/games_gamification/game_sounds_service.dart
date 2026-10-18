import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// 🎮 COMPREHENSIVE GAME SOUNDS SERVICE
/// All sound effects for battles, achievements, events, raids, tournaments, guilds, and mini-games
/// Uses HapticFeedback + AudioPlayer for maximum compatibility
class GameSoundsService {
  GameSoundsService._();
  static final GameSoundsService instance = GameSoundsService._();

  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _bgmPlayer = AudioPlayer();

  /// In-memory mirror of [PrefsKeys.gameAudioEnabled].
  ///
  /// Previously a hard-coded `true` with a `setSoundEnabled` that had zero
  /// production callers, so a player who had muted the app still got arcade
  /// music (GAME-014). The default is still `true` — a silent arcade is more
  /// surprising than a loud one — but it is now *persisted* and *reachable*.
  bool _soundEnabled = true;
  bool _isInitialized = false;
  String? _currentBgm;

  /// Backs [setSoundEnabled] and [syncFromPrefs]. Injectable so tests can drive
  /// the service without a live `SharedPreferences` instance.
  static SharedPreferences Function()? prefsResolver;

  /// Reads the persisted audio preference into the in-memory mirror.
  ///
  /// Safe to call repeatedly and before `PrefsCache` is up: if prefs are
  /// unavailable the current value is left alone rather than being flipped to
  /// a default, so a failed read cannot silently unmute a muted player.
  void syncFromPrefs() {
    final prefs = _resolvePrefs();
    if (prefs == null) return;
    _soundEnabled = prefs.getBool(PrefsKeys.gameAudioEnabled) ?? true;
    if (!_soundEnabled) {
      unawaited(stopBackgroundMusic());
    }
  }

  static SharedPreferences? _resolvePrefs() {
    final resolver = prefsResolver;
    if (resolver != null) return resolver();
    try {
      return PrefsCache.instance;
    } on StateError {
      return null;
    }
  }

  /// Initialize audio players with proper configuration
  Future<void> initialize() async {
    if (_isInitialized) return;
    syncFromPrefs();
    try {
      await _bgmPlayer.setLoopMode(LoopMode.one);
      await _bgmPlayer.setVolume(0.6);
      await _player.setVolume(0.8);
      _isInitialized = true;
      if (kDebugMode) AppLogger.debug('Auto', '[GameSounds] ✅ Initialized');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[GameSounds] ❌ Init error: $e');
    }
  }

  /// ===== BASIC UI SOUNDS (Tap, Navigation) =====
  Future<void> playTap() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('tap');
  }

  Future<void> playCorrect() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('correct');
  }

  Future<void> playWrong() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('wrong');
  }

  Future<void> playSpin() async {
    HapticGate.run(HapticFeedback.selectionClick);
    await _tryPlay('spin');
  }

  Future<void> playReveal() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('reveal');
  }

  /// ===== BATTLE SYSTEM SOUNDS =====
  Future<void> playBattleHit() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('battle_hit');
  }

  Future<void> playEnemyAttack() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('enemy_attack');
  }

  Future<void> playCriticalHit() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('critical_hit');
  }

  Future<void> playBattleVictory() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('battle_victory');
  }

  Future<void> playBattleDefeat() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('battle_defeat');
  }

  Future<void> playBlock() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('block');
  }

  Future<void> playSpecialAbility() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('special_ability');
  }

  Future<void> playMagic() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('magic');
  }

  /// ===== ACHIEVEMENT & REWARD SOUNDS =====
  Future<void> playAchievementUnlocked() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('achievement_unlocked');
  }

  Future<void> playLevelUp() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('level_up');
  }

  Future<void> playRewardCollect() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('reward_collect');
  }

  Future<void> playTreasureFound() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('treasure_found');
  }

  /// ===== SEASONAL EVENTS & GACHA =====
  Future<void> playGachaPull() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('gacha_pull');
  }

  Future<void> playGachaLegendary() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('gacha_legendary');
  }

  Future<void> playEventStart() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('event_start');
  }

  Future<void> playEventComplete() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('event_complete');
  }

  Future<void> playBattlePassTier() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('battle_pass_tier');
  }

  /// ===== TOURNAMENT & RANKED =====
  Future<void> playTournamentStart() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('tournament_start');
  }

  Future<void> playTournamentWin() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('tournament_win');
  }

  Future<void> playTournamentChampion() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('tournament_champion');
  }

  Future<void> playRankUp() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('rank_up');
  }

  /// ===== GUILD & TEAM SOUNDS =====
  Future<void> playGuildWarStart() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('guild_war_start');
  }

  Future<void> playGuildWarVictory() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('guild_war_victory');
  }

  Future<void> playGuildMemberJoined() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('guild_member_joined');
  }

  Future<void> playTreasuryDeposit() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('treasury_deposit');
  }

  Future<void> playGuildPerkUnlocked() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('guild_perk_unlocked');
  }

  /// ===== RAID SOUNDS =====
  Future<void> playRaidStart() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('raid_start');
  }

  Future<void> playRaidBossAppear() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('raid_boss_appear');
  }

  Future<void> playRaidComplete() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('raid_complete');
  }

  Future<void> playRaidTreasure() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('raid_treasure');
  }

  /// ===== MINI-GAME SOUNDS =====
  Future<void> playMiniGameWin() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('mini_game_win');
  }

  Future<void> playMiniGameLose() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('mini_game_lose');
  }

  Future<void> playMiniGameRound() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('mini_game_round');
  }

  /// ===== COMBO & STREAK SOUNDS =====
  Future<void> playCombo() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('combo');
  }

  Future<void> playComboBurst() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('combo_burst');
  }

  Future<void> playStreakBonus() async {
    HapticGate.run(HapticFeedback.mediumImpact);
    await _tryPlay('streak_bonus');
  }

  /// ===== GENERAL NOTIFICATIONS =====
  Future<void> playAlert() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('alert');
  }

  Future<void> playNotification() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('notification');
  }

  Future<void> playAffectionIncrease() async {
    HapticGate.run(HapticFeedback.lightImpact);
    await _tryPlay('affection_increase');
  }

  Future<void> playAffectionDecrease() async {
    HapticGate.run(HapticFeedback.heavyImpact);
    await _tryPlay('affection_decrease');
  }

  /// ===== BACKGROUND MUSIC =====
  /// Play looping background music for games
  Future<void> playBackgroundMusic(String bgmAsset) async {
    if (!_soundEnabled) return;

    // Initialize if needed
    if (!_isInitialized) await initialize();

    if (_currentBgm == bgmAsset) return;

    try {
      await _bgmPlayer.stop();
      await _bgmPlayer.setLoopMode(LoopMode.one);

      // Try the provided path first
      try {
        await _bgmPlayer.setAsset('assets/$bgmAsset');
        await _bgmPlayer.play();
        _currentBgm = bgmAsset;
        if (kDebugMode)
          AppLogger.debug('Auto', '[GameSounds] 🎵 Playing BGM: $bgmAsset');
      } catch (e) {
        // If it fails and was .mp3, try .wav
        if (bgmAsset.endsWith('.mp3')) {
          final wavAsset = bgmAsset.replaceAll('.mp3', '.wav');
          await _bgmPlayer.setAsset('assets/$wavAsset');
          await _bgmPlayer.play();
          _currentBgm = bgmAsset;
        } else if (bgmAsset.endsWith('.wav')) {
          final mp3Asset = bgmAsset.replaceAll('.wav', '.mp3');
          await _bgmPlayer.setAsset('assets/$mp3Asset');
          await _bgmPlayer.play();
          _currentBgm = bgmAsset;
        } else {
          rethrow;
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[GameSounds] ❌ Failed to play BGM $bgmAsset: $e',
        );
    }
  }

  /// Stop background music
  Future<void> stopBackgroundMusic() async {
    try {
      await _bgmPlayer.stop();
      _currentBgm = null;
      if (kDebugMode) AppLogger.debug('Auto', '[GameSounds] ⏹️ Stopped BGM');
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GameSounds] Failed to stop BGM: $e');
    }
  }

  /// Pause background music
  Future<void> pauseBackgroundMusic() async {
    try {
      await _bgmPlayer.pause();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GameSounds] Failed to pause BGM: $e');
    }
  }

  /// Resume background music
  Future<void> resumeBackgroundMusic() async {
    try {
      await _bgmPlayer.play();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GameSounds] Failed to resume BGM: $e');
    }
  }

  /// ===== CONTROLS =====
  bool get soundEnabled => _soundEnabled;

  /// Whether background music is currently looping.
  bool get isBackgroundMusicPlaying => _currentBgm != null;

  /// Turns game audio on or off and **persists** the choice.
  ///
  /// Returns `false` (leaving the previous state untouched) when prefs are
  /// unavailable, so a failed write can never report success it did not
  /// achieve.
  Future<bool> setSoundEnabled(bool enabled) async {
    final prefs = _resolvePrefs();
    if (prefs != null) {
      final wrote = await prefs.setBool(PrefsKeys.gameAudioEnabled, enabled);
      if (!wrote) return false;
    }
    _soundEnabled = enabled;
    if (!enabled) {
      await stopBackgroundMusic();
    }
    return true;
  }

  /// Internal: Play an audio asset by name (bundled sounds are `.ogg` only —
  /// `tool/asset_manifest.dart audit` enforces the shipped audio formats, so
  /// there is no second extension to fall back to).
  Future<void> _tryPlay(String name) async {
    if (!_soundEnabled) return;

    // Initialize if needed
    if (!_isInitialized) await initialize();

    try {
      await _player.setAsset('assets/sounds/$name.ogg');
      await _player.play();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Auto', '[GameSounds] Failed to play $name: $e');
      }
    }
  }

  /// Play sound with custom duration
  Future<void> playCustom(String assetPath) async {
    if (!_soundEnabled) return;
    if (!_isInitialized) await initialize();

    try {
      await _player.setAsset('assets/$assetPath');
      await _player.play();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GameSounds] Failed to play custom sound: $e');
    }
  }

  /// Stop current sound
  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[GameSounds] Failed to stop sound: $e');
    }
  }

  /// Dispose audio players
  Future<void> dispose() async {
    try {
      await _player.dispose();
      await _bgmPlayer.dispose();
      _isInitialized = false;
      if (kDebugMode) AppLogger.debug('Auto', '[GameSounds] 🗑️ Disposed');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[GameSounds] Dispose error: $e');
    }
  }
}

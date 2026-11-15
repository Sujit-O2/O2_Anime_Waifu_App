import 'dart:async';

import 'package:anime_waifu/core/platform/device_integration_coordinator.dart';
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:just_audio/just_audio.dart';

/// FEAT-VOX-007 — Smart Audio Ducking.
///
/// A small registry of duckable players. When the waifu speaks (TTS via
/// [VoiceResponseService]) every registered player is ducked to
/// [duckFactor] of its captured base volume; when speech stops the base
/// volumes are restored. It also exposes [pauseAll]/[resumeAll] for
/// call interruption and a [handleAudioFocusChange] bridge so
/// [DeviceIntegrationCoordinator.handleAudioFocusChange] finally has a
/// caller.
///
/// Player type note: this app does not depend on the `audioplayers`
/// package (only a stale `.bak` file references it). The `AudioPlayer`
/// used by lofi radio, the ambient mixer, and the music service is
/// `just_audio`'s. The registry therefore works against the
/// [DuckablePlayer] interface and ships a [JustAudioDuckablePlayer]
/// adapter; any other player backend can be adapted in a few lines.
///
/// Call interruption note: the native `CallMonitorService`
/// (android/.../CallMonitorService.kt) detects RINGING/OFFHOOK/IDLE
/// internally but only forwards a `missed_call` event to Dart — via
/// `CallMonitorBridge` → `Bridge.sendMissedCallEvent` → the
/// `com.o2launcher/bridge_events` EventChannel (see
/// `AndroidBridge.events`) — *after* the call has ended. There is no
/// MethodChannel/EventChannel carrying live call state (ringing /
/// offhook / idle) to Dart today, so audio cannot be paused at call
/// *start* from Dart alone. [pauseAll]/[resumeAll] and
/// [onCallStateChanged] are therefore public API for a future native
/// `call_state` bridge event; [bindCallInterruption] already wires
/// such an event if/when native emits one, and deliberately ignores
/// `missed_call` (which arrives post-call, when pausing would be
/// pointless and would fight the auto-reply flow).
abstract class DuckablePlayer {
  /// Current volume in the 0.0–1.0 range.
  double get volume;

  /// Whether the player is currently playing.
  bool get isPlaying;

  Future<void> setVolume(double volume);
  Future<void> pause();
  Future<void> play();
}

/// Adapter for `just_audio`'s [AudioPlayer] — the player type used by
/// [LofiRadioPage], the ambient mixer, and `MusicPlayerService`.
/// Equality is by the wrapped player so registering the same underlying
/// player twice is a no-op.
class JustAudioDuckablePlayer implements DuckablePlayer {
  JustAudioDuckablePlayer(this.player);

  final AudioPlayer player;

  @override
  double get volume => player.volume;

  @override
  bool get isPlaying => player.playing;

  @override
  Future<void> setVolume(double volume) => player.setVolume(volume);

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> play() => player.play();

  @override
  bool operator ==(Object other) =>
      other is JustAudioDuckablePlayer && other.player == player;

  @override
  int get hashCode => player.hashCode;
}

class _Entry {
  _Entry(this.player, this.label);

  final DuckablePlayer player;
  final String label;

  /// Volume captured at duck time; restored by [AudioDuckingService.restore].
  double? baseVolume;

  /// Whether this player was playing when [pauseAll] ran.
  bool wasPlayingBeforePause = false;
}

/// Registry + ducking policy. Pure registry logic (register / duck /
/// restore / pause / resume) needs no platform channels and is unit
/// tested with fake [DuckablePlayer]s.
class AudioDuckingService {
  AudioDuckingService();

  static final AudioDuckingService instance = AudioDuckingService();

  /// Default duck level: 25% of the base volume.
  static const double defaultDuckFactor = 0.25;

  final Map<DuckablePlayer, _Entry> _entries = {};

  bool _ducked = false;
  double _duckFactor = defaultDuckFactor;
  bool _pausedByService = false;
  bool _voiceHooksAttached = false;
  int _voiceHookRefs = 0;
  void Function(String text)? _previousOnSpeakStarted;
  void Function()? _previousOnSpeakStopped;

  /// Number of currently registered players.
  int get registeredCount => _entries.length;

  /// Whether all registered players are currently ducked.
  bool get isDucked => _ducked;

  // ── Registry ──────────────────────────────────────────────────────────

  /// Registers [player]. Registering the same player twice is a no-op.
  /// If players are currently ducked, the new player is ducked
  /// immediately so it never leaks at full volume.
  void register(DuckablePlayer player, {String label = ''}) {
    if (_entries.containsKey(player)) return;
    final entry = _Entry(player, label.isEmpty ? 'player' : label);
    _entries[player] = entry;
    if (_ducked) {
      entry.baseVolume = player.volume;
      unawaited(_safeSetVolume(entry, player.volume * _duckFactor));
    }
  }

  /// Convenience for `just_audio` players (lofi / ambient / music).
  void registerJustAudio(AudioPlayer player, {String label = ''}) {
    register(JustAudioDuckablePlayer(player), label: label);
  }

  /// Removes [player] from the registry. If it was ducked, its ducked
  /// volume is left as-is (the owner is disposing it); unregistering an
  /// unknown player is a no-op.
  void unregister(DuckablePlayer player) {
    _entries.remove(player);
  }

  /// Convenience for `just_audio` players.
  void unregisterJustAudio(AudioPlayer player) {
    unregister(JustAudioDuckablePlayer(player));
  }

  bool isRegistered(DuckablePlayer player) => _entries.containsKey(player);

  // ── Duck / restore ────────────────────────────────────────────────────

  /// Lowers every registered player to [factor] (default 0.25) of the
  /// volume it had when first ducked. Idempotent while already ducked,
  /// so a second speaker-start cannot compound the duck.
  Future<void> duckAll({double factor = defaultDuckFactor}) async {
    if (_ducked) return;
    final clamped = factor.clamp(0.0, 1.0);
    _duckFactor = clamped;
    _ducked = true;
    for (final entry in _entries.values) {
      final base = entry.baseVolume ?? entry.player.volume;
      entry.baseVolume = base;
      await _safeSetVolume(entry, base * clamped);
    }
    AppLogger.debug(
      'AudioDucking',
      'ducked ${_entries.length} player(s) to ${(clamped * 100).round()}%',
    );
  }

  /// Restores every ducked player to the volume captured at duck time.
  /// Safe to call when not ducked.
  Future<void> restore() async {
    if (!_ducked) return;
    _ducked = false;
    for (final entry in _entries.values) {
      final base = entry.baseVolume;
      if (base != null) await _safeSetVolume(entry, base);
      entry.baseVolume = null;
    }
    AppLogger.debug('AudioDucking', 'restored ${_entries.length} player(s)');
  }

  // ── Pause / resume (call interruption) ────────────────────────────────

  /// Pauses every registered player that is currently playing and
  /// remembers which ones were playing so [resumeAll] only resumes
  /// those. Safe to call repeatedly.
  Future<void> pauseAll() async {
    if (_pausedByService) return;
    _pausedByService = true;
    for (final entry in _entries.values) {
      entry.wasPlayingBeforePause = entry.player.isPlaying;
      if (entry.wasPlayingBeforePause) {
        try {
          await entry.player.pause();
        } catch (e, st) {
          AppLogger.debug(
            'AudioDucking',
            'pause ${entry.label} failed: $e',
            e,
            st,
          );
        }
      }
    }
    AppLogger.debug('AudioDucking', 'pauseAll: ${_entries.length} player(s)');
  }

  /// Resumes only the players [pauseAll] paused. Safe to call when
  /// nothing was paused.
  Future<void> resumeAll() async {
    if (!_pausedByService) return;
    _pausedByService = false;
    for (final entry in _entries.values) {
      if (entry.wasPlayingBeforePause) {
        try {
          await entry.player.play();
        } catch (e, st) {
          AppLogger.debug(
            'AudioDucking',
            'resume ${entry.label} failed: $e',
            e,
            st,
          );
        }
      }
      entry.wasPlayingBeforePause = false;
    }
    AppLogger.debug('AudioDucking', 'resumeAll: ${_entries.length} player(s)');
  }

  /// Public entry point for call-state changes. Callers (today: manual
  /// wiring / future native bridge) invoke this when a call starts or
  /// ends: `onCallStateChanged(true)` pauses everything,
  /// `onCallStateChanged(false)` resumes what was paused.
  Future<void> onCallStateChanged(bool callActive) async {
    if (callActive) {
      await pauseAll();
    } else {
      await resumeAll();
    }
  }

  /// Subscribes to a stream of native bridge events and reacts to a
  /// future `call_state` event carrying `{'active': bool}`. Ignores
  /// `missed_call` (post-call) and all other event types. Returns a
  /// subscription the caller can cancel.
  StreamSubscription<Map<String, dynamic>> bindCallInterruption(
    Stream<Map<String, dynamic>> events,
  ) {
    return events.listen((event) {
      if (event['type'] == 'call_state') {
        final active = event['active'] == true;
        unawaited(onCallStateChanged(active));
      }
    });
  }

  /// Bridges [DeviceIntegrationCoordinator.handleAudioFocusChange]:
  /// transient-can-duck → duck, transient/permanent loss → pause,
  /// gain → restore + resume. This is a caller for the coordinator's
  /// previously orphaned audio-focus handler.
  void handleAudioFocusChange(AudioFocusState state) {
    DeviceIntegrationCoordinator.instance.handleAudioFocusChange(
      state,
      onDuckVolume: () => unawaited(duckAll()),
      onPauseAudio: () => unawaited(pauseAll()),
      onResumeAudio: () {
        unawaited(restore());
        unawaited(resumeAll());
      },
    );
  }

  // ── Voice hooks ───────────────────────────────────────────────────────

  /// Hooks [VoiceResponseService.instance.onSpeakStarted] /
  /// `onSpeakStopped` so registered players duck while the waifu talks
  /// and restore when she stops. Any previously installed callbacks
  /// (e.g. the VRM lip-sync overlay) are chained, not replaced.
  /// Reference-counted: multiple pages may attach, hooks are installed
  /// on the first attach and removed on the last [detachVoiceHooks].
  void attachVoiceHooks() {
    _voiceHookRefs++;
    if (_voiceHooksAttached) return;
    _voiceHooksAttached = true;
    final voice = VoiceResponseService.instance;
    _previousOnSpeakStarted = voice.onSpeakStarted;
    _previousOnSpeakStopped = voice.onSpeakStopped;
    final previousStarted = _previousOnSpeakStarted;
    final previousStopped = _previousOnSpeakStopped;
    voice.onSpeakStarted = (text) {
      previousStarted?.call(text);
      unawaited(duckAll());
    };
    voice.onSpeakStopped = () {
      previousStopped?.call();
      unawaited(restore());
    };
    AppLogger.debug('AudioDucking', 'voice hooks attached');
  }

  /// Restores the voice callbacks that were installed before
  /// [attachVoiceHooks] and restores ducked volumes.
  void detachVoiceHooks() {
    if (_voiceHookRefs > 0) _voiceHookRefs--;
    if (_voiceHookRefs > 0 || !_voiceHooksAttached) return;
    _voiceHooksAttached = false;
    final voice = VoiceResponseService.instance;
    voice.onSpeakStarted = _previousOnSpeakStarted;
    voice.onSpeakStopped = _previousOnSpeakStopped;
    _previousOnSpeakStarted = null;
    _previousOnSpeakStopped = null;
    unawaited(restore());
    AppLogger.debug('AudioDucking', 'voice hooks detached');
  }

  Future<void> _safeSetVolume(_Entry entry, double volume) async {
    try {
      await entry.player.setVolume(volume.clamp(0.0, 1.0));
    } catch (e, st) {
      AppLogger.debug(
        'AudioDucking',
        'setVolume ${entry.label} failed: $e',
        e,
        st,
      );
    }
  }
}

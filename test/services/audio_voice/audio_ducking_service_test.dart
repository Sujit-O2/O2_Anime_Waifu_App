import 'package:anime_waifu/core/platform/device_integration_coordinator.dart';
import 'package:anime_waifu/services/audio_voice/audio_ducking_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory [DuckablePlayer] fake — no platform channels needed.
class FakePlayer implements DuckablePlayer {
  FakePlayer({double volume = 1.0, bool playing = false})
    : _volume = volume,
      _playing = playing;

  double _volume;
  bool _playing;
  int pauseCalls = 0;
  int playCalls = 0;

  @override
  double get volume => _volume;

  @override
  bool get isPlaying => _playing;

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    _playing = false;
  }

  @override
  Future<void> play() async {
    playCalls++;
    _playing = true;
  }
}

void main() {
  late AudioDuckingService service;

  setUp(() {
    service = AudioDuckingService();
  });

  group('registry', () {
    test('register / unregister / isRegistered', () {
      final a = FakePlayer();
      final b = FakePlayer();
      expect(service.registeredCount, 0);

      service.register(a, label: 'a');
      service.register(b, label: 'b');
      expect(service.registeredCount, 2);
      expect(service.isRegistered(a), isTrue);

      // Duplicate registration is a no-op.
      service.register(a, label: 'a-again');
      expect(service.registeredCount, 2);

      service.unregister(a);
      expect(service.isRegistered(a), isFalse);
      expect(service.registeredCount, 1);

      // Unregistering an unknown player is safe.
      service.unregister(FakePlayer());
      expect(service.registeredCount, 1);
    });
  });

  group('duck / restore', () {
    test(
      'duckAll lowers to 25% of base volume, restore brings it back',
      () async {
        final a = FakePlayer(volume: 0.8);
        final b = FakePlayer(volume: 0.4);
        service
          ..register(a, label: 'a')
          ..register(b, label: 'b');

        await service.duckAll();
        expect(service.isDucked, isTrue);
        expect(a.volume, closeTo(0.2, 1e-9));
        expect(b.volume, closeTo(0.1, 1e-9));

        await service.restore();
        expect(service.isDucked, isFalse);
        expect(a.volume, closeTo(0.8, 1e-9));
        expect(b.volume, closeTo(0.4, 1e-9));
      },
    );

    test('duckAll is idempotent — second call does not compound', () async {
      final a = FakePlayer(volume: 1.0);
      service.register(a);
      await service.duckAll();
      await service.duckAll();
      expect(a.volume, closeTo(0.25, 1e-9));
      await service.restore();
      expect(a.volume, closeTo(1.0, 1e-9));
    });

    test('custom duck factor is honoured and clamped', () async {
      final a = FakePlayer(volume: 1.0);
      service.register(a);
      await service.duckAll(factor: 0.5);
      expect(a.volume, closeTo(0.5, 1e-9));
      await service.restore();

      await service.duckAll(factor: 2.0);
      expect(a.volume, closeTo(1.0, 1e-9));
      await service.restore();
      expect(a.volume, closeTo(1.0, 1e-9));
    });

    test('restore when not ducked is a no-op', () async {
      final a = FakePlayer(volume: 0.7);
      service.register(a);
      await service.restore();
      expect(a.volume, closeTo(0.7, 1e-9));
      expect(service.isDucked, isFalse);
    });

    test('player registered while ducked is ducked immediately', () async {
      final a = FakePlayer(volume: 1.0);
      service.register(a);
      await service.duckAll();
      final b = FakePlayer(volume: 0.8);
      service.register(b, label: 'late');
      expect(b.volume, closeTo(0.2, 1e-9));
      await service.restore();
      expect(b.volume, closeTo(0.8, 1e-9));
    });
  });

  group('pause / resume', () {
    test(
      'pauseAll pauses only playing players, resumeAll resumes them',
      () async {
        final playing = FakePlayer(playing: true);
        final idle = FakePlayer(playing: false);
        service
          ..register(playing, label: 'playing')
          ..register(idle, label: 'idle');

        await service.pauseAll();
        expect(playing.isPlaying, isFalse);
        expect(playing.pauseCalls, 1);
        expect(idle.pauseCalls, 0);

        await service.resumeAll();
        expect(playing.isPlaying, isTrue);
        expect(playing.playCalls, 1);
        expect(idle.playCalls, 0);
      },
    );

    test('onCallStateChanged mirrors pauseAll / resumeAll', () async {
      final a = FakePlayer(playing: true);
      service.register(a);
      await service.onCallStateChanged(true);
      expect(a.isPlaying, isFalse);
      await service.onCallStateChanged(false);
      expect(a.isPlaying, isTrue);
    });
  });

  group('audio focus bridge', () {
    test(
      'handleAudioFocusChange maps coordinator states to duck/pause/resume',
      () async {
        final a = FakePlayer(volume: 1.0, playing: true);
        service.register(a);

        service.handleAudioFocusChange(AudioFocusState.lossTransientCanDuck);
        await Future<void>.delayed(Duration.zero);
        expect(service.isDucked, isTrue);
        expect(a.volume, closeTo(0.25, 1e-9));

        service.handleAudioFocusChange(AudioFocusState.lossTransient);
        await Future<void>.delayed(Duration.zero);
        expect(a.isPlaying, isFalse);

        service.handleAudioFocusChange(AudioFocusState.gain);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(service.isDucked, isFalse);
        expect(a.volume, closeTo(1.0, 1e-9));
        expect(a.isPlaying, isTrue);
      },
    );
  });
}

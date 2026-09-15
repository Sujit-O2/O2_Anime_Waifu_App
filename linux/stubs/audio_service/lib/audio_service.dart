import 'dart:async';

class AudioServiceConfig {
  final String? androidNotificationChannelId;
  final String? androidNotificationChannelName;
  final String? androidNotificationChannelDescription;
  final String? androidNotificationIcon;
  final bool? androidNotificationOngoing;
  final bool? androidStopForegroundOnPause;
  final dynamic notificationColor;
  const AudioServiceConfig({
    this.androidNotificationChannelId,
    this.androidNotificationChannelName,
    this.androidNotificationChannelDescription,
    this.androidNotificationIcon,
    this.androidNotificationOngoing,
    this.androidStopForegroundOnPause,
    this.notificationColor,
  });
}

class AudioService {
  static Future<AudioHandler> init({required AudioHandler Function() builder, AudioServiceConfig? config}) async {
    return builder();
  }
  static Future<void> start() async {}
  static Future<void> stop() async {}
  static Future<void> play() async {}
  static Future<void> pause() async {}
  static Future<void> seek(Duration position) async {}
}

class BehaviorSubject<T> {
  final StreamController<T> _controller;
  T _value;
  BehaviorSubject({required T seedValue}) : _value = seedValue, _controller = StreamController<T>.broadcast();
  factory BehaviorSubject.seeded(T seedValue) => BehaviorSubject(seedValue: seedValue);
  T get value => _value;
  Stream<T> get stream => _controller.stream;
  void add(T event) { _value = event; _controller.add(event); }
  void close() { _controller.close(); }
}

abstract class BaseAudioHandler {
  final BehaviorSubject<PlaybackState> playbackState = BehaviorSubject<PlaybackState>.seeded(PlaybackState(state: PlaybackStateBasicState.stopped));
  final BehaviorSubject<MediaItem?> mediaItem = BehaviorSubject<MediaItem?>(seedValue: null);
  Future<void> play() async {}
  Future<void> pause() async {}
  Future<void> stop() async {}
  Future<void> seek(Duration position) async {}
  Future<void> skipToNext() async {}
  Future<void> skipToPrevious() async {}
  Future<void> setMediaItem(MediaItem item) async { mediaItem.add(item); }
  Future<void> updateMediaItem(MediaItem item) async { mediaItem.add(item); }
  Future<void> addQueueItem(MediaItem item) async {}
  Future<void> removeQueueItemAt(int index) async {}
}

mixin SeekHandler on BaseAudioHandler {
  Future<void> seekForward(bool begin) async {}
  Future<void> seekBackward(bool begin) async {}
}

abstract class AudioHandler extends BaseAudioHandler with SeekHandler {}

class PlaybackState {
  final PlaybackStateBasicState state;
  final Duration position;
  final Duration bufferedPosition;
  final Duration? duration;
  final bool playing;
  final List<MediaControl> controls;
  final Set<MediaAction>? systemActions;
  final List<int>? androidCompactActionIndices;
  final Duration? updatePosition;
  final double? speed;
  final int? queueIndex;
  final AudioProcessingState? processingState;
  const PlaybackState({
    this.state = PlaybackStateBasicState.stopped,
    this.position = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.duration,
    this.playing = false,
    this.controls = const [],
    this.systemActions,
    this.androidCompactActionIndices,
    this.updatePosition,
    this.speed,
    this.queueIndex,
    this.processingState,
  });
  PlaybackState copyWith({
    PlaybackStateBasicState? state,
    Duration? position,
    Duration? bufferedPosition,
    Duration? duration,
    bool? playing,
    List<MediaControl>? controls,
    Set<MediaAction>? systemActions,
    List<int>? androidCompactActionIndices,
    Duration? updatePosition,
    double? speed,
    int? queueIndex,
    AudioProcessingState? processingState,
  }) {
    return PlaybackState(
      state: state ?? this.state,
      position: position ?? this.position,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      duration: duration ?? this.duration,
      playing: playing ?? this.playing,
      controls: controls ?? this.controls,
      systemActions: systemActions ?? this.systemActions,
      androidCompactActionIndices: androidCompactActionIndices ?? this.androidCompactActionIndices,
      updatePosition: updatePosition ?? this.updatePosition,
      speed: speed ?? this.speed,
      queueIndex: queueIndex ?? this.queueIndex,
      processingState: processingState ?? this.processingState,
    );
  }
}

class MediaItem {
  final String id;
  final String title;
  final String? artist;
  final String? album;
  final Duration? duration;
  final Uri? artUri;
  final Map<String, dynamic>? extras;
  const MediaItem({required this.id, required this.title, this.artist, this.album, this.duration, this.artUri, this.extras});
}

enum PlaybackStateBasicState { stopped, playing, paused, connecting, buffering, error, none }
enum MediaControl { play, pause, stop, skipToNext, skipToPrevious, rewind, fastForward }
enum AudioProcessingState { idle, loading, buffering, ready, completed }
enum ProcessingState { idle, loading, buffering, ready, completed }
enum MediaAction { play, pause, stop, skipToNext, skipToPrevious, rewind, fastForward, seek, seekForward, seekBackward }

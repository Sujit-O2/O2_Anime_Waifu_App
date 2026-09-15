import 'dart:async';

class ReceiveSharingIntent {
  static final ReceiveSharingIntent _instance = ReceiveSharingIntent._();
  static ReceiveSharingIntent get instance => _instance;
  ReceiveSharingIntent._();

  Future<String?> getInitialText() async => null;
  Stream<String> get getTextStream => const Stream.empty();
  Future<List<SharedMediaFile>> getInitialMedia() async => [];
  Stream<List<SharedMediaFile>> getMediaStream() => const Stream.empty();
  Future<void> reset() async {}
}

class SharedMediaType {
  final String _value;
  const SharedMediaType._(this._value);

  static const SharedMediaType image = SharedMediaType._('image');
  static const SharedMediaType video = SharedMediaType._('video');
  static const SharedMediaType audio = SharedMediaType._('audio');
  static const SharedMediaType file = SharedMediaType._('file');
  static const SharedMediaType text = SharedMediaType._('text');
  static const SharedMediaType url = SharedMediaType._('url');
  static const SharedMediaType other = SharedMediaType._('other');

  @override
  String toString() => _value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharedMediaType && _value == other._value;

  @override
  int get hashCode => _value.hashCode;
}

class SharedMediaFile {
  final String path;
  final SharedMediaType type;
  final String? thumbnail;
  final String? duration;
  final String? mimeType;
  final String? message;
  const SharedMediaFile({
    required this.path,
    required this.type,
    this.thumbnail,
    this.duration,
    this.mimeType,
    this.message,
  });
}

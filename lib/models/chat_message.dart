import 'package:uuid/uuid.dart';
import 'package:equatable/equatable.dart';

/// Where a chat message's text came from (P13 / SAFETY-001).
///
/// Consumers use this to label AI output so a user is never left guessing
/// whether a sentence was written by them or produced by a model. The default
/// for an existing `ChatMessage(...)` call site is derived from [role] via
/// [MessageSource.forRole], so adding this did not require touching any of the
/// app's construction sites.
enum MessageSource {
  /// Typed by the user.
  user('user'),

  /// Produced by the companion model (the in-character persona replies).
  companion('companion'),

  /// An engine/system notice, not a conversational turn.
  system('system'),

  /// Produced by a model but *not* as the in-character companion — e.g. a
  /// utility answer, a summarisation, a generated list. This is the source
  /// that always carries a visible "AI-generated" badge, because it is the one
  /// a user could mistake for their own or for a human's words.
  aiGenerated('ai_generated');

  const MessageSource(this.wireName);

  /// Stable identifier used by [ChatMessage.toJson]. Never localise or
  /// reorder these — persisted chats depend on them.
  final String wireName;

  /// Sensible default for a message that does not state its own source.
  static MessageSource forRole(String role) {
    switch (role) {
      case 'user':
        return MessageSource.user;
      case 'system':
        return MessageSource.system;
      default:
        return MessageSource.companion;
    }
  }

  /// Tolerant parser: an unknown or missing value falls back to [forRole] so a
  /// chat exported by a newer/older build still restores with a sane source.
  static MessageSource fromWire(Object? raw, {required String role}) {
    final fallback = forRole(role);
    if (raw is MessageSource) return raw;
    if (raw is! String || raw.isEmpty) return fallback;
    for (final value in MessageSource.values) {
      if (value.wireName == raw) return value;
    }
    return fallback;
  }
}

/// Model for chat messages in the conversation
class ChatMessage extends Equatable {
  /// #273: reuse a single [Uuid] instance instead of constructing one on every
  /// message creation (and again in [fromJson]) — `const Uuid()` allocates a
  /// fresh RNG each call, which is wasteful at high message volume.
  static const Uuid _uuid = Uuid();
  // Pre-compiled RegExp for sanitize() — called on every message (C10).
  static final _reControlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');

  /// Unique ID for deletion/selection tracking
  final String id;

  /// Role: 'user', 'assistant', or 'system'
  final String role;

  /// Content of the message
  final String content;

  /// Timestamp when the message was created
  final DateTime timestamp;

  /// Whether this message has been pinned/starred by the user
  final bool isPinned;

  /// Emoji reaction on this message (e.g. '❤️', '😂', '🔥')
  final String? reaction;

  /// Optional local image path (for image-in-chat feature — user gallery photos)
  final String? imagePath;

  /// Optional remote image URL (for AI-generated images via Pollinations etc.)
  final String? imageUrl;

  /// Optional audio URL (for AI-generated music/audio inline in chat)
  final String? audioUrl;

  /// Optional video URL (for AI-generated video inline in chat)
  final String? videoUrl;

  /// Ghost/thinking placeholder
  final bool isGhost;

  /// Optional internal thought (hidden reasoning/internal monologue)
  final String? internalThought;

  /// Provenance of [content] (P13). Defaults to [MessageSource.forRole] so the
  /// many existing construction sites keep working untouched.
  final MessageSource source;

  /// Create a new chat message
  ChatMessage({
    String? id,
    required this.role,
    required this.content,
    this.internalThought,
    this.isPinned = false,
    this.isGhost = false,
    this.reaction,
    this.imagePath,
    this.imageUrl,
    this.audioUrl,
    this.videoUrl,
    MessageSource? source,
    DateTime? timestamp,
  }) : id = id ?? _uuid.v4(),
       source = source ?? MessageSource.forRole(role),
       timestamp = timestamp ?? DateTime.now();

  /// Restore a chat message from stored JSON (preserves timestamp if present)
  factory ChatMessage.fromJson(Map<String, dynamic> map) {
    final role = (map['role'] ?? 'user').toString();
    return ChatMessage(
      id: map['id'] as String? ?? _uuid.v4(),
      role: role,
      content: (map['content'] ?? '').toString(),
      isPinned: map['isPinned'] as bool? ?? false,
      isGhost: map['isGhost'] as bool? ?? false,
      internalThought: map['internalThought'] as String?,
      reaction: map['reaction'] as String?,
      imagePath: map['imagePath'] as String?,
      imageUrl: map['imageUrl'] as String?,
      audioUrl: map['audioUrl'] as String?,
      videoUrl: map['videoUrl'] as String?,
      source: MessageSource.fromWire(map['source'], role: role),
      timestamp: _parseTimestamp(map['timestamp']),
    );
  }

  // Sentinel for distinguishing "not passed" vs "explicitly null" for nullable fields
  static const Object _unset = Object();

  /// Create a copy with optional field overrides
  /// Use [reaction] = null to clear reaction, omit to keep existing.
  ChatMessage copyWith({
    String? id,
    String? role,
    String? content,
    String? internalThought,
    bool? isPinned,
    bool? isGhost,
    Object? reaction = _unset,
    String? imagePath,
    String? imageUrl,
    String? audioUrl,
    String? videoUrl,
    MessageSource? source,
    DateTime? timestamp,
  }) => ChatMessage(
    id: id ?? this.id,
    role: role ?? this.role,
    content: content ?? this.content,
    internalThought: internalThought ?? this.internalThought,
    isPinned: isPinned ?? this.isPinned,
    isGhost: isGhost ?? this.isGhost,
    reaction: reaction == _unset ? this.reaction : reaction as String?,
    imagePath: imagePath ?? this.imagePath,
    imageUrl: imageUrl ?? this.imageUrl,
    audioUrl: audioUrl ?? this.audioUrl,
    videoUrl: videoUrl ?? this.videoUrl,
    source: source ?? this.source,
    timestamp: timestamp ?? this.timestamp,
  );

  @override
  String toString() =>
      'ChatMessage(role: $role, content: ${content.length > 30 ? "${content.substring(0, 30)}..." : content})';

  /// Convert to JSON for storage (includes timestamp)
  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'isPinned': isPinned,
    'isGhost': isGhost,
    if (internalThought != null) 'internalThought': internalThought,
    if (reaction != null) 'reaction': reaction,
    if (imagePath != null) 'imagePath': imagePath,
    if (imageUrl != null) 'imageUrl': imageUrl,
    if (audioUrl != null) 'audioUrl': audioUrl,
    if (videoUrl != null) 'videoUrl': videoUrl,
    // Only persisted when it differs from the role-derived default, so existing
    // stored chats do not grow a redundant field — [fromJson] restores the
    // default for those, and an explicit value round-trips exactly.
    if (source != MessageSource.forRole(role)) 'source': source.wireName,
  };

  /// Robustly parse timestamps from various sources (ISO string, Firestore
  /// Timestamp, epoch int in milliseconds *or* seconds).
  ///
  /// #256: Firestore exports epoch values that may be seconds (10 digits) or
  /// milliseconds (13 digits). Treating a seconds value as milliseconds puts
  /// every restored message in 1970, so detect the unit by magnitude.
  static DateTime _parseTimestamp(Object? raw) {
    if (raw == null) return DateTime.now();
    if (raw is DateTime) return raw;
    if (raw is int) {
      // < 1e12 ⇒ seconds (or smaller) — upscale to milliseconds.
      final value = raw < 1e12 ? raw * 1000 : raw;
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    final str = raw.toString();
    if (str.isEmpty) return DateTime.now();
    // Firestore `Timestamp` serializes as "Timestamp(seconds=<n>, nanos=<n>)".
    final secondsMatch = RegExp(r'seconds=(\d+)').firstMatch(str);
    final secondsStr = secondsMatch?.group(1);
    if (secondsStr != null) {
      final parsed = int.tryParse(secondsStr);
      if (parsed != null) {
        return DateTime.fromMillisecondsSinceEpoch(parsed * 1000);
      }
    }
    return DateTime.tryParse(str) ?? DateTime.now();
  }

  /// Convert to JSON for API (role and content only — no metadata/thoughts)
  Map<String, dynamic> toApiJson() => {'role': role, 'content': content};

  /// Sanitize message content — strips control chars, limits length
  static String sanitize(String input, {int maxLength = 10000}) {
    if (input.isEmpty) return input;
    // Remove control characters except newlines and tabs
    var clean = input.replaceAll(_reControlChars, '');
    // Limit length
    if (clean.length > maxLength) {
      clean = clean.substring(0, maxLength);
    }
    return clean.trim();
  }

  @override
  List<Object?> get props => [
    id,
    role,
    content,
    timestamp,
    isPinned,
    reaction,
    imagePath,
    imageUrl,
    audioUrl,
    videoUrl,
    internalThought,
    source,
  ];
}

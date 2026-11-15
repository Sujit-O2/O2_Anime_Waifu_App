import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/core/storage_migration.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// ─────────────────────────────────────────────────────────────────────────────
/// EmotionalMemoryService
///
/// Stores memories as tagged documents:
///   { text, emotion, importance (0.0–1.0), waifuId, timestamp }
///
/// Top-N memories by importance are injected into every LLM context window,
/// making conversations deeply personal and continuous.
/// ─────────────────────────────────────────────────────────────────────────────
class EmotionalMemoryService {
  static final EmotionalMemoryService instance = EmotionalMemoryService._();
  EmotionalMemoryService._();

  static const int _maxMemories = 80;
  static const int _contextLimit = 6; // max memories injected per prompt
  DateTime? _lastPruneTime;
  Completer<void>? _pruneCompleter;

  CollectionReference<Map<String, dynamic>>? get _col {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('emotional_memories');
  }

  // ── Save a memory ──────────────────────────────────────────────────────────
  /// Call this after AI generates reply to capture emotional context.
  Future<void> saveMemory({
    required String text,
    required MemoryEmotion emotion,
    required double importance, // 0.0 – 1.0
    String waifuId = 'zero_two',
  }) async {
    try {
      final col = _col;
      if (col == null) return;
      await col.add({
        'text': text.length > 300 ? text.substring(0, 300) : text,
        'emotion': emotion.name,
        'importance': importance.clamp(0.0, 1.0),
        'waifuId': waifuId,
        'timestamp': FieldValue.serverTimestamp(),
        'pinned': false,
      });
      await _pruneIfNeeded();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] saveMemory failed: $e');
    }
  }

  // ── Update importance ──────────────────────────────────────────────────────
  Future<void> setImportance(String docId, double importance) async {
    try {
      await _col?.doc(docId).update({'importance': importance.clamp(0.0, 1.0)});
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] setImportance failed: $e');
    }
  }

  /// "Remember this forever" — pins to max importance
  Future<void> pinMemory(String docId) async {
    try {
      await _col?.doc(docId).update({'importance': 1.0, 'pinned': true});
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] pinMemory failed: $e');
    }
  }

  /// "Forget this" — deletes the memory
  Future<void> forgetMemory(String docId) async {
    try {
      await _col?.doc(docId).delete();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] forgetMemory failed: $e');
    }
  }

  // ── Load memories ──────────────────────────────────────────────────────────
  /// Returns all memories sorted by timestamp (for timeline UI).
  /// #135 enforces hard cap via [StorageMigration.capList] and is staged for
  /// SQLite migration (see [StorageMigration.migrateIfNeeded]) to avoid
  /// unbounded SharedPreferences / in-memory growth.
  Future<List<EmotionalMemory>> getAllMemories() async {
    try {
      final snap = await _col
          ?.orderBy('timestamp', descending: true)
          .limit(100)
          .get();
      final list =
          snap?.docs.map((d) => EmotionalMemory.fromDoc(d)).toList() ?? [];
      // Enforce hard cap; future: migrate paginated history to SQLite (#135/#299).
      return StorageMigration.capList(list, cap: _maxMemories);
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] getAllMemories failed: $e');
      return [];
    }
  }

  /// Returns top-N most important memories for LLM context injection.
  Future<List<EmotionalMemory>> getTopMemories() async {
    try {
      final snap = await _col
          ?.orderBy('importance', descending: true)
          .limit(_contextLimit)
          .get();
      return snap?.docs.map((d) => EmotionalMemory.fromDoc(d)).toList() ?? [];
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[EmotionalMem] getTopMemories failed: $e');
      return [];
    }
  }

  // ── Prompt injection ───────────────────────────────────────────────────────
  /// Builds a compact block of the most important memories for system prompt.
  Future<String> buildMemoryContextBlock() async {
    try {
      final mems = await getTopMemories();
      if (mems.isEmpty) return '';
      final buf = StringBuffer(
        '\n// [Emotional Memories — reference naturally when relevant]:\n',
      );
      for (final m in mems) {
        buf.writeln(
          '${m.emotion.emoji} "${m.text}" (importance: ${(m.importance * 10).round()}/10)',
        );
      }
      buf.writeln();
      return buf.toString();
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug(
          'Auto',
          '[EmotionalMem] buildMemoryContextBlock failed: $e',
        );
      return '';
    }
  }

  // ── Auto-detect emotion from text ─────────────────────────────────────────
  /// Simple keyword-based emotion tagger. Returns (emotion, importance).
  static (MemoryEmotion, double) detectEmotion(String text) {
    final lower = text.toLowerCase();
    if (_containsAny(lower, [
      'love',
      'adore',
      'cherish',
      'miss you',
      'i love',
    ])) {
      return (MemoryEmotion.love, 0.9);
    }
    if (_containsAny(lower, [
      'sorry',
      'forgive',
      'hurt',
      'cry',
      'disappointed',
    ])) {
      return (MemoryEmotion.sad, 0.8);
    }
    if (_containsAny(lower, ['angry', 'mad', 'upset', 'hate', 'frustrated'])) {
      return (MemoryEmotion.angry, 0.75);
    }
    if (_containsAny(lower, [
      'scared',
      'afraid',
      'anxious',
      'worried',
      'nervous',
    ])) {
      return (MemoryEmotion.scared, 0.65);
    }
    if (_containsAny(lower, [
      'happy',
      'excited',
      'amazing',
      'great',
      'wonderful',
      'yay',
    ])) {
      return (MemoryEmotion.happy, 0.6);
    }
    if (_containsAny(lower, ['haha', 'lol', 'funny', 'laugh', 'lmao'])) {
      return (MemoryEmotion.amused, 0.4);
    }
    return (MemoryEmotion.neutral, 0.2);
  }

  /// Builds a short, ephemeral tone hint from the latest user message.
  ///
  /// The keyword tagger is intentionally treated as uncertain: the prompt asks
  /// the companion to respond to the user's words, not claim to know their
  /// feelings. This hint is not persisted as a memory.
  static String buildResponseGuidance(String userText) {
    final (emotion, importance) = detectEmotion(userText);
    if (emotion == MemoryEmotion.neutral || importance < 0.5) return '';

    final guidance = switch (emotion) {
      MemoryEmotion.sad =>
        'A possible sadness cue appeared in the latest message. Acknowledge the words gently, offer to listen, and ask whether they want comfort or practical help. Do not minimize or diagnose.',
      MemoryEmotion.angry =>
        'A possible frustration cue appeared in the latest message. Stay calm, acknowledge the specific concern, and ask what would help. Do not become defensive or escalate.',
      MemoryEmotion.scared =>
        'A possible worry or fear cue appeared in the latest message. Respond calmly, validate the concern without amplifying it, and offer one practical next step if appropriate.',
      MemoryEmotion.love =>
        'The latest message contains an affectionate cue. Respond warmly and naturally without making exaggerated promises or pressuring the user.',
      MemoryEmotion.happy =>
        "The latest message contains a positive cue. Share the user's enthusiasm lightly and stay connected to what they said.",
      MemoryEmotion.amused =>
        "The latest message contains a playful cue. Match the light tone while still answering the user's request.",
      MemoryEmotion.neutral => '',
    };
    if (guidance.isEmpty) return '';
    return '\n// [CURRENT TURN TONE — tentative cue only]: $guidance\n';
  }

  static bool _containsAny(String text, List<String> keywords) =>
      keywords.any((k) => text.contains(k));

  // ── Prune old low-importance memories ─────────────────────────────────────
  // Uses Completer as mutex so concurrent callers await the same prune instead
  // of racing on a non-atomic bool (#152)
  Future<void> _pruneIfNeeded() async {
    final existingCompleter = _pruneCompleter;
    if (existingCompleter != null) {
      try {
        await existingCompleter.future;
      } catch (e, st) {
        AppLogger.warn('EmotionalMemory', 'Caught: $e', e, st);
      }
      return;
    }
    final now = DateTime.now();
    final last = _lastPruneTime;
    if (last != null && now.difference(last) < const Duration(minutes: 5)) {
      return;
    }
    final completer = Completer<void>();
    _pruneCompleter = completer;
    try {
      final snap = await _col?.orderBy('timestamp', descending: false).get();
      if (snap == null || snap.docs.length <= _maxMemories) {
        if (!completer.isCompleted) completer.complete();
        return;
      }
      final toDelete = snap.docs
          .where((d) => (d.data()['pinned'] as bool?) != true)
          .take(snap.docs.length - _maxMemories);
      for (final doc in toDelete) {
        await doc.reference.delete();
      }
      _lastPruneTime = now;
      if (!completer.isCompleted) completer.complete();
    } catch (e) {
      if (kDebugMode) {
        AppLogger.debug('Auto', '[EmotionalMem] _pruneIfNeeded failed: $e');
      }
      if (!completer.isCompleted) completer.completeError(e);
    } finally {
      _pruneCompleter = null;
    }
  }
}

// ── Models ────────────────────────────────────────────────────────────────────

class EmotionalMemory {
  final String id;
  final String text;
  final MemoryEmotion emotion;
  final double importance;
  final String waifuId;
  final DateTime? timestamp;
  final bool pinned;

  const EmotionalMemory({
    required this.id,
    required this.text,
    required this.emotion,
    required this.importance,
    required this.waifuId,
    this.timestamp,
    required this.pinned,
  });

  factory EmotionalMemory.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) {
      return EmotionalMemory(
        id: doc.id,
        text: '',
        emotion: MemoryEmotion.neutral,
        importance: 0.0,
        waifuId: 'zero_two',
        pinned: false,
      );
    }
    final emotionStr = d['emotion'] as String? ?? 'neutral';
    final emotion = MemoryEmotion.values.firstWhere(
      (e) => e.name == emotionStr,
      orElse: () => MemoryEmotion.neutral,
    );
    final ts = d['timestamp'];
    return EmotionalMemory(
      id: doc.id,
      text: (d['text'] as String?) ?? '',
      emotion: emotion,
      importance: ((d['importance'] as num?)?.toDouble() ?? 0.2).clamp(
        0.0,
        1.0,
      ),
      waifuId: (d['waifuId'] as String?) ?? 'zero_two',
      timestamp: ts is Timestamp ? ts.toDate() : null,
      pinned: (d['pinned'] as bool?) ?? false,
    );
  }
}

enum MemoryEmotion {
  love('Love', '💕'),
  happy('Happy', '😊'),
  sad('Sad', '😢'),
  angry('Angry', '😠'),
  scared('Scared', '😨'),
  amused('Amused', '😂'),
  neutral('Neutral', '💭');

  final String label;
  final String emoji;
  const MemoryEmotion(this.label, this.emoji);
}

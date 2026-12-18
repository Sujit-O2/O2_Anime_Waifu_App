import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/utils/tts.dart';

class _QueuedUtterance {
  const _QueuedUtterance({
    required this.text,
    required this.responseId,
    this.voiceOverride,
    this.speed,
  });

  final String text;
  final String responseId;
  final String? voiceOverride;
  final double? speed;
}

class _CallbackTtsDriver implements TtsSpeechDriver {
  _CallbackTtsDriver({
    required Future<void> Function(String text) speak,
    Future<void> Function()? onStop,
  }) : _speak = speak,
       _onStop = onStop;

  final Future<void> Function(String text) _speak;
  final Future<void> Function()? _onStop;

  @override
  double speed = 1.0;

  @override
  bool get isPaused => false;

  @override
  bool get isSpeaking => false;

  @override
  String get effectiveVoice => '';

  @override
  void configure({String? voiceOverride}) {}

  @override
  Future<void> speakAndWait(String text, {Duration? timeout}) => _speak(text);

  @override
  Future<bool> pause() async => false;

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {
    await _onStop?.call();
  }
}

/// Persistent sentence-streaming TTS queue for continuous chat playback.
///
/// Collects streaming text chunks (or full responses), strips Markdown, code
/// blocks, URLs, and emojis safely across chunk boundaries, extracts complete
/// sentences as soon as they become speakable, and plays them sequentially
/// through a single [TtsSpeechDriver] without overlapping or restarting the
/// underlying engine.
///
/// The session stays active across consecutive AI responses: when the queue
/// drains, [isSpeaking] becomes `false` and [onPlaybackDrain] fires, while
/// [isActive] remains `true` so subsequent AI responses automatically enqueue
/// and resume speaking without requiring user re-activation.
class TtsSentenceQueue extends ChangeNotifier {
  TtsSentenceQueue({
    TtsSpeechDriver? tts,
    Future<void> Function(String text)? speak,
    Future<void> Function()? onStop,
  }) : assert(
         tts != null || speak != null,
         'Provide either tts or speak callback',
       ),
       _tts = tts ?? _CallbackTtsDriver(speak: speak!, onStop: onStop);

  final TtsSpeechDriver _tts;
  Completer<void>? _drainCompleter;

  // ── Session & Playback State ─────────────────────────────────────────────

  final Queue<_QueuedUtterance> _queue = Queue<_QueuedUtterance>();
  bool _sessionActive = false;
  bool _isSpeaking = false;
  bool _paused = false;
  bool _workerRunning = false;
  bool _disposed = false;
  int _queueEpoch = 0;
  int _responseSeq = 0;

  _QueuedUtterance? _activeItem;
  String? _activeResponseId;
  String? _lastSpokenResponseId;

  // ── Streaming Sanitizer & Sentence Buffer State ──────────────────────────

  String _lineCarry = '';
  String _pendingBuffer = '';
  bool _inCodeFence = false;
  String _codeFenceMarker = '';

  String _lastCumulativeText = '';
  final Set<String> _currentResponseSeen = <String>{};
  final Map<String, bool> _responseStreamedAny = <String, bool>{};

  // ── Callbacks ────────────────────────────────────────────────────────────

  /// Fired when playback transitions from idle to speaking.
  VoidCallback? onPlaybackStart;

  /// Fired when the queue drains and becomes idle while [isActive] stays true.
  VoidCallback? onPlaybackDrain;

  /// Fired when playback begins speaking a sentence from a new response turn.
  ValueChanged<String>? onResponseStart;

  /// Fired if speaking an utterance raises an unexpected error.
  void Function(Object error, StackTrace stackTrace)? onPlaybackError;

  // ── Regexps for Speech Cleanup ───────────────────────────────────────────

  static final _reFencedCode = RegExp(r'```[\s\S]*?```|~~~[\s\S]*?~~~');
  static final _reInlineCode = RegExp(r'`([^`]*)`');
  static final _reImage = RegExp(r'!\[[^\]]*\]\([^)]*\)');
  static final _reLink = RegExp(r'\[([^\]]+)\]\([^)]*\)');
  static final _reRawUrl = RegExp(r'https?://\S+|www\.\S+', caseSensitive: false);
  static final _reHtmlTag = RegExp(r'<[^>]+>');
  static final _reMdHeader = RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true);
  static final _reMdQuote = RegExp(r'^\s{0,3}>\s?', multiLine: true);
  static final _reMdRule = RegExp(r'^\s*([-*_])\1{2,}\s*$', multiLine: true);
  static final _reMdTableSep = RegExp(r'^\s*\|?[\s:|-]+\|[\s:| -]*$', multiLine: true);
  static final _reMdBullet = RegExp(r'^\s*(?:[-*+•]|\d+\.)\s+', multiLine: true);
  static final _reMdFormatting = RegExp(r'(\*\*\*|\*\*|\*|___|__|_|~~)');
  static final _reTilde = RegExp(r'~+');
  static final _reEmoji = RegExp(
    r'[\u{2600}-\u{27BF}'
    r'\u{1F300}-\u{1FAFF}'
    r'\u{FE00}-\u{FE0F}'
    r'\u{20D0}-\u{20FF}'
    r'\u{200D}'
    r'\u{20E3}]+',
    unicode: true,
  );
  static final _reMultiSpace = RegExp(r'\s+');

  static const Set<String> _abbreviations = <String>{
    'mr',
    'mrs',
    'ms',
    'dr',
    'prof',
    'sr',
    'jr',
    'st',
    'vs',
    'etc',
    'fig',
    'no',
    'e.g',
    'i.e',
    'a.m',
    'p.m',
    'u.s',
  };

  static final _reSentenceBreak = RegExp(
    r'([.!?…।。！？])(["”’\)\]\*_~`]*)(\s+)',
  );

  static const int _clauseSplitThreshold = 160;
  static const int _clauseMinPrefix = 45;
  static const int _hardSplitLimit = 220;

  // ── Public Getters ───────────────────────────────────────────────────────

  /// True while the continuous TTS session is enabled and listening for AI text.
  bool get isActive => _sessionActive;

  /// True while the session is active and not paused.
  bool get isRunning => _sessionActive && !_paused;

  /// Completes once all currently queued sentences finish speaking (or when
  /// the queue is stopped). Safe to await per-turn without destroying the
  /// persistent queue session.
  Future<void> get drained {
    if (!_workerRunning && _queue.isEmpty && _activeItem == null) {
      return Future<void>.value();
    }
    return (_drainCompleter ??= Completer<void>()).future;
  }

  /// True while actively speaking or synthesizing audio (and not paused).
  bool get isSpeaking => _isSpeaking && !_paused;

  /// True while user-paused.
  bool get isPaused => _paused;

  /// True if queued sentences or un-flushed fragments are waiting.
  bool get hasPending =>
      _queue.isNotEmpty ||
      _pendingBuffer.trim().isNotEmpty ||
      _lineCarry.trim().isNotEmpty ||
      _activeItem != null;

  int get queuedCount => _queue.length;

  List<String> get pendingSentences =>
      List<String>.unmodifiable(_queue.map((e) => e.text));

  // ── Lifecycle & Controls ─────────────────────────────────────────────────

  /// Activates (or resumes) the continuous TTS session. Safe to call repeatedly.
  void start() {
    if (_disposed) return;
    final changed = !_sessionActive || _paused;
    _sessionActive = true;
    _paused = false;
    if (changed) notifyListeners();
    _kickWorker();
  }

  /// Ensures the continuous session is enabled without clearing a user pause.
  void ensureActive() {
    if (_disposed || _sessionActive) return;
    _sessionActive = true;
    notifyListeners();
    if (!_paused) _kickWorker();
  }

  /// Marks the start of a new AI response turn without interrupting audio that
  /// is still playing or queued from an earlier response.
  void beginResponse({
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_disposed) return;
    final nextId = responseId ?? 'resp_${++_responseSeq}';
    if (_activeResponseId != null && _activeResponseId != nextId) {
      // Flush any trailing fragment from the previous response first so turns
      // stay strictly ordered and separated.
      _flushCarryAndBuffer(
        responseId: _activeResponseId!,
        voiceOverride: _activeVoiceOverride,
        speed: _activeResponseSpeed,
      );
    }

    _activeResponseId = nextId;
    _activeVoiceOverride = voiceOverride;
    _activeResponseSpeed = speed;
    _lastCumulativeText = '';
    _currentResponseSeen.clear();
    _inCodeFence = false;
    _codeFenceMarker = '';
    _lineCarry = '';
    _pendingBuffer = '';
    _responseStreamedAny[nextId] = false;
    if (_responseStreamedAny.length > 24) {
      _responseStreamedAny.remove(_responseStreamedAny.keys.first);
    }
  }

  String? _activeVoiceOverride;
  double? _activeResponseSpeed;

  /// Enqueues an arriving text delta chunk for the current AI response.
  void enqueue(
    String chunk, {
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_disposed || !_sessionActive || chunk.isEmpty) return;

    if (responseId != null && responseId != _activeResponseId) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else if (_activeResponseId == null) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else {
      if (voiceOverride != null) _activeVoiceOverride = voiceOverride;
      if (speed != null) _activeResponseSpeed = speed;
    }

    final currentId = _activeResponseId!;
    _responseStreamedAny[currentId] = true;
    _ingestStreamingText(chunk);
    _extractSentences(
      flushAll: false,
      responseId: currentId,
      voiceOverride: _activeVoiceOverride,
      speed: _activeResponseSpeed,
    );
    _kickWorker();
  }

  /// Alias for [enqueue] for streaming delta callers.
  void enqueueChunk(
    String chunk, {
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) => enqueue(
    chunk,
    responseId: responseId,
    voiceOverride: voiceOverride,
    speed: speed,
  );

  /// Enqueues a complete assistant reply as one utterance.
  ///
  /// Chat uses this path when a response is complete so punctuation, emoji,
  /// and streaming chunk boundaries cannot split one reply into repeated TTS
  /// sessions. The normal chunk queue remains available to other callers.
  void enqueueWholeResponse(
    String text, {
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_disposed || !_sessionActive || text.trim().isEmpty) return;

    if (responseId != null && responseId != _activeResponseId) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else if (_activeResponseId == null) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else {
      if (voiceOverride != null) _activeVoiceOverride = voiceOverride;
      if (speed != null) _activeResponseSpeed = speed;
    }

    final currentId = _activeResponseId!;
    if (_responseStreamedAny[currentId] ?? false) return;
    _responseStreamedAny[currentId] = true;

    final cleaned = cleanForSpeech(text);
    if (cleaned.isEmpty) return;
    _lineCarry = '';
    _pendingBuffer = '';
    _lastCumulativeText = '';
    _inCodeFence = false;
    _codeFenceMarker = '';
    _addUtterance(
      _QueuedUtterance(
        text: cleaned,
        responseId: currentId,
        voiceOverride: _activeVoiceOverride,
        speed: _activeResponseSpeed,
      ),
    );
    _kickWorker();
  }

  /// Enqueues from cumulative partial response updates without duplicating
  /// already-processed prefixes.
  void enqueueCumulative(
    String fullTextSoFar, {
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_disposed || !_sessionActive || fullTextSoFar.isEmpty) return;

    if (responseId != null && responseId != _activeResponseId) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else if (_activeResponseId == null) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    }

    String delta;
    if (_lastCumulativeText.isEmpty) {
      delta = fullTextSoFar;
    } else if (fullTextSoFar.startsWith(_lastCumulativeText)) {
      delta = fullTextSoFar.substring(_lastCumulativeText.length);
    } else if (_lastCumulativeText.startsWith(fullTextSoFar)) {
      delta = '';
    } else {
      // Find longest shared prefix in case minor whitespace stabilized.
      var common = 0;
      final minLen = _lastCumulativeText.length < fullTextSoFar.length
          ? _lastCumulativeText.length
          : fullTextSoFar.length;
      while (common < minLen &&
          _lastCumulativeText.codeUnitAt(common) ==
              fullTextSoFar.codeUnitAt(common)) {
        common++;
      }
      delta = fullTextSoFar.substring(common);
    }

    _lastCumulativeText = fullTextSoFar;
    if (delta.isNotEmpty) {
      enqueue(
        delta,
        responseId: _activeResponseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    }
  }

  /// Marks the current AI response generation complete and flushes any
  /// incomplete trailing fragment. Keeps the TTS session alive for future turns.
  void finishResponse({
    String? finalFullText,
    String? responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_disposed || !_sessionActive) return;

    if (responseId != null && responseId != _activeResponseId) {
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else if (_activeResponseId == null) {
      if (finalFullText == null || finalFullText.trim().isEmpty) return;
      beginResponse(
        responseId: responseId,
        voiceOverride: voiceOverride,
        speed: speed,
      );
    } else {
      if (voiceOverride != null) _activeVoiceOverride = voiceOverride;
      if (speed != null) _activeResponseSpeed = speed;
    }

    final currentId = _activeResponseId!;
    final alreadyStreamed = _responseStreamedAny[currentId] ?? false;

    if (finalFullText != null && finalFullText.trim().isNotEmpty) {
      if (!alreadyStreamed) {
        _ingestStreamingText(finalFullText);
      } else if (_lastCumulativeText.isNotEmpty &&
          finalFullText.startsWith(_lastCumulativeText) &&
          finalFullText.length > _lastCumulativeText.length) {
        _ingestStreamingText(finalFullText.substring(_lastCumulativeText.length));
      }
    }

    _flushCarryAndBuffer(
      responseId: currentId,
      voiceOverride: _activeVoiceOverride,
      speed: _activeResponseSpeed,
    );

    // Clear active response marker so the next response starts a clean turn
    // (with fresh per-response dedup) while remaining sentences keep playing.
    _activeResponseId = null;
    _activeVoiceOverride = null;
    _activeResponseSpeed = null;
    _lastCumulativeText = '';

    _kickWorker();
  }

  /// Flushes any trailing buffered fragment as a complete utterance.
  void flush() => finishResponse();

  /// Pauses playback without discarding the current sentence or queue.
  Future<void> pause() async {
    if (_disposed || !_sessionActive || _paused) return;
    _paused = true;
    notifyListeners();

    final resumableInPlace = await _tts.pause();
    if (!resumableInPlace && _activeItem != null) {
      // Engine had to stop rather than pause mid-stream; restore active item
      // at the front of the queue so resume() replays it cleanly.
      final item = _activeItem!;
      _activeItem = null;
      _queue.addFirst(item);
      _queueEpoch++;
      _isSpeaking = false;
      await _tts.stop();
    }
    notifyListeners();
  }

  /// Resumes playback from where the user paused.
  Future<void> resume() async {
    if (_disposed || !_paused) return;
    _paused = false;
    _sessionActive = true;
    if (_tts.isPaused) {
      await _tts.resume();
    }
    notifyListeners();
    _kickWorker();
  }

  /// Stops current playback and clears pending items while KEEPING the
  /// continuous TTS session active for the next AI response.
  Future<void> interruptCurrent() async {
    await _clearAndStopInternal(keepSessionActive: true);
  }

  /// Stops playback, clears the queue, and deactivates the session until
  /// [start] is called again. Does not destroy the underlying [TtsSpeechDriver].
  Future<void> stop() async {
    await _clearAndStopInternal(keepSessionActive: false);
  }

  Future<void> _clearAndStopInternal({required bool keepSessionActive}) async {
    _queueEpoch++;
    _sessionActive = keepSessionActive;
    _paused = false;
    _isSpeaking = false;
    _activeItem = null;
    _activeResponseId = null;
    _activeVoiceOverride = null;
    _activeResponseSpeed = null;
    _lastSpokenResponseId = null;
    _lastCumulativeText = '';
    _lineCarry = '';
    _pendingBuffer = '';
    _inCodeFence = false;
    _codeFenceMarker = '';
    _queue.clear();
    _currentResponseSeen.clear();
    _responseStreamedAny.clear();
    _completeDrainWaiters();
    notifyListeners();
    await _tts.stop();
    AppLogger.debug(
      'TtsQueue',
      keepSessionActive
          ? 'Interrupted current playback (session still active)'
          : 'Stopped and deactivated queue',
    );
  }

  /// Clears per-response deduplication state.
  void resetDedup() => _currentResponseSeen.clear();

  @override
  void dispose() {
    _disposed = true;
    _queueEpoch++;
    _sessionActive = false;
    _paused = false;
    _isSpeaking = false;
    _queue.clear();
    _activeItem = null;
    _completeDrainWaiters();
    unawaited(_tts.stop());
    super.dispose();
  }

  void _completeDrainWaiters() {
    final completer = _drainCompleter;
    _drainCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  // ── Streaming Sanitizer & Sentence Extraction ────────────────────────────

  void _flushCarryAndBuffer({
    required String responseId,
    String? voiceOverride,
    double? speed,
  }) {
    if (_lineCarry.isNotEmpty) {
      if (!_inCodeFence && !_isFenceOpeningPrefix(_lineCarry)) {
        _pendingBuffer += _lineCarry;
      }
      _lineCarry = '';
    }
    _inCodeFence = false;
    _codeFenceMarker = '';
    _extractSentences(
      flushAll: true,
      responseId: responseId,
      voiceOverride: voiceOverride,
      speed: speed,
    );
  }

  static bool _isFenceOpeningPrefix(String rawLine) {
    final trimmed = rawLine.trimLeft();
    if (trimmed.isEmpty) return false;
    if (trimmed == '`' || trimmed == '``' || trimmed.startsWith('```')) {
      return true;
    }
    if (trimmed == '~' || trimmed == '~~' || trimmed.startsWith('~~~')) {
      return true;
    }
    return false;
  }

  void _ingestStreamingText(String chunk) {
    _lineCarry += chunk;

    while (true) {
      final nl = _lineCarry.indexOf('\n');
      if (nl == -1) break;

      final line = _lineCarry.substring(0, nl);
      _lineCarry = _lineCarry.substring(nl + 1);
      final trimmedLeft = line.trimLeft();

      if (!_inCodeFence) {
        if (trimmedLeft.startsWith('```')) {
          _inCodeFence = true;
          _codeFenceMarker = '```';
          continue;
        }
        if (trimmedLeft.startsWith('~~~')) {
          _inCodeFence = true;
          _codeFenceMarker = '~~~';
          continue;
        }
        _pendingBuffer += '$line\n';
      } else {
        if (trimmedLeft.startsWith(_codeFenceMarker)) {
          _inCodeFence = false;
          _codeFenceMarker = '';
        }
      }
    }

    // Flush the trailing incomplete line right away unless we are inside a code
    // block or holding a potential fence opening (` ``` ` / `~~~`).
    if (_lineCarry.isNotEmpty) {
      if (_inCodeFence) {
        // Inside an unclosed code fence, discard lines eagerly so memory never
        // grows while keeping the current line prefix only if it might close.
        if (!_isFenceOpeningPrefix(_lineCarry)) {
          _lineCarry = '';
        }
      } else if (!_isFenceOpeningPrefix(_lineCarry)) {
        _pendingBuffer += _lineCarry;
        _lineCarry = '';
      }
    }
  }

  void _extractSentences({
    required bool flushAll,
    required String responseId,
    String? voiceOverride,
    double? speed,
  }) {
    while (_pendingBuffer.isNotEmpty) {
      final splitAt = _findNextSplitIndex(_pendingBuffer, flushAll: flushAll);
      if (splitAt == null) break;

      final slice = _pendingBuffer.substring(0, splitAt);
      _pendingBuffer = _pendingBuffer.substring(splitAt).trimLeft();

      final cleaned = cleanForSpeech(slice);
      if (cleaned.isNotEmpty) {
        _addUtterance(
          _QueuedUtterance(
            text: cleaned,
            responseId: responseId,
            voiceOverride: voiceOverride,
            speed: speed,
          ),
        );
      }
    }

    if (flushAll && _pendingBuffer.isNotEmpty) {
      final cleaned = cleanForSpeech(_pendingBuffer);
      _pendingBuffer = '';
      if (cleaned.isNotEmpty) {
        _addUtterance(
          _QueuedUtterance(
            text: cleaned,
            responseId: responseId,
            voiceOverride: voiceOverride,
            speed: speed,
          ),
        );
      }
    }
  }

  int? _findNextSplitIndex(String text, {required bool flushAll}) {
    if (!flushAll && _hasUnclosedInlineToken(text)) {
      // Wait for closing backtick / markdown link unless buffer is huge.
      if (text.length < _hardSplitLimit) return null;
    }

    var bestSplit = -1;

    // 1. Check sentence punctuation followed by whitespace.
    for (final match in _reSentenceBreak.allMatches(text)) {
      final punct = match.group(1)!;
      final punctIdx = match.start;
      if (punct == '.' && _isNonBreakingPeriod(text, punctIdx, match.end)) {
        continue;
      }
      // Keep ellipsis followed by lowercase clause intact when mid-sentence.
      if (punct == '.' &&
          punctIdx >= 2 &&
          text.substring(punctIdx - 2, punctIdx + 1) == '...' &&
          match.end < text.length &&
          RegExp(r'^[a-z]').hasMatch(text.substring(match.end))) {
        continue;
      }
      bestSplit = match.end;
      break;
    }

    // 2. Check paragraph/line breaks (e.g. headings or bullet lists).
    final paraIdx = text.indexOf('\n\n');
    if (paraIdx != -1) {
      final candidate = paraIdx + 2;
      if (bestSplit == -1 || candidate < bestSplit) {
        if (text.substring(0, paraIdx).trim().isNotEmpty) {
          bestSplit = candidate;
        }
      }
    }

    final nlIdx = text.indexOf('\n');
    if (nlIdx != -1) {
      final prefix = text.substring(0, nlIdx).trim();
      final candidate = nlIdx + 1;
      if (prefix.length >= 8 && (bestSplit == -1 || candidate < bestSplit)) {
        bestSplit = candidate;
      }
    }

    if (bestSplit != -1) return bestSplit;
    if (flushAll) return text.length;

    // 3. Clause fallback for very long unpunctuated streams.
    if (text.length >= _clauseSplitThreshold) {
      final searchLimit =
          text.length < _hardSplitLimit ? text.length : _hardSplitLimit;
      final slice = text.substring(0, searchLimit);
      final clauseMatch = RegExp(r'[,;:\u2014]\s+').allMatches(slice);
      for (final m in clauseMatch.toList().reversed) {
        if (m.start >= _clauseMinPrefix) {
          return m.end;
        }
      }
      if (text.length >= _hardSplitLimit) {
        final spaceIdx = slice.lastIndexOf(' ');
        if (spaceIdx >= _clauseMinPrefix) return spaceIdx + 1;
        return _hardSplitLimit;
      }
    }

    return null;
  }

  static bool _hasUnclosedInlineToken(String text) {
    final backticks = '`'.allMatches(text).length;
    if (backticks.isOdd) return true;
    final lastOpen = text.lastIndexOf('[');
    if (lastOpen != -1 && text.indexOf(')', lastOpen) == -1) {
      // Looks like an unclosed `[label](url` fragment.
      if (text.indexOf('](', lastOpen) != -1) return true;
    }
    return false;
  }

  static bool _isNonBreakingPeriod(String text, int dotIdx, int afterWsIdx) {
    if (dotIdx == 0) return true;
    // Skip consecutive dots inside "..."
    if (dotIdx > 0 && text[dotIdx - 1] == '.') return false;

    final before = text.substring(0, dotIdx);
    final wordMatch = RegExp(r'([A-Za-z0-9.]+)$').firstMatch(before);
    final token = wordMatch?.group(1) ?? '';
    if (token.isEmpty) return false;

    // Numbered list item at line start ("1. First item") should stay attached.
    if (RegExp(r'^\d+$').hasMatch(token)) {
      final lineStart = before.lastIndexOf('\n') + 1;
      final prefixOnLine = before.substring(lineStart, before.length - token.length);
      if (prefixOnLine.trim().isEmpty) return true;
    }

    final lower = token.toLowerCase();
    if (_abbreviations.contains(lower)) return true;

    // Single-letter initials like "J. K. Rowling" or "U. S."
    if (token.length == 1 && RegExp(r'[A-Za-z]').hasMatch(token)) {
      if (afterWsIdx < text.length &&
          RegExp(r'^[A-Z]').hasMatch(text.substring(afterWsIdx))) {
        return true;
      }
    }

    return false;
  }

  /// Removes Markdown syntax, code blocks, URLs, emojis, and formatting symbols
  /// so only natural speakable text reaches TTS.
  static String cleanForSpeech(String text) {
    var t = text;
    t = t.replaceAll(_reFencedCode, ' ');
    t = t.replaceAllMapped(_reInlineCode, (m) => m.group(1) ?? '');
    t = t.replaceAll(_reImage, ' ');
    t = t.replaceAllMapped(_reLink, (m) => m.group(1) ?? '');
    t = t.replaceAll(_reRawUrl, ' ');
    t = t.replaceAll(_reHtmlTag, ' ');
    t = t.replaceAll(_reMdRule, ' ');
    t = t.replaceAll(_reMdTableSep, ' ');
    t = t.replaceAll(_reMdHeader, '');
    t = t.replaceAll(_reMdQuote, '');
    t = t.replaceAll(_reMdBullet, '');
    t = t.replaceAll(_reMdFormatting, '');
    t = t.replaceAll('|', ' ');
    t = t.replaceAll(_reTilde, ' ');
    t = t.replaceAll(_reEmoji, '');
    // Clean stray punctuation left after stripped markdown/urls (e.g. " , " or "()")
    t = t.replaceAll(RegExp(r'\(\s*\)'), ' ');
    t = t.replaceAll(RegExp(r'\[\s*\]'), ' ');
    t = t.replaceAll(RegExp(r'\s+([,.!?;:])'), r'$1');
    t = t.replaceAll(_reMultiSpace, ' ');
    return t.trim();
  }

  void _addUtterance(_QueuedUtterance item) {
    final normKey = item.text.toLowerCase().replaceAll(_reMultiSpace, ' ').trim();
    if (normKey.isEmpty) return;
    // Require at least one alphanumeric / non-punctuation spoken character.
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(normKey)) return;
    if (_currentResponseSeen.contains(normKey)) {
      AppLogger.debug('TtsQueue', 'Skipping duplicate within response: "$normKey"');
      return;
    }
    _currentResponseSeen.add(normKey);
    _queue.addLast(item);
    notifyListeners();
  }

  // ── Persistent Worker Loop ───────────────────────────────────────────────

  void _kickWorker() {
    if (_disposed || !_sessionActive || _paused || _workerRunning) return;
    if (_queue.isEmpty) return;
    _workerRunning = true;
    unawaited(_runWorker());
  }

  Future<void> _runWorker() async {
    try {
      while (!_disposed && _sessionActive && !_paused && _queue.isNotEmpty) {
        final epoch = _queueEpoch;
        final item = _queue.removeFirst();
        _activeItem = item;

        final becameSpeaking = !_isSpeaking;
        _isSpeaking = true;
        if (becameSpeaking) {
          onPlaybackStart?.call();
        }
        if (item.responseId != _lastSpokenResponseId) {
          _lastSpokenResponseId = item.responseId;
          onResponseStart?.call(item.responseId);
        }
        notifyListeners();

        // Preserve voice & speed settings per response/utterance.
        if (item.voiceOverride != null) {
          _tts.configure(voiceOverride: item.voiceOverride);
        }
        if (item.speed != null) {
          _tts.speed = item.speed!;
        }

        AppLogger.debug(
          'TtsQueue',
          'Speaking (${item.responseId}): "${item.text.substring(0, item.text.length.clamp(0, 60))}"',
        );

        try {
          await _tts.speakAndWait(item.text);
        } catch (e, st) {
          AppLogger.error('TtsQueue', 'speakAndWait failed', e, st);
          onPlaybackError?.call(e, st);
        }

        if (epoch != _queueEpoch || _disposed) {
          // Stopped, interrupted, or fallback-paused during speakAndWait.
          break;
        }
        _activeItem = null;
      }
    } finally {
      _workerRunning = false;
      if (!_disposed) {
        if (_sessionActive && !_paused && _queue.isNotEmpty) {
          _kickWorker();
        } else if (!_paused && _queue.isEmpty && _activeItem == null) {
          final wasSpeaking = _isSpeaking;
          _isSpeaking = false;
          _completeDrainWaiters();
          if (wasSpeaking) {
            notifyListeners();
            if (_sessionActive) {
              // Queue drained, but session stays alive for the next response.
              onPlaybackDrain?.call();
            }
          }
        }
      }
    }
  }
}

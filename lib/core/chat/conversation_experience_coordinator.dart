import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Generation phases representing response lifecycle (CHAT-002).
enum GenerationPhase {
  idle,
  queued,
  streaming,
  slowConnection,
  pausedInBackground,
  canceling,
  completed,
  failed,
}

/// Distinct response states to clearly delineate partial or interrupted generations (CHAT-009).
enum ResponseDeliveryStatus {
  completed,
  partialStreaming,
  failed,
  canceledByUser,
}

/// Export format options for conversation history (CHAT-014).
enum ConversationExportFormat {
  markdown,
  json,
  plainText,
}

/// Status payload for ongoing or completed AI generation (CHAT-002).
class GenerationStatusInfo {
  final GenerationPhase phase;
  final int elapsedMilliseconds;
  final int receivedTokens;
  final String? errorMessage;
  final bool isSlowConnection;

  const GenerationStatusInfo({
    required this.phase,
    this.elapsedMilliseconds = 0,
    this.receivedTokens = 0,
    this.errorMessage,
    this.isSlowConnection = false,
  });

  bool get isActive =>
      phase == GenerationPhase.queued ||
      phase == GenerationPhase.streaming ||
      phase == GenerationPhase.slowConnection ||
      phase == GenerationPhase.pausedInBackground;
}

/// Delivery record capturing generation outcomes (CHAT-009).
class ResponseDeliveryRecord {
  final String responseId;
  final String associatedUserMessageId;
  final ResponseDeliveryStatus status;
  final String contentSnapshot;
  final DateTime timestamp;
  final bool canRetry;
  final String? failureReason;

  const ResponseDeliveryRecord({
    required this.responseId,
    required this.associatedUserMessageId,
    required this.status,
    required this.contentSnapshot,
    required this.timestamp,
    required this.canRetry,
    this.failureReason,
  });
}

/// Context-preserving bundle for retrying failed generations (CHAT-011).
class PreservedRetryContext {
  final String originalUserMessageId;
  final String promptContent;
  final List<ChatMessage> conversationContext;
  final Map<String, dynamic> generationParameters;
  final int retryAttempt;
  final DateTime failedAt;

  const PreservedRetryContext({
    required this.originalUserMessageId,
    required this.promptContent,
    required this.conversationContext,
    this.generationParameters = const {},
    this.retryAttempt = 1,
    required this.failedAt,
  });
}

/// Search filter parameters for long conversation history (CHAT-007).
class ConversationSearchQuery {
  final String query;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? role;
  final bool pinnedOnly;

  const ConversationSearchQuery({
    required this.query,
    this.fromDate,
    this.toDate,
    this.role,
    this.pinnedOnly = false,
  });
}

/// Extracted rich text element for accessibility and screen reader support (CHAT-012).
class AccessibleRichBlock {
  final String type; // 'code', 'link', 'text', 'math'
  final String rawText;
  final String? language;
  final String? url;
  final String accessibilityLabel;

  const AccessibleRichBlock({
    required this.type,
    required this.rawText,
    this.language,
    this.url,
    required this.accessibilityLabel,
  });
}

/// Coordinator handling drafts, generation streaming states, cancellations,
/// message branching, scroll stability, and conversation exports.
///
/// Implements CHAT-001 through CHAT-015:
/// - CHAT-001: Unsent draft preservation across navigation.
/// - CHAT-002: Generation status clarity during slow or interrupted replies.
/// - CHAT-003: Response cancellation without losing user submitted prompt.
/// - CHAT-005: Clean regeneration branching without duplicating memory.
/// - CHAT-006: Sent message editing with history truncation/branching.
/// - CHAT-007: Long conversation search & jump-to-date navigation.
/// - CHAT-008: Scroll stability calculation for streaming & pagination.
/// - CHAT-009: Distinction between completed, partial, canceled, and failed states.
/// - CHAT-010: Safe handling of app backgrounding during active generation.
/// - CHAT-011: Context-preserving retries.
/// - CHAT-012: Rich text, code block, and URL accessibility parsing.
/// - CHAT-013: Safe two-step confirmation for deleting conversation history.
/// - CHAT-014: Privacy-reviewed conversation export (Markdown/JSON/Text).
/// - CHAT-015: Conversation integrity validation for long sessions.
class ConversationExperienceCoordinator {
  static const String tag = 'ConversationExperienceCoordinator';

  // CHAT-001: Unsent draft store keyed by conversation/character ID
  final Map<String, String> _draftStore = {};

  // CHAT-002 & CHAT-009: Active generation tracking
  GenerationStatusInfo _currentGenerationStatus = const GenerationStatusInfo(phase: GenerationPhase.idle);
  final List<ResponseDeliveryRecord> _deliveryRecords = [];

  // CHAT-010: Background stream buffer
  String? _backgroundPartialBuffer;
  bool _isAppBackgrounded = false;

  GenerationStatusInfo get currentGenerationStatus => _currentGenerationStatus;
  List<ResponseDeliveryRecord> get deliveryRecords => List.unmodifiable(_deliveryRecords);
  bool get isAppBackgrounded => _isAppBackgrounded;

  // ── CHAT-001: Unsent Draft Preservation ─────────────────────────────────────

  void saveDraft(String conversationId, String draftText) {
    final trimmed = draftText.trim();
    if (trimmed.isEmpty) {
      _draftStore.remove(conversationId);
    } else {
      _draftStore[conversationId] = draftText;
    }
  }

  String? getDraft(String conversationId) => _draftStore[conversationId];

  bool hasDraft(String conversationId) => _draftStore.containsKey(conversationId);

  void clearDraft(String conversationId) {
    _draftStore.remove(conversationId);
  }

  // ── CHAT-002 & CHAT-009: Generation State Tracking ──────────────────────────

  void updateGenerationStatus({
    required GenerationPhase phase,
    int elapsedMs = 0,
    int receivedTokens = 0,
    String? errorMessage,
    bool isSlowConnection = false,
  }) {
    _currentGenerationStatus = GenerationStatusInfo(
      phase: phase,
      elapsedMilliseconds: elapsedMs,
      receivedTokens: receivedTokens,
      errorMessage: errorMessage,
      isSlowConnection: isSlowConnection,
    );
  }

  void recordDeliveryOutcome(ResponseDeliveryRecord record) {
    _deliveryRecords.add(record);
    AppLogger.info(tag, 'Recorded delivery status: ${record.status.name} for response ${record.responseId}');
  }

  // ── CHAT-003: Cancel Response with Prompt Preservation ──────────────────────

  /// Cancels an in-flight generation. Ensures the submitted [userMessage]
  /// is preserved intact in conversation history, while recording the cancellation.
  List<ChatMessage> cancelGenerationWithPromptPreserved({
    required List<ChatMessage> currentHistory,
    required ChatMessage submittedUserMessage,
    String partialAssistantText = '',
  }) {
    updateGenerationStatus(phase: GenerationPhase.canceling);

    final updatedHistory = List<ChatMessage>.from(currentHistory);
    // Ensure the submitted user message is present
    if (!updatedHistory.any((m) => m.id == submittedUserMessage.id)) {
      updatedHistory.add(submittedUserMessage);
    }

    // Record delivery cancellation
    recordDeliveryOutcome(ResponseDeliveryRecord(
      responseId: 'resp_${DateTime.now().millisecondsSinceEpoch}',
      associatedUserMessageId: submittedUserMessage.id,
      status: ResponseDeliveryStatus.canceledByUser,
      contentSnapshot: partialAssistantText,
      timestamp: DateTime.now(),
      canRetry: true,
    ));

    updateGenerationStatus(phase: GenerationPhase.idle);
    return updatedHistory;
  }

  // ── CHAT-005 & CHAT-006: Regeneration & Message Editing Branching ───────────

  /// Truncates history following [targetAssistantMessageId] so regeneration
  /// replaces the assistant response cleanly without duplicate memory injections.
  List<ChatMessage> prepareHistoryForRegeneration({
    required List<ChatMessage> history,
    required String targetAssistantMessageId,
  }) {
    final index = history.indexWhere((m) => m.id == targetAssistantMessageId);
    if (index == -1) return history;

    // Retain history up to the preceding turn (the user prompt that triggered it)
    return history.sublist(0, index);
  }

  /// Edits a previously sent user message. Truncates all subsequent turns
  /// to create a clean branch and returns the modified user message.
  ({List<ChatMessage> updatedHistory, ChatMessage editedMessage}) editSentMessageAndBranch({
    required List<ChatMessage> history,
    required String userMessageId,
    required String newContent,
  }) {
    final index = history.indexWhere((m) => m.id == userMessageId);
    if (index == -1) {
      throw ArgumentError('User message with ID $userMessageId not found in history.');
    }

    final oldMessage = history[index];
    final editedMessage = ChatMessage(
      id: oldMessage.id,
      role: oldMessage.role,
      content: newContent,
      timestamp: DateTime.now(),
      isPinned: oldMessage.isPinned,
      reaction: oldMessage.reaction,
      source: oldMessage.source,
    );

    // Keep history up to index, with edited message at index
    final newHistory = history.sublist(0, index)..add(editedMessage);
    return (updatedHistory: newHistory, editedMessage: editedMessage);
  }

  // ── CHAT-007: Search & Jump-to-Date ─────────────────────────────────────────

  List<ChatMessage> searchConversation({
    required List<ChatMessage> history,
    required ConversationSearchQuery query,
  }) {
    final queryText = query.query.trim().toLowerCase();
    return history.where((msg) {
      if (queryText.isNotEmpty && !msg.content.toLowerCase().contains(queryText)) {
        return false;
      }
      if (query.role != null && msg.role != query.role) {
        return false;
      }
      if (query.pinnedOnly && !msg.isPinned) {
        return false;
      }
      final fromDate = query.fromDate;
      if (fromDate != null && msg.timestamp.isBefore(fromDate)) {
        return false;
      }
      final toDate = query.toDate;
      if (toDate != null && msg.timestamp.isAfter(toDate)) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Finds the index of the message closest to [targetDate] for jump-to-date.
  int findClosestMessageIndexByDate({
    required List<ChatMessage> history,
    required DateTime targetDate,
  }) {
    if (history.isEmpty) return -1;
    int closestIdx = 0;
    int minDiffMs = (history[0].timestamp.difference(targetDate)).inMilliseconds.abs();

    for (int i = 1; i < history.length; i++) {
      final diff = (history[i].timestamp.difference(targetDate)).inMilliseconds.abs();
      if (diff < minDiffMs) {
        minDiffMs = diff;
        closestIdx = i;
      }
    }
    return closestIdx;
  }

  // ── CHAT-008: Scroll Stability Calculation ──────────────────────────────────

  /// Computes new scroll offset after prepending older messages to maintain reading anchor.
  double computePreservedScrollOffset({
    required double currentScrollOffset,
    required double prependedContentHeight,
  }) {
    // Adding prependedContentHeight shifts the viewport down by exactly the height added above
    return currentScrollOffset + prependedContentHeight;
  }

  /// Determines whether the message list should auto-scroll to bottom during live streaming.
  /// If the user is reading back (offset > threshold above bottom), auto-scroll is suppressed.
  bool shouldAutoScrollToBottom({
    required double currentScrollOffset,
    required double maxScrollExtent,
    double threshold = 60.0,
  }) {
    final distanceFromBottom = maxScrollExtent - currentScrollOffset;
    return distanceFromBottom <= threshold;
  }

  // ── CHAT-010: App Backgrounding During Generation ───────────────────────────

  void handleAppBackgrounded({required String currentStreamSnapshot}) {
    _isAppBackgrounded = true;
    _backgroundPartialBuffer = currentStreamSnapshot;
    updateGenerationStatus(
      phase: GenerationPhase.pausedInBackground,
      receivedTokens: _currentGenerationStatus.receivedTokens,
    );
    AppLogger.info(tag, 'App backgrounded during streaming. Saved partial buffer: ${_backgroundPartialBuffer?.length ?? 0} chars');
  }

  String? handleAppForegrounded() {
    _isAppBackgrounded = false;
    final buffered = _backgroundPartialBuffer;
    _backgroundPartialBuffer = null;
    if (_currentGenerationStatus.phase == GenerationPhase.pausedInBackground) {
      updateGenerationStatus(phase: GenerationPhase.streaming);
    }
    AppLogger.info(tag, 'App restored to foreground.');
    return buffered;
  }

  // ── CHAT-011: Context-Preserving Retries ─────────────────────────────────────

  PreservedRetryContext createRetryContext({
    required String failedUserMessageId,
    required String promptContent,
    required List<ChatMessage> conversationHistory,
    Map<String, dynamic> generationParams = const {},
    int previousAttempts = 1,
  }) {
    return PreservedRetryContext(
      originalUserMessageId: failedUserMessageId,
      promptContent: promptContent,
      conversationContext: List.unmodifiable(conversationHistory),
      generationParameters: generationParams,
      retryAttempt: previousAttempts + 1,
      failedAt: DateTime.now(),
    );
  }

  // ── CHAT-012: Rich Text & Code Block Accessibility Parsing ──────────────────

  List<AccessibleRichBlock> parseAccessibleBlocks(String markdownText) {
    final blocks = <AccessibleRichBlock>[];
    final lines = markdownText.split('\n');

    bool inCodeFence = false;
    String? currentLanguage;
    final codeBuffer = StringBuffer();

    final urlRegex = RegExp(r'https?://[^\s<>)]+');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('```')) {
        if (!inCodeFence) {
          inCodeFence = true;
          currentLanguage = trimmed.substring(3).trim();
          if (currentLanguage.isEmpty) currentLanguage = 'code';
          codeBuffer.clear();
        } else {
          inCodeFence = false;
          final code = codeBuffer.toString().trim();
          blocks.add(AccessibleRichBlock(
            type: 'code',
            rawText: code,
            language: currentLanguage,
            accessibilityLabel: 'Code block in $currentLanguage: $code',
          ));
          codeBuffer.clear();
        }
        continue;
      }

      if (inCodeFence) {
        codeBuffer.writeln(line);
      } else {
        // Normal text line - check for URLs
        final match = urlRegex.firstMatch(line);
        final url = match?.group(0);
        if (url != null) {
          blocks.add(AccessibleRichBlock(
            type: 'link',
            rawText: line,
            url: url,
            accessibilityLabel: 'Link to $url: $line',
          ));
        } else if (trimmed.isNotEmpty) {
          blocks.add(AccessibleRichBlock(
            type: 'text',
            rawText: line,
            accessibilityLabel: line,
          ));
        }
      }
    }

    return blocks;
  }

  // ── CHAT-013: Safe Confirmation Before Deletion ─────────────────────────────

  bool confirmAndExecuteClear({
    required String confirmationToken,
    required String expectedToken,
    required VoidCallback onConfirmed,
  }) {
    if (confirmationToken.trim() == expectedToken.trim() && confirmationToken.isNotEmpty) {
      onConfirmed();
      AppLogger.info(tag, 'Conversation history cleared following successful token confirmation.');
      return true;
    }
    AppLogger.warn(tag, 'Clear history rejected: confirmation token mismatch.');
    return false;
  }

  // ── CHAT-014: Conversation Export with Privacy Review ───────────────────────

  String exportConversation({
    required List<ChatMessage> history,
    ConversationExportFormat format = ConversationExportFormat.markdown,
    bool redactPii = true,
    Set<String>? selectedMessageIds,
  }) {
    final filtered = selectedMessageIds != null
        ? history.where((m) => selectedMessageIds.contains(m.id)).toList()
        : history;

    final sanitizedList = filtered.map((m) {
      final text = redactPii ? _redactSensitiveTokens(m.content) : m.content;
      return {'role': m.role, 'content': text, 'timestamp': m.timestamp.toIso8601String()};
    }).toList();

    switch (format) {
      case ConversationExportFormat.json:
        return const JsonEncoder.withIndent('  ').convert(sanitizedList);

      case ConversationExportFormat.markdown:
        final buffer = StringBuffer('# Conversation Export\n\n');
        for (final m in sanitizedList) {
          final speaker = m['role'] == 'user' ? '**You**' : '**Companion**';
          buffer.writeln('$speaker (${m['timestamp']}):\n${m['content']}\n');
        }
        return buffer.toString();

      case ConversationExportFormat.plainText:
        final buffer = StringBuffer();
        for (final m in sanitizedList) {
          final speaker = m['role'] == 'user' ? 'You' : 'Companion';
          buffer.writeln('[$speaker - ${m['timestamp']}]: ${m['content']}');
        }
        return buffer.toString();
    }
  }

  String _redactSensitiveTokens(String text) {
    // Redacts common email and phone patterns for privacy export review
    final emailRegex = RegExp(r'[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\.[a-zA-Z0-9-.]+');
    final phoneRegex = RegExp(r'\b\d{3}[-.]?\d{3}[-.]?\d{4}\b');
    return text.replaceAll(emailRegex, '[EMAIL REDACTED]').replaceAll(phoneRegex, '[PHONE REDACTED]');
  }

  // ── CHAT-015: Long Session Integrity Validation ─────────────────────────────

  bool validateSessionIntegrity(
    List<ChatMessage> history, {
    int maxAllowedTurns = 2000,
  }) {
    if (history.length > maxAllowedTurns) {
      AppLogger.warn(tag, 'Session exceeds max recommended turn capacity (${history.length} > $maxAllowedTurns)');
      return false;
    }

    // Verify IDs are unique
    final ids = <String>{};
    for (final msg in history) {
      if (ids.contains(msg.id)) {
        AppLogger.error(tag, 'Integrity failure: duplicate message ID ${msg.id} found.');
        return false;
      }
      ids.add(msg.id);
    }

    return true;
  }
}

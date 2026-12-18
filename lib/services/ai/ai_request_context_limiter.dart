/// Bounds the plain-text conversation history sent to shared AI providers.
/// System instructions are preserved; oldest non-system messages are removed
/// first. The source message list is never mutated.
abstract final class AiRequestContextLimiter {
  static const int maxConversationTextChars = 5000;

  static String limitText(
    String text, {
    int maxChars = maxConversationTextChars,
  }) => text.length <= maxChars ? text : text.substring(0, maxChars);

  static List<Map<String, dynamic>> limitConversationText(
    List<Map<String, dynamic>> messages, {
    int maxChars = maxConversationTextChars,
  }) {
    if (maxChars <= 0) {
      return messages
          .where((message) => message['role'] == 'system')
          .map((message) => Map<String, dynamic>.from(message))
          .toList(growable: false);
    }

    final systemMessages = <Map<String, dynamic>>[];
    final conversationMessages = <Map<String, dynamic>>[];
    for (final message in messages) {
      final copy = Map<String, dynamic>.from(message);
      if (message['role'] == 'system') {
        systemMessages.add(copy);
      } else {
        conversationMessages.add(copy);
      }
    }

    var totalChars = conversationMessages.fold<int>(
      0,
      (total, message) => total + _textLength(message['content']),
    );
    while (totalChars > maxChars && conversationMessages.length > 1) {
      totalChars -= _textLength(conversationMessages.removeAt(0)['content']);
    }

    if (totalChars > maxChars && conversationMessages.isNotEmpty) {
      final latest = conversationMessages.last;
      latest['content'] = _truncateText(latest['content'], maxChars);
    }

    return <Map<String, dynamic>>[...systemMessages, ...conversationMessages];
  }

  static int _textLength(Object? content) {
    if (content is String) return content.length;
    if (content is List) {
      return content.whereType<Map>().fold<int>(
        0,
        (total, part) => part['type'] == 'text'
            ? total + (part['text']?.toString().length ?? 0)
            : total,
      );
    }
    return content?.toString().length ?? 0;
  }

  static Object? _truncateText(Object? content, int maxChars) {
    if (content is String) return content.substring(0, maxChars);
    if (content is List) {
      var remaining = maxChars;
      return content
          .map((part) {
            if (part is! Map || part['type'] != 'text') return part;
            final text = part['text']?.toString() ?? '';
            final keptLength = text.length.clamp(0, remaining).toInt();
            final kept = text.substring(0, keptLength);
            remaining -= kept.length;
            return <String, dynamic>{...part, 'text': kept};
          })
          .toList(growable: false);
    }
    return content;
  }
}

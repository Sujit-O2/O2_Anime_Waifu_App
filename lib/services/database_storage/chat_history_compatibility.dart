import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';

/// Compatibility helpers for histories written before profile IDs became the
/// active chat key.
class ChatHistoryCompatibility {
  const ChatHistoryCompatibility._();

  /// Returns the old persona keys that may contain history for [persona].
  /// Custom personas are kept isolated and only use their exact key.
  static List<String> personaAliases(String persona) {
    final raw = persona.trim();
    if (raw.isEmpty) return const [];
    final normalized = raw.toLowerCase().replaceAll(' ', '_');
    for (final profile in WaifuProfiles.all) {
      final keys = <String>{
        profile.id.toLowerCase(),
        profile.personaKey.toLowerCase().replaceAll(' ', '_'),
        profile.name.toLowerCase().replaceAll(' ', '_'),
      };
      if (keys.contains(normalized)) {
        return <String>{raw, profile.id, profile.personaKey}.toList();
      }
    }
    return [raw];
  }

  /// Combines history snapshots without duplicating messages copied during a
  /// previous migration. Earlier lists take precedence for matching IDs.
  static List<ChatMessage> mergeMessages(
    Iterable<List<ChatMessage>> histories,
  ) {
    final byId = <String, ChatMessage>{};
    for (final history in histories) {
      for (final message in history) {
        byId.putIfAbsent(message.id, () => message);
      }
    }
    final merged = byId.values.toList()
      ..sort((a, b) {
        final byTimestamp = a.timestamp.compareTo(b.timestamp);
        return byTimestamp != 0 ? byTimestamp : a.id.compareTo(b.id);
      });
    return merged;
  }
}

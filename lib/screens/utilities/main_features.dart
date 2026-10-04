import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:io';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/utils/api_call.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Standalone helpers extracted from `part of main.dart` (#306).
///
/// Previously `extension _MainFeaturesExtension on _ChatHomePageState`.
/// Now pure static helpers that receive what they need via params.
class ChatFeatureHelpers {
  const ChatFeatureHelpers._();

  // ── Chat Export ──────────────────────────────────────────────────────────
  static Future<String> exportChatToFile({
    required List<ChatMessage> messages,
  }) async {
    try {
      // Prefer external cache so Android share sheet can access it
      Directory? dir;
      try {
        dir = await getExternalStorageDirectory();
      } catch (_, st) {
        dir = await getTemporaryDirectory();
      }
      dir ??= await getTemporaryDirectory();

      final now = DateTime.now();
      final fname =
          's002_chat_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}.txt';
      final file = File('${dir.path}/$fname');

      final buffer = StringBuffer();
      buffer.writeln('S-002 AI Assistant — Chat Export');
      buffer.writeln('Exported: ${now.toString().substring(0, 16)}');
      buffer.writeln('=' * 50);
      buffer.writeln();

      for (final msg in messages) {
        final role = msg.role == 'user' ? 'You' : WaifuProfiles.current.name;
        final ts =
            '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}';
        buffer.writeln('[$ts] $role:');
        buffer.writeln(msg.content);
        if (msg.imagePath != null) buffer.writeln('[Image: ${msg.imagePath}]');
        buffer.writeln();
      }

      await file.writeAsString(buffer.toString());
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/plain')],
        subject: 'Zero Two Chat Export ♥',
        text:
            'My chat with Zero Two 💕  exported ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      );
      return 'Chat exported! 📄 ${messages.length} messages saved, Darling~';
    } catch (e, st) {
      return 'Export failed: $e';
    }
  }

  // ── Conversation Summary ─────────────────────────────────────────────────
  static Future<String> summarizeConversation({
    required List<ChatMessage> messages,
    required ApiService apiService,
  }) async {
    try {
      final msgs = messages.where((m) => m.content.isNotEmpty).toList();
      final recent = msgs.length > 30 ? msgs.sublist(msgs.length - 30) : msgs;
      if (recent.length < 3) {
        return 'Not enough conversation to summarize yet, Darling!';
      }
      final transcript = recent
          .map((m) {
            final roleLabel = m.role == 'user'
                ? 'User'
                : WaifuProfiles.current.name;
            return '$roleLabel: ${m.content}';
          })
          .join('\n');
      final summaryPayload = [
        {
          'role': 'system',
          'content':
              'You are Zero Two. Summarize the following conversation in 2–3 compact sentences, speaking in first person as Zero Two.',
        },
        {'role': 'user', 'content': transcript},
      ];
      final summary = await apiService.sendConversation(summaryPayload);
      return summary.isNotEmpty
          ? '📋 **Summary:**\n$summary'
          : 'I couldn\'t summarize that, Darling. Try again?';
    } catch (e, st) {
      return 'Summary failed, Darling: $e';
    }
  }
}

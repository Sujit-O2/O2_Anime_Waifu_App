import 'dart:async';

import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/database_storage/chat_history_compatibility.dart';
import 'package:anime_waifu/services/database_storage/firestore_service.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Loads the active profile's history and safely recovers older persona-keyed
/// histories into it when the profile ID changed.
class ChatHistoryRestoreService {
  const ChatHistoryRestoreService._();

  static const _cloudReadTimeout = Duration(milliseconds: 1500);

  static Future<List<ChatMessage>> load({
    required String historyId,
    required String persona,
  }) async {
    final target = historyId.trim();
    if (target.isEmpty) return const [];

    final ids = <String>{
      target,
      ...ChatHistoryCompatibility.personaAliases(persona),
    }.toList(growable: false);
    final firestore = FirestoreService();
    final cloudHistories = await Future.wait(
      ids.map((id) async {
        try {
          return await firestore
              .loadChatHistory(personaId: id)
              .timeout(_cloudReadTimeout);
        } catch (error, stack) {
          AppLogger.debug(
            'ChatHistory',
            'Cloud history read failed for $id: $error',
            error,
            stack,
          );
          return const <ChatMessage>[];
        }
      }),
    );
    final localHistories = await Future.wait(
      ids.map((id) async {
        try {
          return await LocalCacheService.loadMessages(personaId: id);
        } catch (error, stack) {
          AppLogger.debug(
            'ChatHistory',
            'Local history read failed for $id: $error',
            error,
            stack,
          );
          return const <ChatMessage>[];
        }
      }),
    );

    final histories = <List<ChatMessage>>[];
    for (var index = 0; index < ids.length; index++) {
      // Prefer the active cloud snapshot, then local, then legacy cloud/local.
      histories
        ..add(cloudHistories[index])
        ..add(localHistories[index]);
    }
    final merged = ChatHistoryCompatibility.mergeMessages(histories);
    if (merged.isEmpty) return merged;

    await LocalCacheService.saveMessages(merged, personaId: target);

    final targetCloudIds = cloudHistories.first
        .map((message) => message.id)
        .toSet();
    final hasMessagesToCopy = merged.any(
      (message) => !targetCloudIds.contains(message.id),
    );
    if (hasMessagesToCopy) {
      unawaited(
        firestore.saveChatHistory(merged, personaId: target).catchError((
          error,
        ) {
          AppLogger.debug(
            'ChatHistory',
            'Could not sync recovered history: $error',
          );
        }),
      );
    }
    return merged;
  }
}

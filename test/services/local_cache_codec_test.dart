import 'dart:convert';

import 'package:anime_waifu/core/storage/data_storage_persistence_coordinator.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/database_storage/local_cache_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy chat cache restores valid rows around malformed rows', () {
    final payload = jsonEncode([
      ChatMessage(role: 'user', content: 'first').toJson(),
      {'role': 7, 'content': 'bad role type'},
      'not a message object',
      ChatMessage(role: 'assistant', content: 'last').toJson(),
    ]);

    final restored = LocalCacheService.decodeMessagesJson(payload);

    expect(restored.map((message) => message.content), ['first', 'last']);
  });

  test('checksummed cache envelope restores valid chat messages', () {
    final row = ChatMessage(role: 'assistant', content: 'saved').toJson();
    final envelope = DataStoragePersistenceCoordinator.instance
        .createCacheEnvelope(data: [row]);

    final restored = LocalCacheService.decodeMessagesJson(
      jsonEncode(envelope.toJson()),
    );

    expect(restored.single.content, 'saved');
  });

  test('tampered cache envelope fails closed', () {
    final row = ChatMessage(role: 'assistant', content: 'saved').toJson();
    final envelope = DataStoragePersistenceCoordinator.instance
        .createCacheEnvelope(data: [row])
        .toJson();
    envelope['checksum'] = 'invalid-checksum';

    final restored = LocalCacheService.decodeMessagesJson(jsonEncode(envelope));

    expect(restored, isEmpty);
  });
}

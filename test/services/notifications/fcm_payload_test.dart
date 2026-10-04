import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/services/notifications/fcm_service.dart';

void main() {
  group('NotifPayload round-trip', () {
    test('route and messageId survive encode -> decode', () {
      const original = NotifPayload(
        messageId: 'msg_123',
        type: 'ai_image',
        route: '/ai-art-generator',
      );

      final decoded = NotifPayload.decode(original.encode());

      expect(decoded.messageId, 'msg_123');
      expect(decoded.type, 'ai_image');
      expect(decoded.route, '/ai-art-generator');
    });

    test('encode produces the canonical JSON shape', () {
      const payload = NotifPayload(messageId: 'm1', type: 'chat');
      final raw = jsonDecode(payload.encode()) as Map<String, dynamic>;

      expect(raw.keys, containsAll(<String>['messageId', 'type', 'route']));
      expect(raw['messageId'], 'm1');
      expect(raw['type'], 'chat');
      expect(raw['route'], isNull);
    });

    test('a payload without a route round-trips as route-less', () {
      final decoded = NotifPayload.decode(
        const NotifPayload(messageId: 'm2', type: 'reminder').encode(),
      );

      expect(decoded.route, isNull);
      expect(decoded.messageId, 'm2');
    });
  });

  group('NotifPayload legacy tolerance', () {
    test('bare message id (pre-K5 payload) is kept as messageId', () {
      final decoded = NotifPayload.decode('legacy-message-id-42');

      expect(decoded.messageId, 'legacy-message-id-42');
      expect(decoded.route, isNull);
      expect(decoded.type, isNull);
    });

    test('null / empty / whitespace payloads decode to an empty payload', () {
      for (final raw in <String?>[null, '', '   ']) {
        final decoded = NotifPayload.decode(raw);
        expect(decoded.messageId, isNull);
        expect(decoded.route, isNull);
        expect(decoded.type, isNull);
      }
    });

    test('non-string JSON values are dropped instead of crashing', () {
      final decoded = NotifPayload.decode('{"messageId":42,"route":true}');

      expect(decoded.messageId, isNull);
      expect(decoded.route, isNull);
    });

    test('malformed JSON does not throw', () {
      final decoded = NotifPayload.decode('{"route":');

      expect(decoded.route, isNull);
      expect(decoded.messageId, '{"route":');
    });

    test('a JSON scalar is treated as a legacy id', () {
      expect(NotifPayload.decode('12345').messageId, '12345');
      expect(NotifPayload.decode('[1,2,3]').messageId, '[1,2,3]');
    });
  });

  group('route extraction', () {
    test('route is readable straight from an encoded payload', () {
      final raw = const NotifPayload(route: '/chat').encode();

      expect(NotifPayload.decode(raw).route, '/chat');
    });

    test('whitespace around a route is normalised away', () {
      final raw = const NotifPayload(route: '  /profile  ').encode();

      expect(NotifPayload.decode(raw).route, '/profile');
    });

    test('toRemoteMessage carries the deep link and type for tap listeners', () {
      final message = NotifPayload.decode(
        const NotifPayload(
          messageId: 'm9',
          type: 'chat',
          route: '/chat',
        ).encode(),
      ).toRemoteMessage();

      expect(message.messageId, 'm9');
      expect(message.data['route'], '/chat');
      expect(message.data['type'], 'chat');
    });

    test('toRemoteMessage omits absent fields entirely', () {
      final message = NotifPayload.decode(null).toRemoteMessage();

      expect(message.messageId, isNull);
      expect(message.data, isEmpty);
    });
  });

  group('notifPayloadString', () {
    test('trims and drops empties / non-strings', () {
      expect(notifPayloadString(' /chat '), '/chat');
      expect(notifPayloadString(''), isNull);
      expect(notifPayloadString('   '), isNull);
      expect(notifPayloadString(null), isNull);
      expect(notifPayloadString(7), isNull);
    });
  });
}
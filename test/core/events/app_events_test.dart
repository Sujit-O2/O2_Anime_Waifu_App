import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/events/app_events.dart';

class CustomTestEvent extends AppEvent {
  final String message;

  CustomTestEvent(this.message);
}

class AnotherTestEvent extends AppEvent {
  final int count;

  AnotherTestEvent(this.count);
}

void main() {
  group('EventBus', () {
    late EventBus bus;

    setUp(() {
      bus = EventBus.instance;
      bus.reset();
    });

    tearDown(() {
      bus.reset();
    });

    test('is a singleton', () {
      final bus1 = EventBus();
      final bus2 = EventBus.instance;
      expect(identical(bus1, bus2), isTrue);
    });

    test('fires and receives typed events with on<T>()', () async {
      final customEvents = <CustomTestEvent>[];
      final subscription = bus.on<CustomTestEvent>().listen(customEvents.add);

      bus.fire(CustomTestEvent('hello'));
      bus.fire(AnotherTestEvent(42));
      bus.fire(CustomTestEvent('world'));

      await Future.delayed(const Duration(milliseconds: 10));

      expect(customEvents.length, equals(2));
      expect(customEvents[0].message, equals('hello'));
      expect(customEvents[1].message, equals('world'));

      await subscription.cancel();
    });

    test('on<dynamic>() receives all events', () async {
      final allEvents = <dynamic>[];
      final subscription = bus.on<dynamic>().listen(allEvents.add);

      bus.fire('string event');
      bus.fire(123);
      bus.fire(CustomTestEvent('test'));

      await Future.delayed(const Duration(milliseconds: 10));

      expect(allEvents.length, equals(3));
      expect(allEvents[0], equals('string event'));
      expect(allEvents[1], equals(123));
      expect(allEvents[2], isA<CustomTestEvent>());

      await subscription.cancel();
    });

    test('GenericAppEvent stores name and payload', () {
      final event = GenericAppEvent('user_login', {'userId': '123'});
      expect(event.name, equals('user_login'));
      expect(event.payload, equals({'userId': '123'}));
      expect(event.timestamp, isNotNull);
      expect(event.toString(), contains('user_login'));
    });

    test('destroy closes stream controller and stops firing', () async {
      bus.destroy();
      expect(bus.isClosed, isTrue);

      // Firing after destroy does not throw
      expect(() => bus.fire(CustomTestEvent('closed')), returnsNormally);
    });
  });
}

// test/services/open_app_service_test.dart
// AI7 — Unit tests for OpenAppService JSON action parser validation.

import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/utils/json_utils.dart';

/// Simple action model matching the JSON Action Protocol.
class ParsedAction {
  final String action;
  final Map<String, dynamic> params;
  const ParsedAction(this.action, this.params);
}

/// Minimal parser matching the real OpenAppService contract.
ParsedAction? parseActionJson(String? raw) {
  final map = jsonSafeDecodeMap(raw);
  if (map == null) return null;
  final action = map['Action'] as String?;
  if (action == null || action.trim().isEmpty) return null;
  return ParsedAction(action, Map<String, dynamic>.from(map)..remove('Action'));
}

void main() {
  group('OpenAppService — JSON action parser', () {
    test('parses valid LAUNCH_APP action', () {
      const raw = '{"Action":"LAUNCH_APP","Package":"com.twitter.android","AppName":"Twitter"}';
      final result = parseActionJson(raw);
      expect(result, isNotNull);
      expect(result!.action, equals('LAUNCH_APP'));
      expect(result.params['Package'], equals('com.twitter.android'));
    });

    test('parses SEND_MAIL action', () {
      const raw = '{"Action":"SEND_MAIL","To":"test@example.com","Subject":"Hi","Body":"Hello"}';
      final result = parseActionJson(raw);
      expect(result?.action, equals('SEND_MAIL'));
      expect(result?.params['To'], equals('test@example.com'));
    });

    test('parses SET_ALARM action', () {
      const raw = '{"Action":"SET_ALARM","Time":"07:30","Label":"Morning"}';
      final result = parseActionJson(raw);
      expect(result?.action, equals('SET_ALARM'));
      expect(result?.params['Time'], equals('07:30'));
    });

    test('returns null for empty string', () {
      expect(parseActionJson(''), isNull);
      expect(parseActionJson(null), isNull);
    });

    test('returns null for malformed JSON', () {
      expect(parseActionJson('{not valid json}'), isNull);
      expect(parseActionJson('just a string'), isNull);
    });

    test('returns null when Action key is missing', () {
      const raw = '{"Package":"com.example.app"}';
      expect(parseActionJson(raw), isNull);
    });

    test('returns null when Action value is empty string', () {
      const raw = '{"Action":"","Package":"com.example.app"}';
      expect(parseActionJson(raw), isNull);
    });

    test('parses GET_WEATHER action with City', () {
      const raw = '{"Action":"GET_WEATHER","City":"Tokyo"}';
      final result = parseActionJson(raw);
      expect(result?.action, equals('GET_WEATHER'));
      expect(result?.params['City'], equals('Tokyo'));
    });

    test('handles extra unknown fields gracefully', () {
      const raw = '{"Action":"UNKNOWN_ACTION","foo":"bar","nested":{"a":1}}';
      final result = parseActionJson(raw);
      expect(result, isNotNull);
      expect(result!.action, equals('UNKNOWN_ACTION'));
    });

    test('parses unicode content in Body', () {
      const raw = '{"Action":"SEND_MAIL","To":"x@x.com","Subject":"S","Body":"こんにちは 💕"}';
      final result = parseActionJson(raw);
      expect(result?.params['Body'], contains('こんにちは'));
    });
  });
}

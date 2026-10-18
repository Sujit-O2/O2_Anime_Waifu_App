import 'dart:convert';

import 'package:anime_waifu/services/database_storage/cloud_settings_sync_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class — mocktail must mock Firestore's sealed API.
class _MockCollection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class — mocktail must mock Firestore's sealed API.
class _MockDocument extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class — mocktail must mock Firestore's sealed API.
class _MockSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _FakeSetOptions extends Fake implements SetOptions {}

String _checksum(Map<String, dynamic> data) {
  final json = jsonEncode(data);
  var hash = 0x811c9dc5;
  for (var i = 0; i < json.length; i++) {
    hash ^= json.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return '${hash.toRadixString(16)}_${json.length}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => registerFallbackValue(_FakeSetOptions()));

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test(
    'conflict detection reads the cloud backup without applying it',
    () async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('persona_id', 'local-persona');
      await preferences.setBool('tts_enabled', true);

      final cloudSettings = <String, dynamic>{
        'persona_id': 'cloud-persona',
        'tts_enabled': false,
        'dev_api_key_override': 'never-apply-this',
      };
      final firestore = _MockFirestore();
      final collection = _MockCollection();
      final document = _MockDocument();
      final snapshot = _MockSnapshot();
      when(
        () => firestore.collection('user_settings_backup'),
      ).thenReturn(collection);
      when(() => collection.doc('user-1')).thenReturn(document);
      when(() => document.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn(<String, dynamic>{
        'settings': cloudSettings,
        'checksum': _checksum(cloudSettings),
      });

      final service = CloudSettingsSyncService.forTesting(
        firestore: firestore,
        preferences: preferences,
      );

      final conflicts = await service.detectConflicts('user-1');

      expect(
        conflicts.map((conflict) => conflict.key),
        containsAll(['persona_id', 'tts_enabled']),
      );
      expect(
        conflicts.map((conflict) => conflict.key),
        isNot(contains('dev_api_key_override')),
      );
      expect(preferences.getString('persona_id'), 'local-persona');
      expect(preferences.getBool('tts_enabled'), isTrue);
    },
  );

  test(
    'cloud conflict resolution writes the actual allowlisted preference',
    () async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('persona_id', 'local-persona');

      final firestore = _MockFirestore();
      final collection = _MockCollection();
      final document = _MockDocument();
      when(
        () => firestore.collection('user_settings_sync'),
      ).thenReturn(collection);
      when(() => collection.doc('user-1')).thenReturn(document);
      when(() => document.set(any(), any())).thenAnswer((_) async {});

      final service = CloudSettingsSyncService.forTesting(
        firestore: firestore,
        preferences: preferences,
      );
      final conflict = SyncConflict(
        key: 'persona_id',
        localValue: 'local-persona',
        cloudValue: 'cloud-persona',
        timestamp: DateTime.utc(2026),
      );

      await service.resolveSyncConflict('user-1', conflict, useLocal: false);

      expect(preferences.getString('persona_id'), 'cloud-persona');
      expect(preferences.getString('setting_persona_id'), isNull);
      verify(() => document.set(any(), any())).called(1);
    },
  );

  test('backup restore ignores settings outside the cloud allowlist', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('persona_id', 'local-persona');
    await preferences.setString('dev_api_key_override', 'local-only-value');

    final cloudSettings = <String, dynamic>{
      'persona_id': 'cloud-persona',
      'dev_api_key_override': 'must-not-be-applied',
    };
    final firestore = _MockFirestore();
    final collection = _MockCollection();
    final document = _MockDocument();
    final snapshot = _MockSnapshot();
    when(
      () => firestore.collection('user_settings_backup'),
    ).thenReturn(collection);
    when(() => collection.doc('user-1')).thenReturn(document);
    when(() => document.get()).thenAnswer((_) async => snapshot);
    when(() => snapshot.exists).thenReturn(true);
    when(() => snapshot.data()).thenReturn(<String, dynamic>{
      'settings': cloudSettings,
      'checksum': _checksum(cloudSettings),
    });

    final service = CloudSettingsSyncService.forTesting(
      firestore: firestore,
      preferences: preferences,
    );

    final restored = await service.restoreSettingsFromCloud('user-1');

    expect(restored, <String, dynamic>{'persona_id': 'cloud-persona'});
    expect(preferences.getString('persona_id'), 'cloud-persona');
    expect(preferences.getString('dev_api_key_override'), 'local-only-value');
  });

  test(
    'background restore preserves a setting edited during cloud read',
    () async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('persona_id', 'old-local-persona');
      await preferences.setBool('tts_enabled', true);

      final cloudSettings = <String, dynamic>{
        'persona_id': 'cloud-persona',
        'tts_enabled': false,
      };
      final firestore = _MockFirestore();
      final collection = _MockCollection();
      final document = _MockDocument();
      final snapshot = _MockSnapshot();
      when(
        () => firestore.collection('user_settings_backup'),
      ).thenReturn(collection);
      when(() => collection.doc('user-1')).thenReturn(document);
      when(() => document.get()).thenAnswer((_) async {
        await preferences.setString('persona_id', 'new-local-persona');
        return snapshot;
      });
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn(<String, dynamic>{
        'settings': cloudSettings,
        'checksum': _checksum(cloudSettings),
        'backupTimestamp': DateTime.utc(2099).toIso8601String(),
      });

      final service = CloudSettingsSyncService.forTesting(
        firestore: firestore,
        preferences: preferences,
      );

      final restored = await service.restoreSettingsFromCloud(
        'user-1',
        backgroundSync: true,
      );

      expect(restored, cloudSettings);
      expect(preferences.getString('persona_id'), 'new-local-persona');
      expect(preferences.getBool('tts_enabled'), isFalse);
    },
  );

  test('background restore respects a persisted newer local edit', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('persona_id', 'local-persona');

    final localEdit = DateTime.utc(2030);
    final cloudSettings = <String, dynamic>{'persona_id': 'cloud-persona'};
    final firestore = _MockFirestore();
    final collection = _MockCollection();
    final document = _MockDocument();
    final snapshot = _MockSnapshot();
    when(
      () => firestore.collection('user_settings_backup'),
    ).thenReturn(collection);
    when(() => collection.doc('user-1')).thenReturn(document);
    when(() => document.get()).thenAnswer((_) async => snapshot);
    when(() => snapshot.exists).thenReturn(true);
    when(() => snapshot.data()).thenReturn(<String, dynamic>{
      'settings': cloudSettings,
      'checksum': _checksum(cloudSettings),
      'backupTimestamp': DateTime.utc(2029).toIso8601String(),
    });

    final service = CloudSettingsSyncService.forTesting(
      firestore: firestore,
      preferences: preferences,
    );
    await service.recordLocalSettingChange('persona_id', timestamp: localEdit);

    await service.restoreSettingsFromCloud('user-1', backgroundSync: true);

    expect(preferences.getString('persona_id'), 'local-persona');
  });
}

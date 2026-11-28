import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/app_providers.dart';
import 'package:anime_waifu/core/providers/chat_provider.dart';
import 'package:anime_waifu/core/providers/companion_profile_provider.dart';
import 'package:anime_waifu/core/providers/persona_provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/core/providers/theme_provider.dart';
import 'package:anime_waifu/core/providers/voice_provider.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';
import 'package:anime_waifu/services/security_privacy/privacy_mode_service.dart';
import 'package:anime_waifu/services/waifu_profile_applier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../utils/method_channel_mocks.dart';

void _setUpSqfliteMock() {
  databaseFactoryOrNull ??= databaseFactorySqflitePlugin;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('com.tekartik.sqflite'), (
        call,
      ) async {
        switch (call.method) {
          case 'getDatabasesPath':
            return '/tmp/waifu_switch_test_dbs';
          case 'openDatabase':
            return 1;
          case 'query':
            return <Map<String, Object?>>[];
          case 'rawInsert':
          case 'insert':
            return 1;
          case 'update':
            return 1;
          case 'delete':
            return 1;
          case 'execute':
            return null;
          default:
            return null;
        }
      });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    _setUpSqfliteMock();
    MethodChannelMocks.setUp();
    FlutterSecureStorage.setMockInitialValues({});
    PrivacyModeService.instance.crashlyticsOverride = (_) async {};
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues({
      PrefsKeys.zeroTelemetryMode: true,
    });
    await PrefsCache.ensureInitialized();
  });

  tearDown(MethodChannelMocks.tearDown);

  testWidgets('WaifuProfileApplier.apply switches from Zero Two to Mikasa completely', (
    tester,
  ) async {
    final themeProvider = ThemeProvider();
    final settingsProvider = SettingsProvider();
    final personaProvider = PersonaProvider();
    final chatProvider = ChatProvider();
    final companionProfiles = CompanionProfileProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: personaProvider),
          ChangeNotifierProvider.value(value: chatProvider),
          ChangeNotifierProvider.value(value: companionProfiles),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    await WaifuProfileApplier.apply(context, 'mikasa');
                  },
                  child: const Text('Switch to Mikasa'),
                ),
              );
            },
          ),
        ),
      ),
    );

    // Initial state: Zero Two
    expect(WaifuProfiles.current.id, 'zero_two');
    expect(themeProvider.mode, AppThemeMode.zeroTwo);

    // Apply switch
    final buildContext = tester.element(find.byType(ElevatedButton));
    await WaifuProfileApplier.apply(buildContext, 'mikasa');
    await tester.pump(const Duration(milliseconds: 100));

    // Verify Theme
    expect(themeProvider.mode, AppThemeMode.infernoCore);
    expect(themeNotifier.value, AppThemeMode.infernoCore);

    // Verify Outfit
    expect(settingsProvider.selectedOutfit, 'assets/img/mikasa/bg.webp');

    // Verify Persona & Waifu Identity
    expect(personaProvider.selectedPersona, 'Mikasa');
    expect(chatProvider.selectedPersona, 'Mikasa');
    expect(WaifuProfiles.current.id, 'mikasa');
    expect(WaifuProfiles.current.name, 'Mikasa Ackerman');
    expect(WaifuProfiles.current.avatar, 'assets/img/mikasa/avatar.webp');
    expect(WaifuProfiles.current.outfit, 'assets/img/mikasa/bg.webp');
    expect(
      WaifuProfiles.normalize(
        PrefsCache.instance.getString(PrefsKeys.selectedPersona),
      ),
      'mikasa',
    );

    // Verify Companion Profile
    expect(companionProfiles.active, isNotNull);
    expect(companionProfiles.active!.personaId, 'mikasa');
    expect(chatProvider.chatHistoryId, companionProfiles.active!.id);
  });

  testWidgets('LauncherShell rebuilds tabs with mikasa keys when persona changes', (
    tester,
  ) async {
    final themeProvider = ThemeProvider();
    final settingsProvider = SettingsProvider();
    final personaProvider = PersonaProvider();
    final chatProvider = ChatProvider();
    final companionProfiles = CompanionProfileProvider();
    final voiceProvider = VoiceProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeProvider),
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: personaProvider),
          ChangeNotifierProvider.value(value: chatProvider),
          ChangeNotifierProvider.value(value: companionProfiles),
          ChangeNotifierProvider.value(value: voiceProvider),
        ],
        child: const MaterialApp(
          home: LauncherShell(
            chatWidget: Text('Chat Content'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Initially zero_two keys
    expect(
      find.byKey(const ValueKey('launcher_home_zero_two_Default')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('chat_tab_zero_two_Default'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    // Switch persona
    await personaProvider.setPersona('Mikasa');
    await tester.pump(const Duration(milliseconds: 50));

    // Mikasa keys now present, zero_two removed
    expect(
      find.byKey(const ValueKey('launcher_home_zero_two_Default')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('launcher_home_mikasa_Mikasa')),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('chat_tab_mikasa_Mikasa'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'Cold start app bootstrap restores Mikasa and does not revert to Zero Two',
    (tester) async {
      // Pre-seed SharedPreferences as if Mikasa was selected before app was killed
      PrefsCache.reset();
      SharedPreferences.setMockInitialValues({
        PrefsKeys.selectedPersona: 'mikasa',
        PrefsKeys.appThemeIndex: AppThemeMode.values.indexOf(AppThemeMode.infernoCore),
        PrefsKeys.outfitV1: 'assets/img/mikasa/bg.webp',
        PrefsKeys.zeroTelemetryMode: true,
      });
      await PrefsCache.ensureInitialized();
      themeNotifier.value = AppThemeMode.infernoCore;

      await tester.pumpWidget(
        const AppProviders(
          child: MaterialApp(
            home: Scaffold(body: Text('Loaded')),
          ),
        ),
      );

      // Run post-frame callback
      await tester.pump();
      // Allow AppBootstrap to finish
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Loaded'), findsOneWidget);

      final element = tester.element(find.text('Loaded'));
      final themeProvider = element.read<ThemeProvider>();
      final settingsProvider = element.read<SettingsProvider>();
      final personaProvider = element.read<PersonaProvider>();
      final chatProvider = element.read<ChatProvider>();
      final companionProfiles = element.read<CompanionProfileProvider>();

      // Must remain Mikasa — NOT revert to zero_two
      expect(WaifuProfiles.current.id, 'mikasa');
      expect(themeProvider.mode, AppThemeMode.infernoCore);
      expect(themeNotifier.value, AppThemeMode.infernoCore);
      expect(settingsProvider.selectedOutfit, 'assets/img/mikasa/bg.webp');
      expect(personaProvider.selectedPersona, 'Mikasa');
      expect(chatProvider.selectedPersona, 'Mikasa');
      expect(companionProfiles.active, isNotNull);
      expect(companionProfiles.active!.personaId, 'mikasa');
    },
  );
}

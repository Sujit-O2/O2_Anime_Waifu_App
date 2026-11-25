import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/notifiers/theme_notifiers.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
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
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    PrivacyModeService.instance.setEnabled(true);
    SharedPreferences.setMockInitialValues({});
    await PrefsCache.ensureInitialized();
  });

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
}

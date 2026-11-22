import 'dart:io';
import 'dart:ui' as ui;

import 'package:anime_waifu/app.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/core/prefs_keys.dart';
import 'package:anime_waifu/core/providers/app_providers.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/l10n/app_localizations.dart';
import 'package:anime_waifu/screens/chat/chat_home_page.dart';
import 'package:anime_waifu/screens/launcher/o2_launcher_home.dart';
import 'package:anime_waifu/screens/utilities/comprehensive_features_hub.dart';
import 'package:anime_waifu/screens/utilities/editable_profile_page.dart';
import 'package:anime_waifu/screens/utilities/features_hub_page.dart';
import 'package:anime_waifu/screens/utilities/main_settings.dart';
import 'package:anime_waifu/widgets/app_lock_wrapper.dart';
import 'package:anime_waifu/widgets/chat_header_area.dart';
import 'package:anime_waifu/widgets/premium_dialogs.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await PrefsCache.ensureInitialized();
    final now = DateTime.now();
    await PrefsCache.instance.setString(
      PrefsKeys.lastSummaryDate,
      '${now.year}-${now.month}-${now.day}',
    );
    try {
      await Firebase.initializeApp();
    } catch (_) {}
    await initServiceLocator();
  });

  testWidgets('capture UI baseline at the configured Android size', (
    tester,
  ) async {
    const sizeLabel = String.fromEnvironment(
      'baselineSize',
      defaultValue: '360x800',
    );
    await pumpAndRender(tester);

    await captureScreen(tester, sizeLabel, '00_launch', const O2LauncherHome());

    await captureScreen(tester, sizeLabel, '01_chat', const ChatHomePage());

    await captureScreen(
      tester,
      sizeLabel,
      '02_companion_header',
      const _CompanionHeaderProbe(),
    );

    await captureScreen(
      tester,
      sizeLabel,
      '03_explore',
      const FeaturesHubPage(),
    );

    await captureScreen(
      tester,
      sizeLabel,
      '04_main_dialog',
      const _ModalProbe(kind: _ModalKind.dialog),
      openModal: true,
    );

    await captureScreen(
      tester,
      sizeLabel,
      '05_bottom_sheet',
      const _ModalProbe(kind: _ModalKind.bottomSheet),
      openModal: true,
    );

    await captureScreen(
      tester,
      sizeLabel,
      '06_all_features',
      const ComprehensiveFeaturesHub(),
    );

    await captureScreen(
      tester,
      sizeLabel,
      '07_settings',
      const SettingsPage(onNavigate: _noopNavigate),
    );

    await captureScreen(
      tester,
      sizeLabel,
      '08_profile',
      const EditableProfilePage(),
    );
  });
}

void _noopNavigate(int index) {}

Future<void> pumpAndRender(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Size _baselineSize(String sizeLabel) {
  switch (sizeLabel) {
    case '412x915':
      return const Size(412, 915);
    case '360x800':
      return const Size(360, 800);
    default:
      throw ArgumentError.value(sizeLabel, 'sizeLabel');
  }
}

Future<void> captureScreen(
  WidgetTester tester,
  String sizeLabel,
  String name,
  Widget child, {
  bool openModal = false,
}) async {
  final size = _baselineSize(sizeLabel);
  final boundaryKey = GlobalKey();
  await tester.pumpWidget(
    _BaselineHarness(
      key: ValueKey('$sizeLabel-$name'),
      boundaryKey: boundaryKey,
      size: size,
      child: child,
    ),
  );
  await pumpAndRender(tester);

  if (openModal) {
    await tester.tap(find.byKey(const Key('open-modal')));
    await pumpAndRender(tester);
  }

  final renderObject = boundaryKey.currentContext?.findRenderObject();
  if (renderObject is! RenderRepaintBoundary) {
    throw StateError('Baseline render boundary is unavailable for $name');
  }
  final image = await renderObject.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) {
    throw StateError('Baseline PNG encoding failed for $name');
  }
  final bytes = byteData.buffer.asUint8List();
  final externalDir = await getExternalStorageDirectory();
  if (externalDir == null) {
    throw StateError('External storage directory is unavailable');
  }
  final outputDir = Directory('${externalDir.path}/ui_baseline/$sizeLabel');
  await outputDir.create(recursive: true);
  final file = File('${outputDir.path}/$name.png');
  await file.writeAsBytes(bytes);
}

class _BaselineHarness extends StatefulWidget {
  final GlobalKey boundaryKey;
  final Size size;
  final Widget child;

  const _BaselineHarness({
    super.key,
    required this.boundaryKey,
    required this.size,
    required this.child,
  });

  @override
  State<_BaselineHarness> createState() => _BaselineHarnessState();
}

class _BaselineHarnessState extends State<_BaselineHarness> {
  final GlobalKey<AppLockWrapperState> _lockKey =
      GlobalKey<AppLockWrapperState>();

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppThemes.getLightTheme(AppThemeMode.zeroTwo),
        darkTheme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
        themeMode: ThemeMode.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) {
          final media =
              MediaQuery.maybeOf(
                context,
              )?.copyWith(size: widget.size, devicePixelRatio: 2.0) ??
              MediaQueryData(size: widget.size, devicePixelRatio: 2.0);
          return MediaQuery(
            data: media,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: widget.size.width,
              maxHeight: widget.size.height,
              child: SizedBox(
                width: widget.size.width,
                height: widget.size.height,
                child: RepaintBoundary(
                  key: widget.boundaryKey,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
        home: AppLockScopeData(
          lockKey: _lockKey,
          child: Material(child: widget.child),
        ),
      ),
    );
  }
}

class _CompanionHeaderProbe extends StatelessWidget {
  const _CompanionHeaderProbe();

  @override
  Widget build(BuildContext context) {
    final assetPath = context.read<SettingsProvider>().chatImageAsset;
    return Scaffold(
      body: SafeArea(
        child: ChatHeaderArea(
          isSpeaking: false,
          isListening: false,
          wakeWordEnabledByUser: true,
          wakeWordRunning: true,
          apiKeyStatus: 'connected',
          liteModeEnabled: false,
          imageProviderFor:
              ({required String assetPath, required String? customPath}) =>
                  AssetImage(assetPath),
          chatImageAsset: assetPath,
          effectiveChatCustomPath: null,
          onLogoTap: () {},
          assistantModeEnabled: true,
          isChatSearchActive: false,
          onChatSearchActiveChanged: (_) {},
          onChatSearchClear: () {},
          wakeWordReady: true,
          initWakeWord: () async {},
          ensureWakeWordActive: () async {},
          mounted: true,
          wakeEffectVisible: false,
          isBusy: false,
          onMicTap: () {},
          onAssistantModeChanged: (_) {},
          onStopGeneration: () {},
          onClearChat: () {},
          onExportChat: () {},
          onCycleAmbience: () {},
          onAutoScrollChanged: (_) {},
        ),
      ),
    );
  }
}

enum _ModalKind { dialog, bottomSheet }

class _ModalProbe extends StatelessWidget {
  final _ModalKind kind;

  const _ModalProbe({required this.kind});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          key: const Key('open-modal'),
          onPressed: () {
            switch (kind) {
              case _ModalKind.dialog:
                PremiumDialogs.showConfirmation(
                  context: context,
                  title: 'Clear conversation?',
                  message:
                      'This removes the current chat history from this device.',
                  confirmText: 'Clear',
                  cancelText: 'Keep',
                  isDestructive: true,
                );
              case _ModalKind.bottomSheet:
                PremiumBottomSheet.show(
                  context: context,
                  title: 'Quick actions',
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: Icon(Icons.photo_library_outlined),
                        title: Text('Open gallery'),
                      ),
                      ListTile(
                        leading: Icon(Icons.apps_outlined),
                        title: Text('App launcher'),
                      ),
                      ListTile(
                        leading: Icon(Icons.search_rounded),
                        title: Text('Web search'),
                      ),
                    ],
                  ),
                );
            }
          },
          child: const Text('Open modal'),
        ),
      ),
    );
  }
}

// FEAT-DEV-001: Golden UI screenshot tests using golden_toolkit.
//
// Run:  flutter test test/golden/ --update-goldens   (first run, writes PNGs)
// Then: flutter test test/golden/                    (regression check)
//
// Pattern mirrors test/goldens/golden_test.dart: loadAppFonts() in setUpAll,
// testGoldens + pumpWidgetBuilder + screenMatchesGolden. Only standalone
// widgets (no Firebase / Provider / network) are covered so the suite
// runs in a plain `flutter test` environment.

import 'package:anime_waifu/widgets/empty_state_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ignore: depend_on_referenced_packages
import 'package:golden_toolkit/golden_toolkit.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: ThemeData.dark(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

/// Stand-in chat bubble (same visual contract as the stub in
/// test/goldens/golden_test.dart) — the real bubble pulls in providers,
/// image prefetch and markdown, which are out of scope for a golden test.
Widget _chatBubble({required bool isUser, required String text}) => Container(
  constraints: const BoxConstraints(maxWidth: 280),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  decoration: BoxDecoration(
    color: isUser ? const Color(0xFFFF0057) : const Color(0xFF2A0035),
    borderRadius: const BorderRadius.all(Radius.circular(18)),
  ),
  child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 14)),
);

/// Stand-in pomodoro card — the real PomodoroTimerWidget owns timers,
/// ticker state and PrefsCache I/O, so cover its static visual instead.
Widget _pomodoroCard() => const Card(
  child: Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer, size: 32),
        SizedBox(height: 8),
        Text('25:00', style: TextStyle(fontSize: 32)),
        SizedBox(height: 4),
        Text('Focus session'),
      ],
    ),
  ),
);

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });

  group('Golden UI tests', () {
    testGoldens('chat bubble — user message', (tester) async {
      await tester.pumpWidgetBuilder(
        _wrap(
          Align(
            alignment: Alignment.centerRight,
            child: _chatBubble(isUser: true, text: 'Hello Darling!'),
          ),
        ),
        surfaceSize: const Size(360, 120),
      );
      await screenMatchesGolden(tester, 'chat_bubble_user');
    });

    testGoldens('pomodoro card', (tester) async {
      await tester.pumpWidgetBuilder(
        _wrap(Center(child: _pomodoroCard())),
        surfaceSize: const Size(360, 240),
      );
      await screenMatchesGolden(tester, 'pomodoro_card');
    });

    testGoldens('settings tile', (tester) async {
      await tester.pumpWidgetBuilder(
        _wrap(
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Notifications'),
            subtitle: const Text('Episode alerts'),
            trailing: Switch(value: true, onChanged: (_) {}),
          ),
        ),
        surfaceSize: const Size(360, 120),
      );
      await screenMatchesGolden(tester, 'settings_tile');
    });

    testGoldens('empty state', (tester) async {
      await tester.pumpWidgetBuilder(
        _wrap(
          const EmptyStateWidget(
            icon: Icons.book,
            title: 'No titles tracked',
            subtitle: 'Search to add one',
          ),
        ),
        surfaceSize: const Size(360, 240),
      );
      await screenMatchesGolden(tester, 'empty_state');
    });
  });
}

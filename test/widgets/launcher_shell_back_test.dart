import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/home/launcher_shell.dart';

void main() {
  group('DoubleBackExitGate', () {
    test('first press only arms and runs the hint, second press exits', () {
      int hints = 0;
      int exits = 0;
      final DoubleBackExitGate gate = DoubleBackExitGate(
        onFirstBack: () => hints++,
        onExit: () => exits++,
      );
      addTearDown(gate.dispose);

      expect(gate.registerBackPress(), isFalse);
      expect(gate.isArmed, isTrue);
      expect(hints, 1);
      expect(exits, 0);

      expect(gate.registerBackPress(), isTrue);
      expect(exits, 1);
      expect(gate.isArmed, isFalse);
    });

    test('dispose clears the armed state', () {
      final DoubleBackExitGate gate = DoubleBackExitGate();
      gate.registerBackPress();
      expect(gate.isArmed, isTrue);

      gate.dispose();

      expect(gate.isArmed, isFalse);
    });

    testWidgets('a press after the timeout arms again instead of exiting',
        (tester) async {
      int exits = 0;
      final DoubleBackExitGate gate = DoubleBackExitGate(
        onExit: () => exits++,
      );
      addTearDown(gate.dispose);

      expect(gate.registerBackPress(), isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(gate.isArmed, isFalse);

      expect(gate.registerBackPress(), isFalse);
      expect(gate.isArmed, isTrue);
      expect(exits, 0);

      gate.dispose();
    });
  });

  group('back press flow', () {
    late List<MethodCall> platformCalls;

    /// Pumps a host that wires a [DoubleBackExitGate] into a `PopScope` the same
    /// way `_LauncherShellState` does, so the two-step back flow can be driven
    /// without booting the launcher home (which needs platform plugins).
    Future<void> pumpBackHost(
      WidgetTester tester, {
      required void Function(int presses) onBack,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: _BackHost(onBack: onBack),
        ),
      );
    }

    setUp(() {
      platformCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform,
              (MethodCall call) async {
        platformCalls.add(call);
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('second back press within the window exits, first does not',
        (tester) async {
      final List<int> results = <int>[];
      await pumpBackHost(tester, onBack: results.add);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(results, <int>[0]);
      expect(_popCalls(platformCalls), isEmpty);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(results, <int>[0, 1]);
      expect(_popCalls(platformCalls), hasLength(1));
    });

    testWidgets('a second back press after the window does not exit',
        (tester) async {
      final List<int> results = <int>[];
      await pumpBackHost(tester, onBack: results.add);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));

      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(results, <int>[0, 0]);
      expect(_popCalls(platformCalls), isEmpty);
    });

    testWidgets('disposing the host cancels the pending exit timer',
        (tester) async {
      await pumpBackHost(tester, onBack: (_) {});

      await tester.binding.handlePopRoute();
      await tester.pump();
      // The test binding fails the test if a timer outlives the widget tree, so
      // unmounting without cancelling would surface here.
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump(const Duration(seconds: 3));
    });
  });
}

Iterable<MethodCall> _popCalls(List<MethodCall> calls) =>
    calls.where((MethodCall call) => call.method == 'SystemNavigator.pop');

/// Mirrors the back handling of `_LauncherShellState` for the launcher root:
/// the first press arms the exit gate, the second one within the window pops.
class _BackHost extends StatefulWidget {
  const _BackHost({required this.onBack});

  final void Function(int presses) onBack;

  @override
  State<_BackHost> createState() => _BackHostState();
}

class _BackHostState extends State<_BackHost> {
  late final DoubleBackExitGate _gate = DoubleBackExitGate(
    onExit: SystemNavigator.pop,
  );

  @override
  void dispose() {
    _gate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, Object? _) {
          if (didPop) return;
          widget.onBack(_gate.registerBackPress() ? 1 : 0);
        },
        child: const SizedBox.expand(),
      ),
    );
  }
}
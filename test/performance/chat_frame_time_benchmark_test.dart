library;

import 'package:anime_waifu/core/theme/app_theme_extension.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/widgets/chat_message_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const int _messageCount = 600;
const int _frames = 120;

// Minimal chat message used by the benchmark.
List<ChatMessage> _messages() {
  return List.generate(_messageCount, (i) {
    final isUser = i.isEven;
    return ChatMessage(
      id: 'm$i',
      role: isUser ? 'user' : 'assistant',
      content: 'Benchmark message $i from ${isUser ? 'user' : 'assistant'}',
    );
  });
}

// MaterialApp carrying the AppThemeTokens extension so `context.appTokens`
// resolves. Only the tokens the benchmark touches are populated.
ThemeData _theme() {
  return ThemeData(
    useMaterial3: true,
    extensions: [AppThemeTokens.fallback()],
  );
}

/// Times `builder()` N times in a row (same frame loop a real frame scheduler
/// runs), then reports min/mean/max and the equivalent FPS for one pass.
Map<String, dynamic> _bench(
  Widget Function(BuildContext) builder, {
  required BuildContext context,
  required int frames,
}) {
  final times = <double>[];
  for (int i = 0; i < frames; i++) {
    final start = DateTime.now().microsecondsSinceEpoch;
    builder(context);
    times.add((DateTime.now().microsecondsSinceEpoch - start) / 1000.0);
  }
  final sorted = List<double>.from(times)..sort();
  final mean = times.reduce((a, b) => a + b) / times.length;
  return {
    'min': sorted.first,
    'mean': mean,
    'max': sorted.last,
    'fps': (1000.0 / (mean > 0 ? mean : 0.001)).toStringAsFixed(1),
  };
}

void main() {
  group('ChatMessageList frame-time benchmark (desktop)', () {
    late List<ChatMessage> messages;
    late Widget Function(BuildContext) builder;

    setUp(() {
      messages = _messages();
      builder = (context) {
        return ChatMessageList(
          messages: messages,
          pastMessages: const [],
          chatSearchQuery: '',
          isChatSearchActive: false,
          chatSearchController: TextEditingController(),
          swipeCount: 0,
          isBusy: false,
          currentMoodLabel: 'neutral',
          currentVoiceText: '',
          bubbleBuilder: (context, msg, {required bool isGhost}) =>
              Container(),
          typingIndicator: const SizedBox.shrink(),
          mounted: true,
        );
      };
    });

    testWidgets('records one full build pass per frame over $_frames frames',
        (tester) async {
      await tester.pumpWidget(MaterialApp(theme: _theme(), home: Container()));
      await tester.pump(); // mount material app

      final context = tester.element(find.byType(Container));
      final bench = _bench(builder, context: context, frames: _frames);
      final minMs = bench['min'] as double;
      final meanMs = bench['mean'] as double;
      final maxMs = bench['max'] as double;
      final fps = bench['fps'] as String;

      // Sanity: a build pass must not be the thing dominating the frame.
      expect(minMs, lessThan(16.0), reason: 'typical 60 FPS frame is 16.67 ms');
      expect(meanMs, lessThan(16.0));
      debugPrint('ChatMessageList bench: min=${minMs.toFixedAsDouble(2)} ms, '
          'mean=${meanMs.toFixedAsDouble(2)} ms, max=${maxMs.toFixedAsDouble(2)} ms, '
          'equiv $fps FPS, frames=$_frames, messages=$_messageCount');
    });
  });
}

extension on double {
  double toFixedAsDouble(int fractionDigits) =>
      double.parse(toStringAsFixed(fractionDigits));
}

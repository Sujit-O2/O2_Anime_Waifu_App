import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/services/ai_personalization/mood_service.dart';
import 'package:anime_waifu/widgets/launcher/conversation_context_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    PrefsCache.reset();
    SharedPreferences.setMockInitialValues({});
    await PrefsCache.ensureInitialized();
    MoodService();
  });

  testWidgets('ConversationContextWidget renders without error', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SettingsProvider(),
        child: const MaterialApp(
          home: Scaffold(
            body: ConversationContextWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ConversationContextWidget), findsOneWidget);
  });
}

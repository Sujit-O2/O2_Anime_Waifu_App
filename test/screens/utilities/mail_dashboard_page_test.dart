import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/screens/utilities/mail_dashboard_page.dart';
import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'user_profile_email': 'sujitswain077@gmail.com',
    });
    await PrefsCache.ensureInitialized();
    await UserProfileService.instance.load();
    EmailService.instance.configure(
      gmailUserOverride: 'sujitswain077@gmail.com',
      gmailAppPasswordOverride: 'test-app-password',
    );
  });

  tearDown(() {
    EmailService.instance.resetOverrides();
  });

  testWidgets('Mail Dashboard maps sender, receiver, and delivery metrics', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.getDarkTheme(AppThemeMode.zeroTwo),
        home: const MailDashboardPage(),
      ),
    );
    await tester.pump();

    expect(find.text('Mail Dashboard'), findsOneWidget);
    expect(find.text('sujitswain077@gmail.com'), findsWidgets);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Attempts'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Queued'), findsOneWidget);
    expect(find.text('Success rate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

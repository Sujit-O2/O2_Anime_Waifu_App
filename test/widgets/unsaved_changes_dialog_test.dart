import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/widgets/profile/unsaved_changes_dialog.dart';

void main() {
  group('UnsavedChangesDialog (PROFILE-002)', () {
    testWidgets('renders empty dialog widget without error', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: UnsavedChangesDialog(),
          ),
        ),
      );
      expect(find.byType(UnsavedChangesDialog), findsOneWidget);
    });

    test('static show method executes', () async {
      final res = await UnsavedChangesDialog.show();
      expect(res, isNull);
    });

    test('instance show method executes', () async {
      const dialog = UnsavedChangesDialog();
      final res = await dialog.show();
      expect(res, isNull);
    });
  });
}

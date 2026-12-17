import 'dart:convert';

import 'package:first_test_app/l10n/app_localizations.dart';
import 'package:first_test_app/screens/journal_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final language in ['tr', 'en']) {
    testWidgets('$language: save dismisses keyboard and preserves edits', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: JournalView(onUserXpGained: (_) {})),
        ),
      );
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Bugünkü notum / My journal');
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      final save = find.widgetWithText(
        ElevatedButton,
        language == 'tr' ? 'Kaydet' : 'Save',
      );
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> database() =>
          json.decode(prefs.getString('daily_database')!)
              as Map<String, dynamic>;
      expect(database().values.single['journal'], 'Bugünkü notum / My journal');

      await tester.enterText(field, 'Düzenlenen not / Edited entry');
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      // Tap the blank gap between the journal input and the Save button.
      await tester.tapAt(tester.getBottomLeft(field) + const Offset(10, 6));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Düzenlenen not / Edited entry',
      );
      expect(database().values.single['journal'], 'Bugünkü notum / My journal');

      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(database().values.single['journal'], 'Düzenlenen not / Edited entry');
      expect(tester.takeException(), isNull);
    });
  }
}

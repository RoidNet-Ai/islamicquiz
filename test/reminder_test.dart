import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/reminder_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

void main() {
  testWidgets('reminder is off by default and stays off without permission', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ReminderTile(lang: 'en')),
      ),
    );
    await tester.pumpAndSettle();
    final sw = find.byKey(const Key('reminder_switch'));
    expect(tester.widget<SwitchListTile>(sw).value, isFalse);
    await tapVisible(tester, sw);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(sw).value, isFalse);
  });

  testWidgets('the sheet says when it would fire and what it would say', (
    tester,
  ) async {
    for (final lang in ['ar', 'en']) {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ReminderTile(lang: lang)),
        ),
      );
      await tester.pumpAndSettle();
      final s = S(lang);
      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('reminder_switch')),
      );
      expect(sw.value, isFalse, reason: '$lang starts off');
      // Off is not a reason to hide the time or the notification it sends.
      expect(
        find.byKey(const Key('reminder_time_row')),
        findsOneWidget,
        reason: lang,
      );
      expect(find.text(s.t('reminder_time')), findsOneWidget, reason: lang);
      expect(find.text(s.numerals('19:00')), findsOneWidget, reason: lang);
      expect(find.text(s.t('reminder_preview')), findsOneWidget, reason: lang);
      expect(find.text(s.t('reminder_notif')), findsOneWidget, reason: lang);
      expect(find.text(s.t('reminder_body')), findsOneWidget, reason: lang);
      expect(find.text(s.t('reminder_note')), findsOneWidget, reason: lang);
    }
  });
}

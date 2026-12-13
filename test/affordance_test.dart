// Nothing may look like a control and do nothing when it is pressed.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/settings/settings_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('tapping the round card opens the category list', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    // The card looks like one big control, so it has to behave like one.
    await tapVisible(t, find.text(S('ar').t('hub_round')));
    await t.pumpAndSettle();
    expect(find.text(S('ar').t('choose_cat')), findsOneWidget);
  });

  testWidgets('the counts on the hub are labels, not chips', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    expect(find.byType(Chip), findsNothing);
    final s = S('ar');
    expect(
      find.text(
        s.t('hub_questions').replaceAll('{n}', s.digits(allQuestions.length)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the settings footer is not shaped like a tappable row', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: const RoidnetSettingsPage(),
      ),
    );
    await t.pumpAndSettle();
    final footer = find.textContaining('Version');
    expect(footer, findsOneWidget);
    expect(
      find.ancestor(of: footer, matching: find.byType(ListTile)),
      findsNothing,
      reason: 'a version row among tappable rows must not invite a dead tap',
    );
  });
}

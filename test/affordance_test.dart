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
  setUpAll(() => SharedPreferences.setMockInitialValues({'arabic_notice_seen': true}));

  testWidgets('tapping the round card opens the category list', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    // The card looks like one big control, so it has to behave like one.
    await tapVisible(t, find.text(S('ar').t('hub_round')));
    await t.pumpAndSettle();
    expect(find.text(S('ar').t('choose_cat')), findsOneWidget);
  });

  testWidgets('the home fills the screen with categories and counts', (
    t,
  ) async {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    // Owner report 2026-12-15: the old home floated mid-screen. It
    // now carries the categories with free/locked counts, the daily
    // and duel entries, the rewarded entry and the slim bottom bar.
    final s = S('ar');
    expect(find.byType(Chip), findsNothing);
    expect(find.byKey(const Key('home_cat_quran')), findsOneWidget);
    expect(find.byKey(const Key('home_daily')), findsOneWidget);
    expect(find.byKey(const Key('home_rewarded')), findsOneWidget);
    expect(find.byKey(const Key('bottom_tab_0')), findsOneWidget);
    expect(find.text(s.t('tab_home')), findsOneWidget);
    // The category list is where a count belongs: one row, one number.
    await tapVisible(t, find.text(s.t('hub_start')));
    await t.pumpAndSettle();
    expect(
      find.text(s.countLabel(byCat('quran').length, 'questions_count')),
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

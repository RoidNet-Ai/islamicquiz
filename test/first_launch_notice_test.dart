// The app tells a reader what language the questions are in before they start
// one: at first launch, and afterwards from settings. This holds both places to
// the same line the play hub shows, counted from the bank rather than written
// down, so the three can never disagree.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/core/translations_en.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

void main() {
  final arabicOnly = allQuestions.length - translationsEn.length;

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'islamicquiz',
      packageName: 'com.roidnet.islamicquiz',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('a first launch says it once, and remembers that it did', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    final s = S('ar');
    expect(find.byType(AlertDialog), findsOneWidget,
        reason: 'the first launch must say what language the questions are in');
    expect(find.text(s.t('arabic_notice_title')), findsOneWidget);
    // The line leads with the count, so the reader is told how many rather than
    // "some": 434 of 1,136 in Arabic-Indic digits.
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining(
          '${s.digits(arabicOnly)} من ${s.digits(allQuestions.length)}',
        ),
      ),
      findsOneWidget,
      reason: 'the first launch must lead with the counted number',
    );

    await tapVisible(tester, find.byKey(const Key('arabic_notice_dismiss')));
    await tester.pumpAndSettle();
    // The gate behind the notice waits up to 5s for the entitlement check
    // when a key is built in, so let that settle before reading the flag.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('arabic_notice_seen'), isTrue,
        reason: 'the first launch is a first launch, not every launch');
  });

  testWidgets('a later launch does not say it again', (tester) async {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing,
        reason: 'a reader who has met the line should not meet it again');
  });

  testWidgets('the first launch speaks the language the app opens in', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    // The app opens in Arabic, so the notice is Arabic; switching to English
    // and relaunching is the English reader's first launch.
    expect(find.text(S('ar').t('arabic_notice_title')), findsOneWidget);
    expect(find.text(S('en').t('arabic_notice_title')), findsNothing);
  });

  testWidgets('settings carries the same line and the same numbers', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    // The real path: the settings tab in the slim bottom bar.
    await tapVisible(tester, find.byKey(const Key('bottom_tab_3')));
    await tester.pumpAndSettle();

    final s = S('ar');
    expect(find.byKey(const Key('arabic_notice')), findsOneWidget,
        reason: 'settings must carry the line, not only the hub');
    expect(
      find.textContaining(
        '${s.digits(arabicOnly)} من ${s.digits(allQuestions.length)}',
      ),
      findsOneWidget,
      reason: 'settings must show the counted number, not a hand-kept one',
    );

    await tapVisible(tester, find.byKey(const Key('arabic_notice')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget,
        reason: 'the line opens the same explanation from settings');
  });

  testWidgets('the English interface gets the English line', (tester) async {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('language_button')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text(S('en').t('hub_start')));
    await tester.pumpAndSettle();

    final s = S('en');
    expect(
      find.textContaining(
        '${s.digits(arabicOnly)} of ${s.digits(allQuestions.length)}',
      ),
      findsOneWidget,
      reason: 'an English reader must be told in English',
    );
  });
}

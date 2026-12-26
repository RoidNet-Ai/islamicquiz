// In the Arabic UI every number a player sees must be Latin.
//
// A count interpolated straight into an Arabic string renders as a Latin digit
// in the middle of Arabic text. This walks the screens and fails on any Latin
// digit in a rendered label, so the guard covers the pattern and not only the
// screens that happen to have a number today.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/ads/ad_config.dart';
import 'package:islamicquiz/core/monetization/free_tier.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/settings/settings_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:islamicquiz/reminder_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

final _indicDigit = RegExp(r'[\u0660-\u0669\u06F0-\u06F9]');

void expectNoIndicDigits(WidgetTester t, String screen) {
  final offenders = <String>[];
  for (final widget in t.widgetList<Text>(find.byType(Text))) {
    final data = widget.data ?? widget.textSpan?.toPlainText() ?? '';
    if (_indicDigit.hasMatch(data)) offenders.add(data);
  }
  expect(offenders, isEmpty, reason: '$screen shows Arabic-Indic digits: $offenders');
}

Widget hosted(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: quizTheme(arabic: true),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('x')),
      body: child,
    ),
  ),
);

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    // The settings page reads the real package version.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/package_info'),
          (call) async => <String, dynamic>{
            'appName': 'أسئلة دينية',
            'packageName': 'com.roidnet.islamicquiz',
            'version': '1.0.0',
            'buildNumber': '1',
            'buildSignature': '',
          },
        );
  });

  testWidgets('the Arabic-only notice counts in Latin digits', (
    t,
  ) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    // The notice moved to the category list, and it still names both numbers.
    await tapVisible(t, find.text(S('ar').t('hub_start')));
    await t.pumpAndSettle();
    expect(
      find.textContaining(S('ar').digits(allQuestions.length)).first,
      findsOneWidget,
    );
    expectNoIndicDigits(t, 'category list');
  });

  testWidgets('the question screen counts in Latin digits', (t) async {
    final qs = byCat('anbiya').take(3).toList();
    await t.pumpWidget(
      hosted(QuizSession(s: S('ar'), qs: qs, onDone: (_, _) {})),
    );
    await t.pumpAndSettle();
    final wrong = find.text(qs.first.options[(qs.first.answer + 1) % 4]);
    await t.ensureVisible(wrong);
    await tapVisible(t, wrong);
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'question with feedback');
  });

  testWidgets('the round result counts in Latin digits', (t) async {
    final qs = byCat('anbiya').take(3).toList();
    await t.pumpWidget(
      hosted(QuizSession(s: S('ar'), qs: qs, onDone: (_, _) {})),
    );
    await t.pumpAndSettle();
    for (final q in qs) {
      final wrong = find.text(q.options[(q.answer + 1) % 4]);
      await t.ensureVisible(wrong);
      await tapVisible(t, wrong);
      await t.pumpAndSettle();
      final next = find.text(S('ar').t('next'));
      await t.ensureVisible(next);
      await tapVisible(t, next);
      await t.pumpAndSettle();
    }
    expectNoIndicDigits(t, 'round result');
  });

  testWidgets('the duel shows both scores in Latin digits', (t) async {
    await t.pumpWidget(hosted(DuelPage(s: S('ar'))));
    await t.pumpAndSettle();
    // The page builds its duel from today's set, so the test has to read the
    // same day. It read a fixed 2026-12-13 and passed while that was today; on
    // the next calendar day the page showed a different first question and the
    // finder found nothing.
    final q = dailyFromPool(
      FreeTierGate.free().unlockedOnly(allQuestions),
      DateTime.now(),
      pinnedSeed: AdConfig.captureMode ? 1 : null,
    ).first;
    final wrong = find.text(q.options[(q.answer + 1) % 4]);
    await t.ensureVisible(wrong);
    await tapVisible(t, wrong);
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'duel');
  });

  testWidgets('the daily screen counts in Latin digits', (t) async {
    await t.pumpWidget(hosted(DailyPage(s: S('ar'))));
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'daily');
  });

  testWidgets('the category list has no Latin digits', (t) async {
    await t.pumpWidget(hosted(PlayPage(s: S('ar'))));
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'category list');
  });

  testWidgets('settings shows the version in Latin digits', (t) async {
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: quizTheme(arabic: true),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const RoidnetSettingsPage(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('1.0.0'), findsOneWidget);
    expectNoIndicDigits(t, 'settings');
  });

  testWidgets('the reminder sheet counts in Latin digits', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: ReminderTile(lang: 'ar')),
        ),
      ),
    );
    await t.pumpAndSettle();
    await tapVisible(t, find.byKey(const Key('reminder_switch')));
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'reminder sheet');
  });

  testWidgets('the guide page has no Latin digits', (t) async {
    await t.pumpWidget(hosted(GuidePage(s: S('ar'))));
    await t.pumpAndSettle();
    expectNoIndicDigits(t, 'guide');
  });
}

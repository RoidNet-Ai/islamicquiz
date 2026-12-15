// Owner UI report 2026-12-15 guards: home fills the screen, the
// question is larger than the answers, answer gaps are compact, and
// the bottom bar is slim with the banner area above it.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/core/widgets/islamic_art.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(
    () => SharedPreferences.setMockInitialValues({'arabic_notice_seen': true}),
  );

  testWidgets('home starts at the top and fills a tall phone', (t) async {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    final header = t.getRect(find.byType(MosqueArchHeader).first);
    // Header near the top, not floating mid-screen.
    expect(header.top, lessThan(120));
    final bar = t.getRect(find.byType(SlimBottomBar));
    expect(bar.height, lessThanOrEqualTo(64));
    expect(bar.bottom, 915);
    expect(find.byKey(const Key('home_rewarded')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('question text is larger than answers, gaps compact', (t) async {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final q = byCat('aqida').first;
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(title: const Text('العقيدة')),
            body: QuizSession(s: S('ar'), qs: [q], onDone: (_, _) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final question = t.widget<Text>(find.text(q.q));
    final answer = t.widget<Text>(find.text(q.options.first));
    expect(question.style!.fontSize, greaterThanOrEqualTo(26));
    expect(
      question.style!.fontSize,
      greaterThan(answer.style!.fontSize! + 4),
    );
    final first = t.getRect(find.byType(ElevatedButton).at(0));
    final second = t.getRect(find.byType(ElevatedButton).at(1));
    expect(second.top - first.bottom, lessThanOrEqualTo(16));
    expect(first.height, greaterThanOrEqualTo(64));
    expect(t.takeException(), isNull);
  });
}

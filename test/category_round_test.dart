import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

void main() {
  testWidgets(
    'category opens ten questions, shows citations, then starts next round',
    (tester) async {
      SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
      final s = S('ar');
      await tester.pumpWidget(const App());
      expect(find.byType(ListTile), findsNothing);
      await tapVisible(tester, find.text(s.t('hub_start')));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(ListTile, s.t('anbiya')));
      await tester.pumpAndSettle();
      final firstRound = <String>{};
      for (var i = 1; i <= 10; i++) {
        expect(find.textContaining('${s.digits(i)} من ١٠'), findsOneWidget);
        final session = tester.widget<QuizSession>(find.byType(QuizSession));
        final q = session.qs[i - 1];
        firstRound.add(q.id);
        expect(find.text(q.q), findsOneWidget);
        await tapVisible(tester, find.byType(ElevatedButton).at(q.answer));
        await tester.pumpAndSettle();
        expect(find.textContaining(q.sourceAr), findsOneWidget);
        final next = find.widgetWithText(FilledButton, s.t('next'));
        await tester.ensureVisible(next);
        await tapVisible(tester, next);
        await tester.pumpAndSettle();
      }
      expect(firstRound, hasLength(10));
      expect(find.text('${s.t('finish')}: ١٠ من ١٠'), findsOneWidget);
      // A result says what it is the result of.
      expect(
        find.text('${s.t('anbiya')} · ${s.countLabel(10, 'questions_count')}'),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.widgetWithText(FilledButton, s.t('next_round')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('١ من ١٠'), findsOneWidget);
      final second = tester.widget<QuizSession>(find.byType(QuizSession));
      expect(second.qs.every((q) => !firstRound.contains(q.id)), isTrue);
      await tapVisible(tester, find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(ListTile, s.t('anbiya')));
      await tester.pumpAndSettle();
      final reopened = tester.widget<QuizSession>(find.byType(QuizSession));
      expect(reopened.qs.every((q) => !firstRound.contains(q.id)), isTrue);
    },
  );
}

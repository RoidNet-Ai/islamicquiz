// STATUS 26 Dec 2026: this capture test FAILS at head with STORE_SHOTS=1.
// It throws at line 97 in tapVisible (test/support/taps.dart:9): the finder
// matches nothing and Iterable.first throws "Bad state: No element", so the
// harness is tapping a control that is not on the screen it pumped.
// Diagnosed, not fixed: the next step is to name what line 97 is trying to tap
// and dump the text tree of that screen before the tap.
// Renders store screenshots for every language.
//
//   STORE_SHOTS=1 flutter test test/store_shots_test.dart
//
// Output: build/store_shots/<lang>/<n>.png at 1290x2796. The production
// App and bundled Almarai are used. SHOT_LANGS=en,ar limits languages.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(p).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  testWidgets(
    'store screenshots',
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
      SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
      final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/fl';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      // No Latin face from the system: the app draws with Almarai, which carries
      // Latin as well as Arabic, so the frame is the app's own rendering and the
      // capture needs nothing from outside the repo but FLUTTER_ROOT's icons.
      await _font('Noto Sans', ['assets/fonts/NotoSans-Regular.ttf']);
      final almarai = FontLoader('Almarai');
      for (final weight in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
        almarai.addFont(
          rootBundle.load('assets/fonts/almarai/Almarai-$weight.ttf'),
        );
      }
      await almarai.load();

      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final key = GlobalKey();

      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      Future<void> shoot(String lang, int n) async {
        await settle();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/store_shots/$lang/$n.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      const langs = ['ar', 'en'];
      final only = Platform.environment['SHOT_LANGS']?.split(',');
      for (final lang in langs) {
        if (only != null && !only.contains(lang)) continue;
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: App(key: ValueKey(lang)),
          ),
        );
        await settle();
        if (lang == 'en') {
          await tapVisible(tester, find.byKey(const Key('language_button')));
          await settle();
        }
        await shoot(lang, 1);
        // The daily round, not a category round: the daily set is seeded by the
        // day alone, so both languages show the same questions, while a category
        // round shuffles afresh each time and the two locales would tell
        // different stories.
        await tapVisible(
          tester,
          find.text(
            lang == 'ar'
                ? 'عشرة أسئلة للمراجعة اليومية'
                : 'Ten questions for daily review',
          ),
        );
        await settle();
        // Answer five questions, four of them right, so the picture is a round
        // six questions in rather than an untouched first question. The score is
        // read off the screen before each answer rather than counted, so the
        // frame says four right whatever the shuffle does; the right option comes
        // from the bank by the question on screen, because the tiles are shuffled
        // too.
        int scoreNow() {
          for (final t in tester.widgetList<Text>(find.byType(Text))) {
            final text = t.data ?? '';
            final m = RegExp(r'(?:Score: |النتيجة: )([0-9]+)')
                .firstMatch(text);
            if (m != null) {
              var value = 0;
              for (final ch in m.group(1)!.runes) {
                value = value * 10 + int.parse(String.fromCharCode(ch));
              }
              return value;
            }
          }
          return 0;
        }

        for (var i = 0; i < 5; i++) {
          final onScreen = tester
              .widgetList<Text>(find.byType(Text))
              .map((t) => t.data ?? '')
              .toSet();
          final q = reviewedQuestions.where((q) => onScreen.contains(q.q)).toList();
          final wantRight = scoreNow() < 4;
          if (q.isNotEmpty) {
            final right = q.first.options[q.first.answer];
            final wrong =
                q.first.options[(q.first.answer + 1) % q.first.options.length];
            await tapVisible(tester, find.text(wantRight ? right : wrong).first);
          } else {
            await tapVisible(tester, find.byType(ElevatedButton).first);
          }
          await settle();
          await tapVisible(
            tester,
            find.widgetWithText(FilledButton, lang == 'ar' ? 'التالي' : 'Next'),
          );
          await settle();
        }
        await shoot(lang, 2);
        final onScreen = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data ?? '')
            .toSet();
        final here = reviewedQuestions.where((q) => onScreen.contains(q.q)).toList();
        if (here.isNotEmpty) {
          await tapVisible(
            tester,
            find.text(here.first.options[here.first.answer]).first,
          );
        } else {
          await tapVisible(tester, find.byType(ElevatedButton).first);
        }
        await settle();
        await shoot(lang, 3);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, lang == 'ar' ? 'التالي' : 'Next'),
        );
        await settle();
        await shoot(lang, 4);
      }
    },
  );
}

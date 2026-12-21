import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/taps.dart';

void main() {
  testWidgets('five generated formats remain readable at small screen width', (
    t,
  ) async {
    const kinds = ['complete', 'surah', 'before', 'after', 'member'];
    final shots = Platform.environment['QURAN_SHOTS'] == '1';
    if (shots) {
      final loader = FontLoader('Almarai');
      for (final weight in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
        loader.addFont(
          rootBundle.load('assets/fonts/almarai/Almarai-$weight.ttf'),
        );
      }
      await loader.load();
    }
    t.view.physicalSize = const Size(360, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final kind in kinds) {
      final q = generatedQuranQuestions
          .where((q) => q.id.startsWith('gen_${kind}_'))
          .reduce((a, b) {
            int length(Q value) =>
                value.q.length +
                value.options.fold<int>(0, (n, o) => n + o.length);
            return length(a) >= length(b) ? a : b;
          });
      final boundary = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: quizTheme(arabic: true),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                appBar: AppBar(title: const Text('القرآن الكريم')),
                body: QuizSession(s: S('ar'), qs: [q], onDone: (_, _) {}),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(q.q), findsOneWidget);
      for (final option in q.options) {
        expect(find.text(option), findsOneWidget);
      }
      expect(t.takeException(), isNull);
      if (shots) {
        await t.runAsync(() async {
          final layer =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final picture = await layer.toImage(pixelRatio: 2);
          final png = await picture.toByteData(format: ui.ImageByteFormat.png);
          final out = Directory(
            Platform.environment['QA_OUT'] ?? 'build/layout_shots',
          )..createSync(recursive: true);
          File('${out.path}/quiz-generated-$kind.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
          picture.dispose();
        });
      }
      final correct = find.text(q.options[q.answer]);
      await t.ensureVisible(correct);
      await tapVisible(t, correct);
      await t.pumpAndSettle();
      final source = find.text(q.sourceAr);
      await t.ensureVisible(source);
      expect(source, findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });
}

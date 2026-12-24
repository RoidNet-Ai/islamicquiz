// Small-screen and large-text checks for the screens a player actually sees.
//
//   LAYOUT_SHOTS=1 flutter test test/layout_stress_test.dart
//
// Screenshots land in build/layout_shots/quiz-stress-<screen>.png at 2x, or
// under QA_OUT when it is set. They used to go to /downloads, which only exists
// on the machine they were first written on: everywhere else the write threw
// and the check that produces the frame never ran.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/settings/settings_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

const _sizes = [Size(320, 568), Size(360, 640)];
const _scales = [1.0, 1.3, 1.6, 2.0];

Future<void> _loadFonts() async {
  final loader = FontLoader('Almarai');
  for (final weight in ['Light', 'Regular', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/almarai/Almarai-$weight.ttf'));
  }
  await loader.load();

  // Icons and Latin text make the screenshots look like a device, but they are
  // optional: only the bundled Arabic font is guaranteed on every machine.
  await _addFontIfPresent(
    'MaterialIcons',
    Platform.environment['FLUTTER_ROOT'] ?? '/tmp/flutter',
    ['bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'],
  );
  await _addFontIfPresent(
    'Roboto',
    Platform.environment['FONT_DIR'] ?? '/usr/share/fonts/truetype/noto',
    ['NotoSans-Regular.ttf', 'NotoSans-Bold.ttf'],
  );
}

Future<void> _addFontIfPresent(
  String family,
  String dir,
  List<String> names,
) async {
  final files = [
    for (final name in names)
      if (File('$dir/$name').existsSync()) File('$dir/$name'),
  ];
  if (files.isEmpty) return;
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

Future<void> _shoot(GlobalKey boundary, String name) async {
  if (Platform.environment['LAYOUT_SHOTS'] != '1') return;
  await Future<void>.delayed(Duration.zero);
  final layer =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final picture = await layer.toImage(pixelRatio: 2);
  final png = await picture.toByteData(format: ui.ImageByteFormat.png);
  final out = Directory(
    Platform.environment['QA_OUT'] ?? 'build/layout_shots',
  )..createSync(recursive: true);
  File('${out.path}/quiz-stress-$name.png')
      .writeAsBytesSync(png!.buffer.asUint8List());
  picture.dispose();
}

// A capture that was asked for and produced nothing is a failure, not a pass.
//
// With LAYOUT_SHOTS unset the shots are skipped and that is a decision the run
// should report. With it set, the frames are the output of the test: if one is
// missing, or older than this run, the test captured nothing and would otherwise
// pass. Nothing else in the run can tell the difference, which is why this
// assertion lives in the test rather than in the workflow.
final DateTime _runStart = DateTime.now();

void expectCaptured(List<String> names) {
  if (Platform.environment['LAYOUT_SHOTS'] != '1') return;
  final out =
      Directory(Platform.environment['QA_OUT'] ?? 'build/layout_shots');
  for (final name in names) {
    final f = File('${out.path}/quiz-stress-$name.png');
    expect(f.existsSync(), isTrue,
        reason: 'LAYOUT_SHOTS=1 and ${f.path} was not written - the shot was '
            'asked for and the run produced nothing');
    expect(
        f.lastModifiedSync().isAfter(_runStart.subtract(const Duration(seconds: 5))),
        isTrue,
        reason: '${f.path} is older than this run, so this run did not write it');
  }
}

Q get _longestQuestion =>
    allQuestions.reduce((a, b) => _weight(a) >= _weight(b) ? a : b);

int _weight(Q q) => q.q.length + q.options.fold<int>(0, (n, o) => n + o.length);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'arabic_notice_seen': true});
    await _loadFonts();
  });

  void setUpView(WidgetTester t, Size size, double scale) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(() {
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
  }

  /// Answers [qs] wrong, walking to the round result screen.
  Future<void> playThroughWrong(WidgetTester t, List<Q> qs) async {
    for (final q in qs) {
      final wrong = find.text(q.options[(q.answer + 1) % q.options.length]);
      await t.ensureVisible(wrong);
      await tapVisible(t, wrong);
      await t.pumpAndSettle();
      final next = find.text(S('ar').t('next'));
      await t.ensureVisible(next);
      await tapVisible(t, next);
      await t.pumpAndSettle();
    }
  }

  Widget session(List<Q> qs, {Key? key}) => MaterialApp(
    key: key,
    debugShowCheckedModeBanner: false,
    theme: quizTheme(arabic: true),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('القرآن الكريم')),
        body: QuizSession(s: S('ar'), qs: qs, onDone: (_, _) {}),
      ),
    ),
  );

  testWidgets('hub, question, feedback, result and settings fit a small phone '
      'with large text', (t) async {
    setUpView(t, const Size(320, 568), 1.3);
    final key = GlobalKey();

    await t.pumpWidget(RepaintBoundary(key: key, child: const App()));
    await t.pumpAndSettle();
    expect(find.text(S('ar').t('hub_start')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'hub'));
    expectCaptured(['hub']);

    final longest = _longestQuestion;
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: session([longest], key: const ValueKey('longest')),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(longest.q), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'question'));
    expectCaptured(['question']);

    final wrong = find.text(
      longest.options[(longest.answer + 1) % longest.options.length],
    );
    await t.ensureVisible(wrong);
    await tapVisible(t, wrong);
    await t.pumpAndSettle();
    expect(find.text(longest.sourceAr), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'feedback'));
    expectCaptured(['feedback']);

    final round = byCat('anbiya').take(3).toList();
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: session(round, key: const ValueKey('round')),
      ),
    );
    await t.pumpAndSettle();
    await playThroughWrong(t, round);
    expect(find.text(S('ar').countLabel(round.length, 'review_mistakes')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'result'));
    expectCaptured(['result']);

    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: quizTheme(arabic: true),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(body: SafeArea(child: RoidnetSettingsPage())),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'settings'));
    expectCaptured(['settings']);
  });

  testWidgets('review round notice fits above the question', (t) async {
    setUpView(t, const Size(320, 568), 1.6);
    final key = GlobalKey();
    final q = byCat('sira').first;
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: quizTheme(arabic: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              appBar: AppBar(title: const Text('السيرة')),
              body: QuizSession(
                s: S('ar'),
                qs: [q],
                label: S('ar').t('review_round'),
                onDone: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(S('ar').t('review_round')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.runAsync(() => _shoot(key, 'review-round'));
    expectCaptured(['review-round']);
  });

  for (final scale in _scales) {
    for (final size in _sizes) {
      testWidgets(
        'hub has no overflow at ${size.width.toInt()}x${size.height.toInt()} '
        'and text scale $scale',
        (t) async {
          setUpView(t, size, scale);
          await t.pumpWidget(const App());
          await t.pumpAndSettle();
          expect(find.text(S('ar').t('app_name')), findsOneWidget);
          expect(t.takeException(), isNull);
        },
      );

      testWidgets('round result has no overflow at ${size.width.toInt()}x'
          '${size.height.toInt()} and text scale $scale', (t) async {
        setUpView(t, size, scale);
        final round = byCat('anbiya').take(3).toList();
        await t.pumpWidget(session(round));
        await t.pumpAndSettle();
        await playThroughWrong(t, round);
        expect(find.text(S('ar').countLabel(round.length, 'review_mistakes')), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      testWidgets('longest question has no overflow at ${size.width.toInt()}x'
          '${size.height.toInt()} and text scale $scale', (t) async {
        setUpView(t, size, scale);
        final longest = _longestQuestion;
        await t.pumpWidget(session([longest]));
        await t.pumpAndSettle();
        expect(find.text(longest.q), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }
}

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
      SharedPreferences.setMockInitialValues({});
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
        await tapVisible(
          tester,
          find.text(lang == 'ar' ? 'ابدأ جولة' : 'Start a round'),
        );
        await settle();
        await tapVisible(tester, find.byType(ListTile).first);
        await settle();
        await shoot(lang, 2);
        await tapVisible(tester, find.byType(ElevatedButton).first);
        await settle();
        await shoot(lang, 3);
        final next = find.widgetWithText(
          FilledButton,
          lang == 'ar' ? 'التالي' : 'Next',
        );
        await tapVisible(tester, next);
        await settle();
        await shoot(lang, 4);
      }
    },
  );
}

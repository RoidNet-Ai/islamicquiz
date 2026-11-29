// Renders store screenshots for every language.
//
//   STORE_SHOTS=1 flutter test test/store_shots_test.dart
//
// Output: build/store_shots/<lang>/<n>.png at 1290x2796. Real fonts are loaded
// from /usr/share/fonts/truetype/noto (set FONT_DIR to change): Roboto for
// Latin, Noto Naskh Arabic for Arabic script. SHOT_LANGS=en,ar limits langs.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamicquiz/main.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  testWidgets('store screenshots', skip: Platform.environment['STORE_SHOTS'] == null,
      (tester) async {
    final noto = Platform.environment['FONT_DIR'] ?? '/usr/share/fonts/truetype/noto';
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/fl';
    await _font('MaterialIcons', [
      '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    await _font('Roboto', [
      '$noto/NotoSans-Regular.ttf',
      '$noto/NotoSans-Bold.ttf',
    ]);
    await _font('Noto Naskh Arabic', [
      '$noto/NotoNaskhArabic-Regular.ttf',
      '$noto/NotoNaskhArabic-Bold.ttf',
    ]);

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

    Future<void> tab(int i) async {
      await tester.tap(find.byType(NavigationDestination).at(i));
      await settle();
    }

    const langs = ['ar', 'en'];
    final only = Platform.environment['SHOT_LANGS']?.split(',');
    for (final lang in langs) {
      if (only != null && !only.contains(lang)) continue;
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorSchemeSeed: const Color(0xFF1B5E20),
              useMaterial3: true,
              fontFamilyFallback: const ['Noto Naskh Arabic'],
            ),
            home: Home(lang: lang, onLang: (_) {}),
          ),
        ),
      );
      await settle();
      await tab(0);
      await shoot(lang, 1);
      if (find.byType(ListTile).evaluate().isNotEmpty) {
        await tester.tap(find.byType(ListTile).first, warnIfMissed: false);
        await settle();
        await shoot(lang, 2);
        final back = find.byType(BackButton);
        if (back.evaluate().isNotEmpty) {
          await tester.tap(back, warnIfMissed: false);
          await settle();
        }
      }
      await tab(1);
      await shoot(lang, 3);
            await tab(2);
      await shoot(lang, 4);
    }
  });
}

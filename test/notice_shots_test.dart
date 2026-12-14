// Captures the Arabic-only notice where a reader meets it.
//
//   NOTICE_SHOTS=1 flutter test test/notice_shots_test.dart
//
// Output: build/notice_shots/<name>.png at 1290x2796. This is evidence for a
// review, not a store asset, so it writes under build/ and ships nothing.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

void main() {
  testWidgets(
    'the notice, where a reader meets it',
    skip: Platform.environment['NOTICE_SHOTS'] == null,
    (tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'islamicquiz',
        packageName: 'com.roidnet.islamicquiz',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );
      SharedPreferences.setMockInitialValues({});

      final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/tmp/fl';
      await _font('MaterialIcons', [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ]);
      await _font('Noto Sans', ['assets/fonts/NotoSans-Regular.ttf']);
      await _font('Almarai', [
        for (final w in ['Light', 'Regular', 'Bold', 'ExtraBold'])
          'assets/fonts/almarai/Almarai-$w.ttf',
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

      Future<void> shoot(String name) async {
        await settle();
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('build/notice_shots/$name.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }

      await tester.pumpWidget(
        RepaintBoundary(key: key, child: const App()),
      );
      await settle();
      // 1. The first launch, in the language the app opens in.
      await shoot('first-launch-ar');
      await tapVisible(tester, find.byKey(const Key('arabic_notice_dismiss')));
      await settle();

      // 2. Settings, where a reader who dismissed it finds it again.
      await tapVisible(tester, find.byType(PopupMenuButton<int>));
      await settle();
      await tapVisible(tester, find.text(S('ar').t('settings')));
      await shoot('settings-ar');

      // 3. The English interface's line on the play hub.
      await tester.tap(find.byType(BackButton));
      await settle();
      await tapVisible(tester, find.byKey(const Key('language_button')));
      await settle();
      await tapVisible(tester, find.text(S('en').t('hub_start')));
      await shoot('hub-en');
    },
  );
}

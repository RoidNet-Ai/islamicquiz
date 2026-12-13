// Every icon-only control needs a name a person can hear and a test can aim at.
//
// An IconButton with no tooltip and no semantics label is silent to a screen
// reader and invisible to an automated tap. This walks the screens that carry
// icon buttons, and a second check reads the source so a button added on a
// screen this test does not pump is caught too.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void expectNamedControls(WidgetTester t, String screen) {
  final unnamed = <String>[];
  for (final button in t.widgetList<IconButton>(find.byType(IconButton))) {
    final tooltip = (button.tooltip ?? '').trim();
    if (tooltip.isEmpty) unnamed.add(button.icon.runtimeType.toString());
  }
  for (final menu in t.widgetList<PopupMenuButton<int>>(
    find.byType(PopupMenuButton<int>),
  )) {
    if ((menu.tooltip ?? '').trim().isEmpty) unnamed.add('PopupMenuButton');
  }
  expect(unnamed, isEmpty, reason: '$screen has unnamed icon controls');
}

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the hub icon buttons are all named', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    expect(find.byType(IconButton), findsWidgets);
    expectNamedControls(t, 'hub');
  });

  testWidgets('the category screen icon buttons are all named', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text(S('ar').t('hub_start')));
    await t.pumpAndSettle();
    await t.tap(find.text(S('ar').t('quran')));
    await t.pumpAndSettle();
    // The Quran category carries the text-credit button.
    expect(find.byType(IconButton), findsWidgets);
    expectNamedControls(t, 'category screen');
  });

  test('every IconButton in the source declares a tooltip', () {
    final offenders = <String>[];
    for (final file in ['lib/main.dart', 'lib/reminder_tile.dart']) {
      final lines = File(file).readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('IconButton(')) continue;
        // Look at the widget's own argument list only.
        final block = <String>[];
        for (var j = i + 1; j < lines.length; j++) {
          block.add(lines[j]);
          if (lines[j].trimLeft().startsWith(')')) break;
        }
        if (!block.any((line) => line.contains('tooltip:'))) {
          offenders.add('$file:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'unnamed IconButton at $offenders');
  });
}

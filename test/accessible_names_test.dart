// Every icon-only control needs a name a person can hear and a test can aim at.
//
// An icon button with no tooltip is silent to a screen reader and unaimable for
// an automated tap. The widget walks read the control's own tooltip field, never
// an inherited semantics node, and the source check reads every file under lib/
// so a control on a screen the walk does not pump is still caught.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/settings/settings_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:islamicquiz/reminder_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/taps.dart';

/// Controls that carry only an icon, and so must declare a tooltip.
const _iconOnly = [
  'IconButton(',
  'IconButton.filled(',
  'IconButton.outlined(',
  'PopupMenuButton<',
  'FloatingActionButton(',
];

/// Controls that carry a text label instead.
const _labelled = [
  'TextButton.icon(',
  'ElevatedButton.icon(',
  'FilledButton.icon(',
];

void expectNamedControls(WidgetTester t, String screen) {
  final unnamed = <String>[];
  for (final button in t.widgetList<IconButton>(find.byType(IconButton))) {
    if ((button.tooltip ?? '').trim().isEmpty) {
      unnamed.add('IconButton(${button.icon.runtimeType})');
    }
  }
  for (final menu in t.widgetList<PopupMenuButton<int>>(
    find.byType(PopupMenuButton<int>),
  )) {
    if ((menu.tooltip ?? '').trim().isEmpty) unnamed.add('PopupMenuButton');
  }
  for (final fab in t.widgetList<FloatingActionButton>(
    find.byType(FloatingActionButton),
  )) {
    if ((fab.tooltip ?? '').trim().isEmpty) unnamed.add('FloatingActionButton');
  }
  expect(unnamed, isEmpty, reason: '$screen has unnamed icon controls');
}

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({'arabic_notice_seen': true}));

  testWidgets('the hub icon buttons are all named', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    expect(find.byType(IconButton), findsWidgets);
    expectNamedControls(t, 'hub');
  });

  testWidgets('the category screen icon buttons are all named', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await tapVisible(t, find.text(S('ar').t('hub_start')));
    await t.pumpAndSettle();
    await tapVisible(t, find.text(S('ar').t('quran')));
    await t.pumpAndSettle();
    expect(find.byType(IconButton), findsWidgets);
    expectNamedControls(t, 'category screen');
  });

  testWidgets('settings and the reminder sheet name their controls', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: quizTheme(arabic: true),
        home: const RoidnetSettingsPage(),
      ),
    );
    await t.pumpAndSettle();
    expectNamedControls(t, 'settings');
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
    expectNamedControls(t, 'reminder sheet');
  });

  test('every icon-only control in lib/ declares a name', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final iconOnly = _iconOnly.any(line.contains);
        final labelled = _labelled.any(line.contains);
        if (!iconOnly && !labelled) continue;
        // Read the control's own argument list by balancing parentheses, so a
        // nested call cannot end the block early.
        final block = <String>[line];
        var depth = 0;
        for (var j = i; j < lines.length; j++) {
          final text = j == i ? lines[j] : lines[j];
          for (final ch in text.split('')) {
            if (ch == '(') depth++;
            if (ch == ')') depth--;
          }
          if (j > i) block.add(text);
          if (depth <= 0 && j > i) break;
        }
        final hasTooltip = block.any((l) => l.contains('tooltip:'));
        final hasLabel = block.any((l) => l.contains('label:'));
        if (iconOnly && !hasTooltip) offenders.add('${file.path}:${i + 1}');
        if (labelled && !hasLabel && !hasTooltip) {
          offenders.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'unnamed controls at $offenders');
  });
}

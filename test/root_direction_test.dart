// A pushed page and a dialog both take their direction from above the Navigator, not from the
// screen that opens them. Set at the app root, every route and every dialog inherits it. Set on a
// screen, everything that screen opens falls back to the MaterialApp default, which is left to
// right: an Arabic page and six Arabic dialogs shipped laid out LTR that way in a sibling app whose
// home screen was correctly RTL.
//
// This guard holds the direction where it belongs, at the root, so a later refactor cannot move it
// back down to a screen. It asserts nothing about individual pages on purpose: when the root sets
// the direction, a per-page direction test cannot fail, and a test that cannot fail is not a guard.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamicquiz/main.dart';

/// The direction a route opened from here would inherit: the Navigator's own context.
TextDirection _rootDirection(WidgetTester t) =>
    Directionality.of(t.element(find.byType(Navigator).first));

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({'arabic_notice_seen': true}));

  testWidgets('the app root sets the direction above the navigator', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    expect(
      _rootDirection(t),
      TextDirection.rtl,
      reason: 'Arabic must reach the Navigator, not only the home screen',
    );
    // The same root, in the other language: a root that always answered RTL would pass above by
    // accident, so the switch has to move the Navigator too.
    await t.tap(find.byKey(const Key('language_button')));
    await t.pumpAndSettle();
    expect(
      _rootDirection(t),
      TextDirection.ltr,
      reason: 'switching to English must move the Navigator, not just the strings',
    );
  });
}

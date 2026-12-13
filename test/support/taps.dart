// Tapping is silent when it misses: Flutter warns and the test carries on as if
// the tap landed. So every tap in these tests scrolls its target into view
// first, and only when the screen actually scrolls.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  final target = finder.first;
  if (tester.any(
    find.ancestor(of: target, matching: find.byType(Scrollable)),
  )) {
    await tester.ensureVisible(target);
    await tester.pump();
  }
  await tester.tap(target);
  await tester.pump();
}

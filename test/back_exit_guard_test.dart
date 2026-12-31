import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guard: Android back on home is double-press to exit in every app
/// (owner rule 2026-12-29). Fails CI if the shell PopScope, the
/// bilingual notice, or the 2-second window is removed.
void main() {
  test('home has double-press back exit with bilingual notice', () {
    final src = File('lib/main.dart').readAsStringSync();
    expect(src, contains('PopScope('));
    expect(src, contains('canPop: false'));
    expect(src, contains('اضغط مرة ثانية للخروج'));
    expect(src, contains('Press back again to exit'));
    expect(src, contains('Duration(seconds: 2)'));
    expect(src, contains('SystemNavigator.pop()'));
  });
}

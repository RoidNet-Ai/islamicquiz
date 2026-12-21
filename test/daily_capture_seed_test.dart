// The daily set is seeded by the day, so it is stable for a whole day and
// changes at midnight. No run-twice-and-diff and no same-day CI can see that
// move, which is why it is pinned here instead: under CAPTURE_MODE the daily
// set must not depend on the date at all.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/ads/ad_config.dart';
import 'package:islamicquiz/core/questions.dart';

void main() {
  test('a capture build draws the same daily set on any date', () {
    if (!AdConfig.captureMode) {
      markTestSkipped('only meaningful in a capture build: pass --dart-define=CAPTURE_MODE=true');
      return;
    }
    final a = dailyChallenge(DateTime.utc(2026, 12, 21)).map((q) => q.id).toList();
    final b = dailyChallenge(DateTime.utc(2026, 6, 1)).map((q) => q.id).toList();
    final c = dailyChallenge(DateTime.utc(2027, 1, 31, 23, 59)).map((q) => q.id).toList();
    expect(a.length, 10);
    expect(b, a, reason: 'the daily set moved with the date in a capture build');
    expect(c, a, reason: 'the daily set moved with the date in a capture build');
  });
}

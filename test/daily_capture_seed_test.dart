// The daily set is seeded by the day, so it is stable for a whole day and
// changes at midnight. No run-twice-and-diff and no same-day CI can see that
// move, which is why it is pinned here instead: under CAPTURE_MODE the daily
// set must not depend on the date at all.
//
// The pin is a parameter of dailyChallenge, not a read of the capture flag
// inside it, so the pinned seed can be asked for in every build. That is what
// the first test does: it runs in the gates workflow, where the capture-build
// test below skips.
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/ads/ad_config.dart';
import 'package:islamicquiz/core/monetization/free_tier.dart';
import 'package:islamicquiz/core/questions.dart';

List<String> _ids(DateTime day, {bool pinSeed = false}) =>
    dailyChallenge(day, pinSeed: pinSeed).map((q) => q.id).toList();

List<String> _deal(List<Q> pool, DateTime day, [int? pinnedSeed]) =>
    dailyFromPool(pool, day, pinnedSeed: pinnedSeed).map((q) => q.id).toList();

void main() {
  test('a pinned seed draws the same daily set on any date', () {
    final a = _ids(DateTime.utc(2026, 12, 21), pinSeed: true);
    final b = _ids(DateTime.utc(2026, 6, 1), pinSeed: true);
    final c = _ids(DateTime.utc(2027, 1, 31, 23, 59), pinSeed: true);
    expect(a, hasLength(10));
    expect(b, a, reason: 'a pinned daily set moved with the date');
    expect(c, a, reason: 'a pinned daily set moved with the date');
  });

  test('an unpinned set still moves with the date', () {
    final a = _ids(DateTime.utc(2026, 12, 21));
    final b = _ids(DateTime.utc(2026, 6, 1));
    expect(a, hasLength(10));
    expect(b, isNot(a), reason: 'the daily set no longer depends on the date');
  });

  test('a capture build draws the same daily set on any date', () {
    if (!AdConfig.captureMode) {
      markTestSkipped('only meaningful in a capture build: pass --dart-define=CAPTURE_MODE=true');
      return;
    }
    final pin = AdConfig.captureMode;
    final a = _ids(DateTime.utc(2026, 12, 21), pinSeed: pin);
    final b = _ids(DateTime.utc(2026, 6, 1), pinSeed: pin);
    final c = _ids(DateTime.utc(2027, 1, 31, 23, 59), pinSeed: pin);
    expect(a.length, 10);
    expect(b, a, reason: 'the daily set moved with the date in a capture build');
    expect(c, a, reason: 'the daily set moved with the date in a capture build');
  });

  // The daily tab deals its set with dailyFromPool, not dailyChallenge, so
  // the pin has to hold there too. These run in every build: it is a
  // parameter.
  test('a pinned deal draws the same daily set on any date', () {
    final pool = FreeTierGate.free().unlockedOnly(allQuestions);
    final a = _deal(pool, DateTime.utc(2026, 12, 21), 1);
    final b = _deal(pool, DateTime.utc(2026, 6, 1), 1);
    final c = _deal(pool, DateTime.utc(2027, 1, 31, 23, 59), 1);
    expect(a, hasLength(10));
    expect(b, a, reason: 'a pinned daily deal moved with the date');
    expect(c, a, reason: 'a pinned daily deal moved with the date');
  });

  test('an unpinned deal still moves with the date', () {
    final pool = FreeTierGate.free().unlockedOnly(allQuestions);
    final a = _deal(pool, DateTime.utc(2026, 12, 21));
    final b = _deal(pool, DateTime.utc(2026, 6, 1));
    expect(a, hasLength(10));
    expect(b, isNot(a), reason: 'the daily deal no longer depends on the date');
  });

  test('two pins deal two different sets', () {
    final pool = FreeTierGate.free().unlockedOnly(allQuestions);
    final day = DateTime.utc(2026, 12, 21);
    expect(
      _deal(pool, day, 1),
      isNot(_deal(pool, day, 2)),
      reason: 'the duel would show the same ten questions twice',
    );
  });
}

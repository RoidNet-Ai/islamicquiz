import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/monetization/free_tier.dart';
import 'package:islamicquiz/core/questions.dart';

/// The monetization gate: 35% free per category capped at 100, rewarded
/// +10 stackable, fail-closed when Pro is absent.
void main() {
  group('free counts on the shipped bank', () {
    final gate = FreeTierGate.free();
    // Bank sizes at the time of writing; the gate counts from the bank,
    // so these expectations move only when the bank itself moves.
    const expected = {
      'anbiya': (95, 34),
      'quran': (704, 100),
      'sira': (146, 52),
      'fiqh': (106, 38),
      'aqida': (32, 12),
      'akhlaq': (53, 19),
    };
    for (final entry in expected.entries) {
      test('${entry.key}: ${entry.value.$2} free of ${entry.value.$1}', () {
        expect(gate.categorySize(entry.key), entry.value.$1);
        expect(gate.unlockedCount(entry.key), entry.value.$2);
        expect(
          gate.lockedCount(entry.key),
          entry.value.$1 - entry.value.$2,
        );
      });
    }
    test('totals: 255 free, 881 locked of 1,136', () {
      expect(gate.totalUnlocked, 255);
      expect(gate.totalLocked, 881);
      expect(allQuestions.length, 1136);
    });
  });

  test('freeCountFor is 35% rounded up, capped at 100', () {
    expect(FreeTierGate.freeCountFor(0), 0);
    expect(FreeTierGate.freeCountFor(10), 4);
    expect(FreeTierGate.freeCountFor(100), 35);
    expect(FreeTierGate.freeCountFor(285), 100);
    expect(FreeTierGate.freeCountFor(1000), 100);
  });

  test('fail-closed: without Pro the locked set is locked everywhere', () {
    final gate = FreeTierGate.free();
    final locked = gate.lockedOnly(allQuestions);
    expect(locked, hasLength(881));
    for (final q in locked) {
      expect(gate.isKnownLocked(q), isTrue, reason: q.id);
    }
    final open = gate.unlockedOnly(allQuestions);
    expect(open, hasLength(255));
    // The free set is the first questions of each category in bank order.
    for (final cat in cats) {
      expect(
        gate.unlockedOnly(byCat(cat)),
        byCat(cat).take(gate.unlockedCount(cat)).toList(),
      );
    }
  });

  test('Pro unlocks everything', () {
    final gate = FreeTierGate(bank: allQuestions, pro: true);
    expect(gate.totalLocked, 0);
    expect(gate.unlockedOnly(allQuestions), hasLength(allQuestions.length));
  });

  test('rewarded unlocks add 10 in one category and stack to its size', () {
    final gate = FreeTierGate(
      bank: allQuestions,
      pro: false,
      rewardedUnlocks: const {'aqida': 10},
    );
    expect(gate.unlockedCount('aqida'), 22);
    expect(gate.unlockedCount('anbiya'), 34);
    final capped = FreeTierGate(
      bank: allQuestions,
      pro: false,
      rewardedUnlocks: const {'aqida': 1000},
    );
    expect(capped.unlockedCount('aqida'), 32);
    expect(capped.lockedCount('aqida'), 0);
  });

  test('daily and duel pools never contain a locked question', () {
    final gate = FreeTierGate.free();
    final pool = gate.unlockedOnly(allQuestions);
    for (var day = 0; day < 60; day++) {
      final qs = dailyFromPool(pool, DateTime(2026, 1, 1 + day));
      expect(qs, hasLength(10));
      for (final q in qs) {
        expect(gate.isKnownLocked(q), isFalse, reason: '${q.id} day $day');
      }
    }
  });

  test('a question outside the bank is not locked by the gate', () {
    final gate = FreeTierGate.free();
    const fixture = Q('fixture', 'anbiya', 'q', ['a'], 0, 'w', 's', 's', []);
    expect(gate.isUnlocked(fixture), isTrue);
    expect(gate.isKnownLocked(fixture), isFalse);
  });
}

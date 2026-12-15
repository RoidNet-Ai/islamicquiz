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
      'anbiya': (95, 33),
      'quran': (704, 100),
      'sira': (146, 51),
      'fiqh': (106, 37),
      'aqida': (32, 11),
      'akhlaq': (53, 18),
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
    test('totals: 250 free, 886 locked of 1,136', () {
      expect(gate.totalUnlocked, 250);
      expect(gate.totalLocked, 886);
      expect(allQuestions.length, 1136);
    });
  });

  test('freeCountFor is 35% rounded down, capped at 100', () {
    expect(FreeTierGate.freeCountFor(0), 0);
    expect(FreeTierGate.freeCountFor(10), 3);
    expect(FreeTierGate.freeCountFor(100), 35);
    expect(FreeTierGate.freeCountFor(285), 99);
    expect(FreeTierGate.freeCountFor(1000), 100);
  });

  test('fail-closed: without Pro the locked set is locked everywhere', () {
    final gate = FreeTierGate.free();
    final locked = gate.lockedOnly(allQuestions);
    expect(locked, hasLength(886));
    for (final q in locked) {
      expect(gate.isKnownLocked(q), isTrue, reason: q.id);
    }
    final open = gate.unlockedOnly(allQuestions);
    expect(open, hasLength(250));
    // The free set is interleaved over the whole category, not its
    // first slice: the quran free set mixes reviewed and generated
    // questions in roughly bank proportion (115 reviewed, 589
    // generated), where a bank-order prefix would be all reviewed.
    final quranFree = gate.unlockedOnly(byCat('quran'));
    final generated = quranFree.where((q) => q.id.startsWith('gen_')).length;
    expect(generated, greaterThan(50),
        reason: 'free quran set must represent the generated majority');
    expect(quranFree.length - generated, greaterThan(5),
        reason: 'free quran set must include reviewed questions too');
    // And it reaches the tail of the bank, not only its head.
    final bank = byCat('quran');
    final lastFreeIndex = quranFree
        .map((q) => bank.indexWhere((b) => b.id == q.id))
        .reduce((a, b) => a > b ? a : b);
    expect(lastFreeIndex, greaterThan(bank.length - 50));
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
    expect(gate.unlockedCount('aqida'), 21);
    expect(gate.unlockedCount('anbiya'), 33);
    // Monotonic: every question open before the reward stays open.
    final before = FreeTierGate.free().unlockedOnly(byCat('aqida')).toSet();
    expect(gate.unlockedOnly(byCat('aqida')).toSet(), containsAll(before));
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

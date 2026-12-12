import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/questions.dart';
import 'package:islamicquiz/core/round_progress.dart';

void main() {
  test('each category spends every unseen question before using repeats', () {
    final bank = byCat('anbiya').take(23).toList();
    final first = nextCategoryRound(bank, {'old-removed-question'});
    final second = nextCategoryRound(bank, first.seen);
    expect(second.questions.every((q) => !first.seen.contains(q.id)), isTrue);
    final third = nextCategoryRound(bank, second.seen);
    expect(
      third.questions.take(3).every((q) => !second.seen.contains(q.id)),
      isTrue,
    );
    expect(third.questions.map((q) => q.id).toSet(), hasLength(10));
    expect(third.seen, hasLength(7));
  });

  test('a round says when it is reusing answered questions', () {
    final bank = byCat('anbiya').take(12).toList();
    final first = nextCategoryRound(bank, const <String>{});
    expect(first.repeats, isFalse, reason: 'twelve unseen questions remain');
    final second = nextCategoryRound(bank, first.seen);
    expect(second.repeats, isTrue, reason: 'only two unseen questions remain');
    expect(second.questions.map((q) => q.id).toSet(), hasLength(10));
  });

  test('all questions have four different answer strings', () {
    for (final q in allQuestions) {
      expect(
        q.options.map((s) => s.trim()).toSet(),
        hasLength(4),
        reason: q.id,
      );
    }
  });
}

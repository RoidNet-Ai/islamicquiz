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

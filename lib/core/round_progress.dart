import 'questions.dart';

/// A round spends unseen questions first. Once a bank is exhausted, start
/// another pass without repeating a question inside this round.
({List<Q> questions, Set<String> seen, bool repeats}) nextCategoryRound(
  List<Q> bank,
  Set<String> previous,
) {
  final prior = previous.intersection(bank.map((q) => q.id).toSet());
  final unseen = bank.where((q) => !prior.contains(q.id)).toList()..shuffle();
  final seen = bank.where((q) => prior.contains(q.id)).toList()..shuffle();
  final questions = [...unseen, ...seen].take(10).toList();
  return (
    repeats: unseen.length < 10,
    questions: questions,
    seen: {
      if (unseen.length >= 10) ...prior,
      for (final q in questions)
        if (unseen.length >= 10 || prior.contains(q.id)) q.id,
    },
  );
}

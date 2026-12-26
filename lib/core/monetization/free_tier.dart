import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../billing/billing.dart';
import '../config/app_config.dart';
import '../questions.dart';

/// The free/Pro gate over the question bank.
///
/// Free is 35% of every category (rounded down, so never more than
/// 35%), capped at 100 questions per category. With the shipped bank
/// (anbiya 95, quran 704, sira 146, fiqh 106, aqida 32, akhlaq 53 =
/// 1,136) free is 33 + 100 + 51 + 37 + 11 + 18 = 250 and 886 stay
/// locked.
///
/// The free set is NOT the first questions in bank order. The quran
/// category is 115 reviewed questions followed by 589 generated ones,
/// so a bank-order prefix would make the free tier almost entirely
/// reviewed with no generated questions and would misrepresent the
/// category. Instead each question carries a deterministic rank from a
/// golden-ratio stride over its bank index (see [_rankKey]), and the
/// free set is the lowest ranks: evenly interleaved across the whole
/// category, identical on every device and launch, and monotonic --
/// when a rewarded ad raises the open count, questions only ever join
/// the open set, none ever leave it.
///
/// A rewarded ad unlocks [AppConfig.rewardedUnlockCount] more questions
/// in one category (the next ranks), persisted per category and
/// stackable up to the category size. Pro unlocks everything.
///
/// Fail-closed: the gate is built from [pro] alone. No RevenueCat key, a
/// configure failure or no network all leave pro false, so paid content
/// stays locked while the free set stays open; a cached Pro entitlement
/// passes pro true and unlocks everything.
///
/// [bank] must be in bank order (allQuestions preserves it). A question
/// that is not in the bank at all (a test fixture) is not paid content
/// and is never locked by this gate; every real entry point filters its
/// pool through [unlockedOnly] before starting, and the quiz session
/// re-checks with [isKnownLocked] as a backstop.
class FreeTierGate {
  FreeTierGate({
    required List<Q> bank,
    required this.pro,
    this.rewardedUnlocks = const {},
  }) {
    final byCategory = <String, List<Q>>{};
    for (final q in bank) {
      byCategory.putIfAbsent(q.cat, () => []).add(q);
    }
    byCategory.forEach((cat, questions) {
      _categorySizes[cat] = questions.length;
      final order = List<int>.generate(questions.length, (i) => i)
        ..sort((a, b) => _rankKey(a).compareTo(_rankKey(b)));
      for (var rank = 0; rank < order.length; rank++) {
        _indexInCategory[questions[order[rank]].id] = rank;
      }
    });
  }

  /// Deterministic interleaving key for a bank index: the fractional
  /// part of (index + 1) times the golden-ratio conjugate. Sorting by
  /// it spreads any prefix evenly over the whole category (a low-
  /// discrepancy sequence), so the free set represents the category --
  /// reviewed and generated quran questions alike -- instead of being
  /// its first slice.
  static double _rankKey(int index) =>
      ((index + 1) * 0.6180339887498949) % 1.0;

  /// The gate for a reader who has bought nothing and watched nothing:
  /// the default every entry point falls back to.
  factory FreeTierGate.free() => FreeTierGate(bank: allQuestions, pro: false);

  final bool pro;

  /// category -> extra questions unlocked by rewarded ads in it.
  final Map<String, int> rewardedUnlocks;

  final Map<String, int> _indexInCategory = {};
  final Map<String, int> _categorySizes = {};

  /// How many of [categorySize] questions are free before rewarded ads:
  /// 35% of the category (rounded down, never more than 35%), capped at
  /// 100, never more than the category.
  static int freeCountFor(int categorySize) {
    if (categorySize <= 0) return 0;
    final share = (categorySize * AppConfig.freeFractionPerCategory).floor();
    return min(categorySize, min(AppConfig.freeCapPerCategory, share));
  }

  int categorySize(String cat) => _categorySizes[cat] ?? 0;

  /// Questions open in [cat] right now: the whole category for Pro,
  /// otherwise free + rewarded, capped at the category size.
  int unlockedCount(String cat) {
    final size = categorySize(cat);
    if (pro) return size;
    final rewarded = rewardedUnlocks[cat] ?? 0;
    return min(size, freeCountFor(size) + max(0, rewarded));
  }

  int lockedCount(String cat) => categorySize(cat) - unlockedCount(cat);

  int get totalUnlocked =>
      _categorySizes.keys.fold(0, (sum, c) => sum + unlockedCount(c));

  int get totalLocked =>
      _categorySizes.keys.fold(0, (sum, c) => sum + lockedCount(c));

  bool isUnlocked(Q q) {
    if (pro) return true;
    final index = _indexInCategory[q.id];
    if (index == null) return true; // not bank content; see class doc
    return index < unlockedCount(q.cat);
  }

  bool isLocked(Q q) => !isUnlocked(q);

  /// True only for a bank question this gate locks (the quiz backstop).
  bool isKnownLocked(Q q) =>
      !pro &&
      _indexInCategory.containsKey(q.id) &&
      _indexInCategory[q.id]! >= unlockedCount(q.cat);

  List<Q> unlockedOnly(Iterable<Q> pool) => [
    for (final q in pool)
      if (isUnlocked(q)) q,
  ];

  List<Q> lockedOnly(Iterable<Q> pool) => [
    for (final q in pool)
      if (isKnownLocked(q)) q,
  ];
}

/// Ten questions for one day from the pool the reader may open, the same
/// on every device with the same pool: one question from each category
/// per pass, shuffled with the day as the seed (the dailyChallenge
/// algorithm, applied to the unlocked pool so a locked question can
/// never enter a daily or duel round).
///
/// [pinnedSeed] replaces the day as that seed. A capture build passes one so
/// the frames it draws do not change with the date; nothing else passes it, so
/// a reader is dealt the day's set exactly as before. A caller that deals two
/// sets at once gives them different pins, or it deals the same questions
/// twice.
List<Q> dailyFromPool(List<Q> pool, DateTime now, {int? pinnedSeed}) {
  final day = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(now.year)).inDays;
  final rng = Random(pinnedSeed ?? day);
  final pools = [
    for (final cat in cats)
      pool.where((q) => q.cat == cat).toList()..shuffle(rng),
  ];
  final picked = <Q>[];
  for (var round = 0; picked.length < 10; round++) {
    var dealt = false;
    for (final p in pools) {
      if (round < p.length) {
        picked.add(p[round]);
        dealt = true;
        if (picked.length == 10) break;
      }
    }
    if (!dealt) break; // pool smaller than a round; return what exists
  }
  return picked;
}

/// Rewarded unlocks per category, persisted. Watching a rewarded ad adds
/// [AppConfig.rewardedUnlockCount] to one category, stackable.
class RewardedUnlocksNotifier extends Notifier<Map<String, int>> {
  static String _key(String cat) => 'rewarded_unlocks_$cat';
  SharedPreferences? _prefs;

  @override
  Map<String, int> build() {
    Future.microtask(_load);
    return const {};
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      state = {
        for (final cat in cats)
          if ((_prefs!.getInt(_key(cat)) ?? 0) > 0)
            cat: _prefs!.getInt(_key(cat))!,
      };
    } catch (_) {
      // No preferences store: unlocks simply do not persist.
    }
  }

  Future<void> addUnlock(String cat) async {
    final next = (state[cat] ?? 0) + AppConfig.rewardedUnlockCount;
    state = {...state, cat: next};
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setInt(_key(cat), next);
    } catch (_) {}
  }
}

final rewardedUnlocksProvider =
    NotifierProvider<RewardedUnlocksNotifier, Map<String, int>>(
      RewardedUnlocksNotifier.new,
    );

/// The gate every entry point reads: Pro from billing, rewarded unlocks
/// from their notifier. Fail-closed by construction (see [FreeTierGate]).
final gateProvider = Provider<FreeTierGate>((ref) {
  final pro = ref.watch(billingProvider).pro;
  final rewarded = ref.watch(rewardedUnlocksProvider);
  return FreeTierGate(bank: allQuestions, pro: pro, rewardedUnlocks: rewarded);
});

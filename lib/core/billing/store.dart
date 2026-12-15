/// What the app needs from a store, with nothing store-specific in it. The
/// paywall and the entitlement logic talk to this, so a fake store can drive
/// the whole purchase path in tests without a device or an account.
class StorePlan {
  const StorePlan({
    required this.id,
    required this.kind,
    required this.priceString,
    this.price = 0,
    this.currency = '',
    this.hasIntroOffer = false,
  });

  /// The store product identifier.
  final String id;

  /// One of IAPConfig.kinds (pro_weekly / pro_monthly / pro_yearly /
  /// pro_lifetime).
  final String kind;

  /// Price exactly as the store formats it.
  final String priceString;

  /// The same price as a number, for comparisons.
  final double price;

  final String currency;

  /// A free trial or introductory price the store will charge after.
  final bool hasIntroOffer;
}

class StoreOfferings {
  const StoreOfferings({required this.plans, this.discountPlans = const []});

  /// Full-price plans for the first paywall.
  final List<StorePlan> plans;

  /// Real discount plans (welcome offering) shown when the first
  /// paywall is closed. Empty when the store has none loaded; the
  /// discount page then says purchases are unavailable, never invents
  /// a price.
  final List<StorePlan> discountPlans;

  StorePlan? byKind(String kind) {
    for (final p in plans) {
      if (p.kind == kind) return p;
    }
    return null;
  }
}

enum PurchaseOutcome {
  /// The store charged and the entitlement is active.
  success,

  /// The user backed out. Nothing changed and nothing needs saying.
  cancelled,

  /// The store or the network refused. Nothing changed; the user needs a way
  /// to try again.
  failed,
}

abstract class StoreGateway {
  /// True when a store is reachable and can take payments.
  bool get configured;

  Future<void> configure();

  /// Reads the entitlement from the store, not from the app's cache.
  Future<bool> hasEntitlement();

  Future<StoreOfferings?> loadOfferings();

  Future<PurchaseOutcome> buy(StorePlan plan);

  /// True when a previous purchase was found and the entitlement is active.
  Future<bool> restore();

  /// The store can change the entitlement outside the app (renewal, refund,
  /// expiry). The notifier follows it.
  void onEntitlementChanged(void Function(bool pro) listener);
}

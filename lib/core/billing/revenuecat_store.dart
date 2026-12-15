import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/iap_config.dart';
import 'store.dart';

/// The real store: RevenueCat over the platform billing library.
class RevenueCatStore implements StoreGateway {
  bool _configured = false;

  @override
  bool get configured => _configured;

  @override
  Future<void> configure() async {
    final key = IAPConfig.apiKey;
    if (key.isEmpty) return;
    await Purchases.configure(PurchasesConfiguration(key));
    _configured = true;
  }

  @override
  Future<bool> hasEntitlement() async {
    if (!_configured) return false;
    final info = await Purchases.getCustomerInfo();
    return info.entitlements.active.containsKey(IAPConfig.entitlement);
  }

  @override
  void onEntitlementChanged(void Function(bool pro) listener) {
    if (!_configured) return;
    Purchases.addCustomerInfoUpdateListener(
      (info) =>
          listener(info.entitlements.active.containsKey(IAPConfig.entitlement)),
    );
  }

  StorePlan _plan(Package p) {
    final id = p.storeProduct.identifier;
    var kind = '';
    for (final k in IAPConfig.kinds) {
      if (id.contains(k)) kind = k;
    }
    return StorePlan(
      id: id,
      kind: kind,
      priceString: p.storeProduct.priceString,
      price: p.storeProduct.price,
      currency: p.storeProduct.currencyCode,
      hasIntroOffer: p.storeProduct.introductoryPrice != null,
    );
  }

  StoreOfferings? _offerings(Offering? o) {
    if (o == null) return null;
    final plans = <StorePlan>[];
    for (final p in o.availablePackages) {
      final plan = _plan(p);
      if (plan.kind.isNotEmpty) plans.add(plan);
    }
    plans.sort(
      (a, b) =>
          IAPConfig.kinds.indexOf(a.kind).compareTo(IAPConfig.kinds.indexOf(b.kind)),
    );
    return StoreOfferings(plans: plans);
  }

  @override
  Future<StoreOfferings?> loadOfferings() async {
    if (!_configured) return null;
    final all = await Purchases.getOfferings();
    final current = _offerings(all.current);
    if (current == null) return null;
    // Discount plans live in the welcome offering; fall back to any
    // discount-kind package in the current offering.
    final welcome = _offerings(all.all[IAPConfig.offeringWelcome]);
    final discount = (welcome?.plans.isNotEmpty ?? false)
        ? welcome!.plans
              .where((p) => IAPConfig.discountKinds.contains(p.kind))
              .toList()
        : current.plans
              .where((p) => IAPConfig.discountKinds.contains(p.kind))
              .toList();
    return StoreOfferings(
      plans: current.plans
          .where((p) => IAPConfig.paywallKinds.contains(p.kind))
          .toList(),
      discountPlans: discount,
    );
  }

  @override
  Future<PurchaseOutcome> buy(StorePlan plan) async {
    if (!_configured) return PurchaseOutcome.failed;
    try {
      final all = await Purchases.getOfferings();
      Package? chosen;
      // Search EVERY offering, not only the current one: a plan that lives
      // in its own offering must still be buyable from the paywall.
      for (final offering in all.all.values) {
        for (final p in offering.availablePackages) {
          if (p.storeProduct.identifier == plan.id) chosen = p;
        }
      }
      if (chosen == null) return PurchaseOutcome.failed;
      final result = await Purchases.purchase(PurchaseParams.package(chosen));
      final pro = result.customerInfo.entitlements.active.containsKey(
        IAPConfig.entitlement,
      );
      return pro ? PurchaseOutcome.success : PurchaseOutcome.failed;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      debugPrint('purchase failed: $code');
      return PurchaseOutcome.failed;
    }
  }

  @override
  Future<bool> restore() async {
    if (!_configured) return false;
    final info = await Purchases.restorePurchases();
    return info.entitlements.active.containsKey(IAPConfig.entitlement);
  }
}

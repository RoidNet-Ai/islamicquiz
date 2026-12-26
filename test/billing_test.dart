import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/billing/billing.dart';
import 'package:islamicquiz/core/billing/store.dart';
import 'package:islamicquiz/core/config/iap_config.dart';
import 'package:islamicquiz/core/monetization/free_tier.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeStore implements StoreGateway {
  FakeStore({this.hasKey = true, this.entitled = false, this.fail = false});

  final bool hasKey;
  bool entitled;
  final bool fail;
  bool _configured = false;

  @override
  bool get configured => _configured;

  @override
  Future<void> configure() async {
    if (fail) throw StateError('configure failed');
    _configured = hasKey;
  }

  @override
  Future<bool> hasEntitlement() async => entitled;

  @override
  Future<StoreOfferings?> loadOfferings() async => const StoreOfferings(
    plans: [
      StorePlan(
        id: IAPConfig.proMonthly,
        kind: 'pro_monthly',
        priceString: '\$4.99',
        price: 4.99,
      ),
    ],
  );

  @override
  Future<PurchaseOutcome> buy(StorePlan plan) async {
    entitled = true;
    return PurchaseOutcome.success;
  }

  @override
  Future<bool> restore() async => entitled;

  @override
  void onEntitlementChanged(void Function(bool pro) listener) {}
}

ProviderContainer containerWith(FakeStore store) => ProviderContainer(
  overrides: [storeGatewayProvider.overrideWithValue(store)],
);

/// The store reports a completed purchase, but RevenueCat's customer info only
/// carries the entitlement a moment later. This is the case that used to be
/// reported to a charged buyer as a failed purchase.
class LaggingStore extends FakeStore {
  LaggingStore({this.grants = true, this.delay = const Duration(milliseconds: 5)});

  /// False models a purchase whose entitlement never arrives at all.
  final bool grants;
  final Duration delay;

  void Function(bool)? _listener;
  bool _granted = false;

  @override
  Future<PurchaseOutcome> buy(StorePlan plan) async {
    if (grants) {
      Timer(delay, () {
        _granted = true;
        _listener?.call(true);
      });
    }
    return PurchaseOutcome.success;
  }

  @override
  Future<bool> hasEntitlement() async => _granted;

  @override
  void onEntitlementChanged(void Function(bool) listener) => _listener = listener;
}

/// Fail-closed billing: no key, a configure failure or offline must keep
/// paid content locked and the free tier open; only an entitlement
/// (live or cached) unlocks.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no RevenueCat key: paid stays locked, free stays open', () async {
    SharedPreferences.setMockInitialValues({});
    final c = containerWith(FakeStore(hasKey: false));
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    final billing = c.read(billingProvider);
    expect(billing.configured, isFalse);
    expect(billing.pro, isFalse);
    expect(billing.gating, isTrue);
    final gate = c.read(gateProvider);
    expect(gate.totalUnlocked, 250);
    expect(gate.totalLocked, 886);
  });

  test('configure failure: fail-closed, cached Pro not cleared', () async {
    SharedPreferences.setMockInitialValues({
      IAPConfig.premiumStatusKey: true,
    });
    final c = containerWith(FakeStore(fail: true));
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    expect(c.read(billingProvider).pro, isTrue);
    expect(c.read(gateProvider).totalLocked, 0);
  });

  test('configure failure without cache: locked', () async {
    SharedPreferences.setMockInitialValues({});
    final c = containerWith(FakeStore(fail: true));
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    expect(c.read(billingProvider).pro, isFalse);
    expect(c.read(gateProvider).totalLocked, 886);
  });

  test('entitlement unlocks and is cached', () async {
    SharedPreferences.setMockInitialValues({});
    final c = containerWith(FakeStore(entitled: true));
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    expect(c.read(billingProvider).pro, isTrue);
    expect(c.read(gateProvider).totalLocked, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(IAPConfig.premiumStatusKey), isTrue);
  });

  test('purchase unlocks through the fake store', () async {
    SharedPreferences.setMockInitialValues({});
    final c = containerWith(FakeStore());
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    expect(c.read(billingProvider).pro, isFalse);
    final plan = c.read(billingProvider).current!.plans.single;
    final result = await c.read(billingProvider.notifier).buy(plan);
    expect(result, BuyResult.success);
    expect(c.read(gateProvider).totalLocked, 0);
  });

  test('a purchase whose entitlement lands a tick late is not a failure',
      () async {
    SharedPreferences.setMockInitialValues({});
    final c = containerWith(LaggingStore());
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    final plan = c.read(billingProvider).current!.plans.single;
    final result = await c.read(billingProvider.notifier).buy(plan);
    expect(result, BuyResult.success);
    expect(c.read(billingProvider).error, isNull);
    expect(c.read(billingProvider).pro, isTrue);
    expect(c.read(gateProvider).totalLocked, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(IAPConfig.premiumStatusKey), isTrue);
  });

  test('a purchase whose entitlement never lands is confirming, not failed',
      () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer(
      overrides: [
        storeGatewayProvider.overrideWithValue(LaggingStore(grants: false)),
        purchaseConfirmTimeoutProvider.overrideWithValue(
          const Duration(milliseconds: 20),
        ),
      ],
    );
    addTearDown(c.dispose);
    await c.read(billingProvider.notifier).ensureReady();
    final plan = c.read(billingProvider).current!.plans.single;
    final result = await c.read(billingProvider.notifier).buy(plan);
    expect(result, BuyResult.confirming);
    expect(c.read(billingProvider).error, isNot('purchase'));
    expect(c.read(billingProvider).pro, isFalse);
  });

  test('product ids follow the fleet pattern', () {
    expect(IAPConfig.proWeekly, 'com.roidnet.islamicquiz.pro_weekly');
    expect(IAPConfig.proMonthly, 'com.roidnet.islamicquiz.pro_monthly');
    expect(IAPConfig.proYearly, 'com.roidnet.islamicquiz.pro_yearly');
    expect(IAPConfig.proLifetime, 'com.roidnet.islamicquiz.pro_lifetime');
    expect(IAPConfig.entitlement, 'pro');
  });
}

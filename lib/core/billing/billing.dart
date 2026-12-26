import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/iap_config.dart';
import 'revenuecat_store.dart';
import 'store.dart';

/// Billing state. Fail-closed: [gating] is simply "not Pro", whether or
/// not a store is configured. Without a RevenueCat key, on a configure
/// failure or offline, paid content stays LOCKED and the free tier stays
/// open. Only a Pro entitlement (live, or cached from an earlier one)
/// unlocks paid content; a missing key never unlocks it.
class BillingState {
  const BillingState({
    this.configured = false,
    this.pro = false,
    this.ready = false,
    this.current,
    this.loading = false,
    this.error,
  });

  final bool configured;
  final bool pro;

  /// True once the first entitlement check has settled (configured or
  /// not, success or failure). Before that, [pro] is only the cached
  /// value: the one post-onboarding paywall waits for ready instead of
  /// bouncing a subscriber whose entitlement is still loading.
  final bool ready;
  final StoreOfferings? current;
  final bool loading;
  final String? error;

  /// True when free-tier limits and paywalls apply.
  bool get gating => !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    bool? ready,
    StoreOfferings? current,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => BillingState(
    configured: configured ?? this.configured,
    pro: pro ?? this.pro,
    ready: ready ?? this.ready,
    current: current ?? this.current,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
  );
}

class BillingNotifier extends Notifier<BillingState> {
  final Completer<void> _readyCompleter = Completer<void>();
  SharedPreferences? _prefs;

  /// Settles when the first entitlement check has finished, however it
  /// finished. A caller that must not show a paywall to a subscriber
  /// (the one post-onboarding paywall) awaits this first, with its own
  /// timeout; after the timeout the gate is fail-closed.
  Future<void> ensureReady() => _readyCompleter.future;

  @override
  BillingState build() {
    Future.microtask(_init);
    return const BillingState();
  }

  StoreGateway get _store => ref.read(storeGatewayProvider);

  /// Settles when the entitlement arrives while a purchase waits for it.
  Completer<void>? _proArrived;

  /// Writes the entitlement and the cache that carries it across restarts.
  ///
  /// The state moves first so the UI reacts on the same frame; the
  /// SharedPreferences write is awaited by callers that must not report a
  /// purchase as done before the cache can survive a crash in the next
  /// instant. A write that fails is logged, never thrown: losing the cache
  /// costs a re-read from the store, not the entitlement itself.
  Future<void> _setPro(bool pro) async {
    state = state.copyWith(pro: pro);
    if (pro) {
      final waiting = _proArrived;
      if (waiting != null && !waiting.isCompleted) waiting.complete();
    }
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await prefs.setBool(IAPConfig.premiumStatusKey, pro);
    } catch (e) {
      debugPrint('Billing: could not cache the entitlement: $e');
    }
  }

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      // Cached entitlement first: a subscriber keeps access even when the
      // store cannot be reached at all.
      final cached = _prefs!.getBool(IAPConfig.premiumStatusKey) ?? false;
      if (cached) state = state.copyWith(pro: true);
    } catch (_) {
      // No preferences store (a widget test that did not stub one): the
      // gate stays fail-closed and the store check still runs.
    }
    try {
      await _store.configure();
      if (!_store.configured) {
        // No key: fail-closed. pro keeps its cached value, paid stays
        // locked for everyone else, and the check has settled.
        state = state.copyWith(ready: true);
        return;
      }
      state = state.copyWith(configured: true);
      _store.onEntitlementChanged((pro) {
        unawaited(_setPro(pro));
      });
      await _setPro(await _store.hasEntitlement());
      state = state.copyWith(ready: true);
      await refreshOfferings();
    } catch (e) {
      // Configure/entitlement failure (offline included): fail-closed,
      // and a cached Pro entitlement is NOT cleared by the failure.
      debugPrint('Billing: init failed: $e');
      state = state.copyWith(error: 'init', ready: true);
    } finally {
      if (!_readyCompleter.isCompleted) _readyCompleter.complete();
    }
  }

  Future<void> refreshOfferings() async {
    if (!state.configured) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final offerings = await _store.loadOfferings();
      state = state.copyWith(current: offerings, loading: false);
    } catch (e) {
      debugPrint('Billing: offerings failed: $e');
      state = state.copyWith(loading: false, error: 'offerings');
    }
  }

  /// What the buyer should be told, which is not the same as what the store
  /// returned: a charge whose entitlement has not landed yet is [confirming],
  /// never a failure.
  Future<BuyResult> buy(StorePlan plan) async {
    state = state.copyWith(loading: true, clearError: true);
    final outcome = await _store.buy(plan);
    switch (outcome) {
      case PurchaseOutcome.success:
        final confirmed = await _confirmEntitlement();
        state = confirmed
            ? state.copyWith(loading: false, clearError: true)
            : state.copyWith(loading: false, error: 'confirming');
        return confirmed ? BuyResult.success : BuyResult.confirming;
      case PurchaseOutcome.cancelled:
        state = state.copyWith(loading: false);
        return BuyResult.cancelled;
      case PurchaseOutcome.failed:
        state = state.copyWith(loading: false, error: 'purchase');
        return BuyResult.failed;
    }
  }

  /// True when the entitlement is active now or arrives within
  /// [purchaseConfirmTimeoutProvider].
  ///
  /// The store reports a completed purchase a beat before RevenueCat's
  /// customer info carries the entitlement. Reading once and calling that
  /// failure told a charged buyer their purchase failed. The listener is
  /// armed before the read so a late entitlement cannot slip between the two,
  /// and a timeout answers "not yet", never "no".
  Future<bool> _confirmEntitlement() async {
    final arrived = Completer<void>();
    _proArrived = arrived;
    try {
      if (await _store.hasEntitlement()) {
        await _setPro(true);
        return true;
      }
      await arrived.future.timeout(ref.read(purchaseConfirmTimeoutProvider));
      return state.pro;
    } on TimeoutException {
      return state.pro;
    } catch (e) {
      debugPrint('Billing: entitlement confirm failed: $e');
      return state.pro;
    } finally {
      if (identical(_proArrived, arrived)) _proArrived = null;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final pro = await _store.restore();
      await _setPro(pro);
      state = state.copyWith(loading: false);
      return pro;
    } catch (_) {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

/// What the buyer is told after a purchase attempt.
enum BuyResult {
  /// Charged, and the entitlement is active.
  success,

  /// The buyer backed out. Nothing changed and nothing needs saying.
  cancelled,

  /// The store refused. Nothing was charged.
  failed,

  /// Charged, and the entitlement has not landed yet. The app keeps listening
  /// and unlocks when it arrives, so the buyer is told it is being confirmed
  /// rather than told it failed.
  confirming,
}

/// How long a completed purchase waits for the store's customer info to carry
/// the entitlement before the buyer is told it is still confirming. Long
/// enough for a slow network to answer, short enough that a spinner does not
/// sit on screen.
final purchaseConfirmTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 10),
);

/// Overridden with a fake in tests so the whole purchase path can run without
/// a store, a device or an account.
final storeGatewayProvider = Provider<StoreGateway>((ref) => RevenueCatStore());

final billingProvider = NotifierProvider<BillingNotifier, BillingState>(
  BillingNotifier.new,
);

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

  void _setPro(bool pro) {
    _prefs?.setBool(IAPConfig.premiumStatusKey, pro);
    state = state.copyWith(pro: pro);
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
      _store.onEntitlementChanged(_setPro);
      _setPro(await _store.hasEntitlement());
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

  /// Returns true when the purchase unlocked pro.
  Future<bool> buy(StorePlan plan) async {
    state = state.copyWith(loading: true, clearError: true);
    final outcome = await _store.buy(plan);
    switch (outcome) {
      case PurchaseOutcome.success:
        _setPro(await _store.hasEntitlement());
        state = state.copyWith(loading: false);
        return state.pro;
      case PurchaseOutcome.cancelled:
        state = state.copyWith(loading: false);
        return false;
      case PurchaseOutcome.failed:
        state = state.copyWith(loading: false, error: 'purchase');
        return false;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final pro = await _store.restore();
      _setPro(pro);
      state = state.copyWith(loading: false);
      return pro;
    } catch (_) {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

/// Overridden with a fake in tests so the whole purchase path can run without
/// a store, a device or an account.
final storeGatewayProvider = Provider<StoreGateway>((ref) => RevenueCatStore());

final billingProvider = NotifierProvider<BillingNotifier, BillingState>(
  BillingNotifier.new,
);

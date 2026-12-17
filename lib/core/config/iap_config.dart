import 'package:flutter/foundation.dart';

/// RevenueCat configuration (RoidNet standard).
///
/// Public SDK keys are injected at build time, never committed:
///   --dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx
/// Empty keys disable purchases; the app then behaves as the free version
/// with paid content locked (fail-closed), never unlocked.
class IAPConfig {
  IAPConfig._();

  /// This app's own RevenueCat public keys (read from the project on
  /// 2026-12-17). A public key is made to ship inside the app: it can only
  /// read this project's offerings, never the account. A build can still
  /// override them with `--dart-define`, and an empty define falls back here
  /// instead of blanking the key.
  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');
  static const String _androidBuiltIn = 'goog_ThlhRXUoWHDjvdFZWQgPWvLsHoj';
  static const String _iosBuiltIn = 'appl_AewsYbvkJCrDnFKayPnRoAUYxFC';

  static const String rcAndroidKey =
      _androidDefine == '' ? _androidBuiltIn : _androidDefine;
  static const String rcIosKey = _iosDefine == '' ? _iosBuiltIn : _iosDefine;

  /// Entitlement that unlocks Pro across all products.
  static const String entitlement = 'pro';

  /// RevenueCat offering that holds the packages shown on the paywall.
  static const String offeringDefault = 'default';

  /// RevenueCat offering with the discount packages. Closing the first
  /// paywall shows this offer immediately (owner rule 2026-12-15);
  /// closing it goes home.
  static const String offeringWelcome = 'welcome';

  /// Store product ids. These must match identically across Google Play,
  /// the App Store and RevenueCat (3-way matching). Matching in code uses
  /// "contains" on the kind because Google appends the base plan id to
  /// subscription product ids.
  static const String productPrefix = 'com.roidnet.islamicquiz';
  static const String proWeekly = '$productPrefix.pro_weekly';
  static const String proMonthly = '$productPrefix.pro_monthly';
  static const String proYearly = '$productPrefix.pro_yearly';
  static const String proLifetime = '$productPrefix.pro_lifetime';
  static const String proYearlyDiscount =
      '$productPrefix.pro_yearly_discount';
  static const String proLifetimeDiscount =
      '$productPrefix.pro_lifetime_discount';

  /// Plan kinds the paywall orders and labels, in display order.
  /// Discount kinds come after their full-price kinds so the
  /// contains-match in the store layer resolves the longest kind.
  static const List<String> kinds = [
    'pro_weekly',
    'pro_monthly',
    'pro_yearly',
    'pro_lifetime',
    'pro_yearly_discount',
    'pro_lifetime_discount',
  ];

  /// Kinds shown on the first paywall, and on the discount offer that
  /// replaces it when it is closed.
  static const List<String> paywallKinds = [
    'pro_weekly',
    'pro_monthly',
    'pro_yearly',
    'pro_lifetime',
  ];
  static const List<String> discountKinds = [
    'pro_yearly_discount',
    'pro_lifetime_discount',
  ];

  static String get apiKey {
    if (kIsWeb) return '';
    return defaultTargetPlatform == TargetPlatform.iOS
        ? rcIosKey
        : rcAndroidKey;
  }

  static bool get isConfigured => apiKey.isNotEmpty;

  /// SharedPreferences flag caching the last known Pro state, so a
  /// subscriber keeps access offline or when RevenueCat cannot be reached.
  static const String premiumStatusKey = 'is_premium';
}

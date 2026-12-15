import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ads_init.dart';

/// Interstitial and app-open ads, shown only at natural breaks and
/// never to a Pro reader (every paid plan removes all ads).
///
/// Policy shape (Google): an interstitial only after a finished round
/// (never during a question or its explanation), capped to every
/// third finished round and at most one per three minutes; an
/// app-open ad only when the reader returns from the background
/// (never on cold start, never over the paywall/onboarding, which the
/// caller gates), at most one per four hours. Both preload after ads
/// are ready and collapse to nothing on no-fill.
class FullScreenAds {
  FullScreenAds._();

  static InterstitialAd? _interstitial;
  static AppOpenAd? _appOpen;
  static bool _loadingInterstitial = false;
  static bool _loadingAppOpen = false;
  static int _roundsSinceInterstitial = 0;
  static bool _shownInterstitialOnce = false;
  static DateTime? _lastInterstitialAt;
  static DateTime? _lastAppOpenAt;
  static bool _showing = false;

  static bool get _ready =>
      !kIsWeb && AdConfig.isConfigured && AdsInit.adsReady.value;

  /// Preload both formats. Safe to call repeatedly; a Pro reader's
  /// app never calls this and never shows either format.
  static void preload() {
    if (!_ready) return;
    _loadInterstitial();
    _loadAppOpen();
  }

  static void _loadInterstitial() {
    if (_interstitial != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
          debugPrint('${AdsInit.logTag}: interstitial loaded');
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint(
            '${AdsInit.logTag}: interstitial ${error.code} ${error.message}',
          );
        },
      ),
    );
  }

  static void _loadAppOpen() {
    if (_appOpen != null || _loadingAppOpen) return;
    _loadingAppOpen = true;
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId,
      request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingAppOpen = false;
          _appOpen = ad;
          debugPrint('${AdsInit.logTag}: app-open loaded');
        },
        onAdFailedToLoad: (error) {
          _loadingAppOpen = false;
          debugPrint(
            '${AdsInit.logTag}: app-open ${error.code} ${error.message}',
          );
        },
      ),
    );
  }

  /// A round just finished. Shows an interstitial on every third
  /// finished round, at most one per three minutes, and only for a
  /// non-Pro reader. Returns true when an ad was shown.
  static bool onRoundFinished({required bool pro}) {
    if (pro || !_ready || _showing) return false;
    _roundsSinceInterstitial++;
    final last = _lastInterstitialAt;
    // First finished round is a natural break too; after that, every
    // third round. Never during a question or its explanation.
    if (_shownInterstitialOnce && _roundsSinceInterstitial < 3) {
      return false;
    }
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 3)) {
      return false;
    }
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return false;
    }
    _interstitial = null;
    _roundsSinceInterstitial = 0;
    _shownInterstitialOnce = true;
    _lastInterstitialAt = DateTime.now();
    _showInterstitial(ad);
    return true;
  }

  /// The reader returned from the background. Shows the app-open ad
  /// at most once per four hours, never for Pro. The caller must not
  /// call this on cold start or while onboarding/paywall is up.
  static bool onReturnedFromBackground({required bool pro}) {
    if (pro || !_ready || _showing) return false;
    final last = _lastAppOpenAt;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(hours: 4)) {
      return false;
    }
    final ad = _appOpen;
    if (ad == null) {
      _loadAppOpen();
      return false;
    }
    _appOpen = null;
    _lastAppOpenAt = DateTime.now();
    _showAppOpen(ad);
    return true;
  }

  static void _showInterstitial(InterstitialAd ad) {
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _showing = false;
        ad.dispose();
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        debugPrint(
          '${AdsInit.logTag}: interstitial show failed ${error.code} ${error.message}',
        );
        ad.dispose();
        preload();
      },
    );
    ad.show();
    debugPrint('${AdsInit.logTag}: interstitial shown');
  }

  static void _showAppOpen(AppOpenAd ad) {
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _showing = false;
        ad.dispose();
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _showing = false;
        debugPrint(
          '${AdsInit.logTag}: app-open show failed ${error.code} ${error.message}',
        );
        ad.dispose();
        preload();
      },
    );
    ad.show();
    debugPrint('${AdsInit.logTag}: app-open shown');
  }
}

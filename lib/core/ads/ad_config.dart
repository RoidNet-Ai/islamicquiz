import 'package:flutter/foundation.dart';

/// The AdMob identifiers this app is wired to, read from its own record on
/// account pub-1953373847953177.
///
/// They are committed here rather than passed in at build time. The fleet's
/// silent failure was a build that fell back to Google's test publisher: it
/// looked wired, served nothing and earned nothing. There is no fallback here.
/// [isConfigured] is the one thing the rest of the app reads, and an id that is
/// missing, malformed or Google's test publisher turns ads off.
class AdConfig {
  AdConfig._();

  /// Google's test publisher. Nothing in this app may point at it.
  static const String testPublisher = 'ca-app-pub-3940256099942544';

  /// The app records: islamicquiz, Android ca-app-pub-1953373847953177~2150957824
  /// and iOS ca-app-pub-1953373847953177~8708627319.
  static const String androidAppId = 'ca-app-pub-1953373847953177~2150957824';
  static const String iosAppId = 'ca-app-pub-1953373847953177~8708627319';

  /// The Banner unit of each record.
  static const String androidBannerUnitId =
      'ca-app-pub-1953373847953177/3647872324';
  static const String iosBannerUnitId = 'ca-app-pub-1953373847953177/7395545647';

  /// The Rewarded unit of each record, injected at build time:
  ///   --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-.../...
  ///   --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-.../...
  /// The units do not exist on the AdMob records yet (only Banner was
  /// created), so until they are created and injected the rewarded entry
  /// point is present but reports itself unavailable and unlocks nothing.
  /// There is deliberately no test-unit fallback.
  static const String androidRewardedUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: '',
  );
  static const String iosRewardedUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_IOS',
    defaultValue: '',
  );

  static String get rewardedUnitId =>
      isIos ? iosRewardedUnitId : androidRewardedUnitId;

  /// True only when a real rewarded unit id was injected for this platform.
  static bool get isRewardedConfigured =>
      isConfigured && isReal(rewardedUnitId);

  /// Ads are non-personalised on iOS, always: no tracking permission is asked
  /// for and no advertising identifier is used, so the app needs no prompt and
  /// no tracking declaration.
  static bool nonPersonalized = false;

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? iosAppId : androidAppId;

  static String get bannerUnitId =>
      isIos ? iosBannerUnitId : androidBannerUnitId;

  /// True only when every identifier this app uses is a real one.
  /// Capture builds run with ads off: a store screenshot may not carry an ad.
  /// Defaults to false, so only the screenshot job turns it on.
  static const bool captureMode = bool.fromEnvironment('CAPTURE_MODE');

  static bool get isConfigured =>
      !captureMode &&
      isReal(androidAppId) &&
      isReal(iosAppId) &&
      isReal(androidBannerUnitId) &&
      isReal(iosBannerUnitId);

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A real AdMob id: the publisher and unit shape, and not the test publisher.
  static bool isReal(String id) =>
      _shape.hasMatch(id) && !id.startsWith(testPublisher);
}

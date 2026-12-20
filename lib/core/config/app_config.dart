import '../ads/ad_config.dart';

/// Central app configuration (RoidNet standard).
class AppConfig {
  AppConfig._();

  static const String appNameEn = 'Islamic Quiz';
  static const String appNameAr = 'أسئلة دينية';

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const String packageName = 'com.roidnet.islamicquiz';
  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');
  static const bool isReligiousApp = true;
  static const String feedbackCollection = 'feedback';

  /// Monetization: free tier + Pro (RevenueCat) + AdMob.
  ///
  /// Free is 35% of every category (rounded down), capped at 100
  /// questions per category, chosen by deterministic interleaving over
  /// the whole category so the free set represents it (see FreeTierGate).
  /// A rewarded ad unlocks 10 more questions in one category, stackable
  /// up to the category size. Fail-closed: with no RevenueCat key, a
  /// configure failure or no network, paid content stays locked and the
  /// free tier stays open; a cached Pro entitlement still unlocks
  /// everything.
  static const double freeFractionPerCategory = 0.35;
  static const int freeCapPerCategory = 100;
  static const int rewardedUnlockCount = 10;
  static bool get adsEnabled => AdConfig.isConfigured;
  static const bool iapEnabled = true;

  // The owner's published privacy/terms pages. The paywall and the store
  // listings must point at these exact URLs.
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
  /// The owner's Syrian WhatsApp number (owner rule 2026-12-15): the
  /// ONLY in-app contact number, and it is never displayed as text in
  /// the UI, screenshots or store assets -- only a WhatsApp button
  /// that opens a chat to it. No second number anywhere in the app.
  static const String whatsappNumber = '+963933025098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أتواصل معكم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }

  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/ads/rewarded_ad.dart';
import 'package:islamicquiz/core/billing/billing.dart';
import 'package:islamicquiz/core/billing/store.dart';
import 'package:islamicquiz/core/config/app_config.dart';
import 'package:islamicquiz/core/monetization/free_tier.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/paywall/locked_sheet.dart';
import 'package:islamicquiz/features/paywall/paywall_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'billing_test.dart' show FakeStore;

/// A store that is configured but cannot reach the network. This is the
/// offline case the launch gate has to survive: the key is there, so the
/// app believes in a store, and every product load fails.
class OfflineStore extends FakeStore {
  OfflineStore() : super(hasKey: true);

  @override
  Future<StoreOfferings?> loadOfferings() async =>
      throw StateError('offline');
}

/// The paywall and the locked sheet: honest when the store is not
/// configured, counts visible, rewarded entry present, links and the
/// published phone on the page, and the paywall shown once after
/// onboarding and never to a subscriber.
void main() {
  testWidgets('unconfigured store: paywall says so, shows links and phone', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storeGatewayProvider.overrideWithValue(FakeStore(hasKey: false)),
        ],
        child: MaterialApp(home: PaywallPage(s: S('ar'))),
      ),
    );
    await t.pumpAndSettle();
    final s = S('ar');
    expect(find.text(s.t('paywall_unavailable')), findsOneWidget);
    expect(find.text(s.t('pro_benefit_ads')), findsOneWidget);
    expect(find.byKey(const Key('paywall_close')), findsOneWidget);
    expect(find.byKey(const Key('paywall_restore')), findsOneWidget);
    expect(find.text(s.t('paywall_privacy')), findsOneWidget);
    expect(find.text(s.t('paywall_terms')), findsOneWidget);
    // WhatsApp button only: no phone number is ever shown as text.
    expect(find.byKey(const Key('paywall_whatsapp')), findsOneWidget);
    expect(find.textContaining('963'), findsNothing);
    expect(find.textContaining('90551'), findsNothing);
    expect(AppConfig.privacyPolicyUrl, contains('roidnet.com/links/app-privacy.html'));
    expect(AppConfig.termsOfUseUrl, contains('roidnet.com/links/app-terms.html'));
    expect(AppConfig.whatsappNumber, startsWith('+963'));
  });

  testWidgets('locked sheet shows counts and both unlock entries', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storeGatewayProvider.overrideWithValue(FakeStore(hasKey: false)),
          rewardedAdRunnerProvider.overrideWithValue(() async => false),
        ],
        child: MaterialApp(
          home: Scaffold(body: LockedSheet(s: S('ar'), cat: 'anbiya')),
        ),
      ),
    );
    await t.pumpAndSettle();
    final s = S('ar');
    // anbiya: 33 free of 95, 62 locked.
    expect(
      find.textContaining(
        s
            .t('free_locked_counts')
            .replaceAll('{free}', s.digits(33))
            .replaceAll('{locked}', s.digits(62)),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('locked_rewarded')), findsOneWidget);
    expect(find.byKey(const Key('locked_pro')), findsOneWidget);
    // A rewarded ad that earns nothing unlocks nothing.
    await t.tap(find.byKey(const Key('locked_rewarded')));
    await t.pumpAndSettle();
    expect(find.text(s.t('rewarded_unavailable')), findsOneWidget);
  });

  testWidgets('earned rewarded ad unlocks 10 in the category', (t) async {
    SharedPreferences.setMockInitialValues({});
    late ProviderContainer container;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storeGatewayProvider.overrideWithValue(FakeStore(hasKey: false)),
          rewardedAdRunnerProvider.overrideWithValue(() async => true),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return MaterialApp(
              home: Scaffold(body: LockedSheet(s: S('ar'), cat: 'aqida')),
            );
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(container.read(gateProvider).unlockedCount('aqida'), 11);
    await t.tap(find.byKey(const Key('locked_rewarded')));
    await t.pumpAndSettle();
    expect(container.read(gateProvider).unlockedCount('aqida'), 21);
  });

  testWidgets('paywall once after onboarding, then not again', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    final s = S('ar');
    // Onboarding notice first; no paywall during it.
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(PaywallPage), findsNothing);
    await t.tap(find.byKey(const Key('arabic_notice_dismiss')));
    // The gate waits up to 1.5s for the entitlement check before it decides,
    // so a subscriber is never ambushed; a build with a key always spends
    // that wait when the store cannot answer.
    await t.pump(const Duration(seconds: 2));
    // The page keeps its spinner for at most 1.5s while the entitlement
    // settles, then settles into plans or the unavailable line.
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.byType(PaywallPage), findsOneWidget);
    // Closing the first paywall immediately shows the discount offer
    // (owner rule 2026-12-15); closing that goes home.
    await t.tap(find.byKey(const Key('paywall_close')));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.byType(PaywallPage), findsOneWidget);
    expect(find.text(s.t('discount_title')), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.byType(PaywallPage), findsNothing);
    expect(find.text(s.t('hub_start')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('paywall_seen_after_onboarding'), isTrue);
  });

  testWidgets('a subscriber is never shown the post-onboarding paywall', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'is_premium': true});
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('arabic_notice_dismiss')));
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(find.byType(PaywallPage), findsNothing);
    expect(find.text(S('ar').t('hub_start')), findsOneWidget);
  });

  testWidgets('offline: both purchase screens load nothing and still close '
      'to the hub', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storeGatewayProvider.overrideWithValue(OfflineStore()),
        ],
        child: const App(),
      ),
    );
    await t.pumpAndSettle();
    final s = S('ar');
    await t.tap(find.byKey(const Key('arabic_notice_dismiss')));
    await t.pumpAndSettle();
    // A first launch with no network: the paywall is up, says so honestly
    // instead of inventing a price, and carries a way out.
    expect(find.byType(PaywallPage), findsOneWidget);
    expect(find.text(s.t('paywall_unavailable')), findsOneWidget);
    expect(find.byKey(const Key('paywall_close')), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await t.pumpAndSettle();
    // The discount offer follows, equally empty, equally dismissible.
    expect(find.text(s.t('discount_title')), findsOneWidget);
    expect(find.text(s.t('paywall_unavailable')), findsOneWidget);
    expect(find.byKey(const Key('paywall_close')), findsOneWidget);
    await t.tap(find.byKey(const Key('paywall_close')));
    await t.pumpAndSettle();
    // Which leaves the reader on the hub, not on a dead screen.
    expect(find.byType(PaywallPage), findsNothing);
    expect(find.text(s.t('hub_start')), findsOneWidget);
    expect(find.byKey(const Key('paywall_close')), findsNothing);
  });
}

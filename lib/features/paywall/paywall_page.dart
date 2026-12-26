import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/billing/billing.dart';
import '../../core/billing/store.dart';
import '../../core/config/app_config.dart';
import '../../core/strings.dart';
import '../../core/widgets/islamic_art.dart';

/// The paywall. Shown once after onboarding, from a locked entry point,
/// from the menu and from settings; never to a subscriber (a Pro reader
/// who opens it manually sees the active state instead of prices).
///
/// Prices come only from the store offering. When RevenueCat is not
/// configured or the offering cannot load, the page says purchases are
/// unavailable instead of inventing a price, and the free tier stays
/// open behind it.
class PaywallPage extends ConsumerStatefulWidget {
  const PaywallPage({super.key, required this.s, this.discount = false});

  final S s;

  /// True for the discount offer shown immediately when the first
  /// paywall is closed (owner rule 2026-12-15). Closing the discount
  /// offer goes home; it never loops back to another offer.
  final bool discount;

  @override
  ConsumerState<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends ConsumerState<PaywallPage> {
  /// The entitlement check is allowed a moment to settle before the page
  /// calls the store unavailable. Bounded so a store that never answers
  /// cannot leave a spinner on screen forever.
  bool _settled = false;
  Timer? _settleTimer;

  @override
  void initState() {
    super.initState();
    _settleTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _settled = true);
    });
    // Offerings are fetched once at billing init; if that raced the
    // network, opening the paywall is the moment to try again instead
    // of showing unavailable for the whole session.
    Future.microtask(() {
      final billing = ref.read(billingProvider);
      if (billing.configured &&
          (billing.current?.plans.isEmpty ?? true) &&
          !billing.loading) {
        ref.read(billingProvider.notifier).refreshOfferings();
      }
    });
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    super.dispose();
  }

  S get s => widget.s;

  /// Close behaviour: the first paywall is replaced by the real
  /// discount offer; the discount offer (and a subscriber's page)
  /// simply closes.
  void _close() {
    final navigator = Navigator.of(context);
    if (!widget.discount && !ref.read(billingProvider).pro) {
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaywallPage(s: s, discount: true),
        ),
      );
    } else {
      navigator.maybePop();
    }
  }

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  /// A subscriber must never be left looking at a paywall: if the
  /// entitlement lands while this page is open (it can arrive after the
  /// 1.5s the launch gate waits), leave on the next frame.
  void _leaveIfPro(bool pro) {
    if (!pro || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    _leaveIfPro(billing.pro);
    final plans = widget.discount
        ? (billing.current?.discountPlans ?? const <StorePlan>[])
        : (billing.current?.plans ?? const <StorePlan>[]);
    return PopScope(
      canPop: widget.discount || billing.pro,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.t('pro_title')),
          actions: [
            IconButton(
              key: const Key('paywall_close'),
              icon: const Icon(Icons.close),
              tooltip: s.t('paywall_close'),
              onPressed: _close,
            ),
          ],
        ),
        body: PatternBackground(
          child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 34,
              ),
              child: IntrinsicHeight(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              MosqueArchHeader(
                title: s.t(widget.discount ? 'discount_title' : 'pro_title'),
                subtitle: s.t(widget.discount ? 'discount_sub' : 'pro_sub'),
                height: 168,
              ),
              const SizedBox(height: 16),
              for (final benefit in [
                'pro_benefit_all',
                'pro_benefit_ads',
                'pro_benefit_daily',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 28,
                        color: emerald,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t(benefit),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              if (billing.pro)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_rounded, size: 30),
                    title: Text(s.t('pro_active')),
                  ),
                )
              // Not ready yet is the same experience as loading: the
              // entitlement check is still in flight, so a spinner is the
              // honest thing to show rather than "unavailable".
              else if ((billing.loading || (!billing.ready && !_settled)) &&
                  plans.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(s.t('paywall_loading')),
                    ],
                  ),
                )
              else if (plans.isEmpty)
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: gold),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      s.t('paywall_unavailable'),
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.55,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else
                for (final plan in plans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FilledButton.tonal(
                      key: Key('plan_${plan.kind}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(66),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: billing.loading
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(context);
                              final result = await ref
                                  .read(billingProvider.notifier)
                                  .buy(plan);
                              if (result == BuyResult.success) {
                                navigator.maybePop();
                              } else if (result == BuyResult.confirming) {
                                // Charged, entitlement not landed yet. Never
                                // the failure message: the page dismisses
                                // itself the moment it arrives.
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(s.t('purchase_confirming')),
                                  ),
                                );
                              } else if (result == BuyResult.failed) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(s.t('purchase_failed')),
                                  ),
                                );
                              }
                            },
                      child: Text(
                        '${s.t('plan_${plan.kind}')} · ${s.numerals(plan.priceString)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              const Spacer(),
              const SizedBox(height: 12),
              TextButton(
                key: const Key('paywall_restore'),
                onPressed: billing.loading
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await ref
                            .read(billingProvider.notifier)
                            .restore();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              s.t(ok ? 'restore_done' : 'restore_none'),
                            ),
                          ),
                        );
                      },
                child: Text(
                  s.t('restore_purchases'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Divider(height: 28),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => _open(AppConfig.privacyPolicyUrl),
                    child: Text(s.t('paywall_privacy')),
                  ),
                  TextButton(
                    onPressed: () => _open(AppConfig.termsOfUseUrl),
                    child: Text(s.t('paywall_terms')),
                  ),
                ],
              ),
              ListTile(
                key: const Key('paywall_whatsapp'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_outlined),
                title: Text(s.t('contact_whatsapp')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(AppConfig.getWhatsappUrl(s.code)),
              ),
              ],
                ),
              ),
            ),
            ),
          ),
          ),
        ),
      ),
      ),
    );
  }
}

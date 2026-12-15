import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// The native placement inside the category list, clearly labelled
/// as an ad above Google's own template (which also carries its Ad
/// badge). It collapses to nothing until an ad has actually loaded,
/// so ads off, no consent, no fill or no network leaves no empty
/// box, and Pro removes it like every other placement.
class NativeAdCard extends StatefulWidget {
  const NativeAdCard({super.key, required this.s, this.enabled = true});

  final S s;

  /// False for a Pro reader: nothing is requested or shown.
  final bool enabled;

  @override
  State<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends State<NativeAdCard> {
  NativeAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  Future<void> _load() async {
    if (_requested || !mounted || kIsWeb || !widget.enabled) return;
    _requested = true;
    try {
      final ad = NativeAd(
        adUnitId: AdConfig.nativeUnitId,
        request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: TemplateType.medium,
          mainBackgroundColor: Theme.of(context).colorScheme.surface,
          cornerRadius: 12,
        ),
        listener: NativeAdListener(
          onAdLoaded: (_) {
            debugPrint('${AdsInit.logTag}: native loaded');
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint(
              '${AdsInit.logTag}: native ${error.code} ${error.message}',
            );
            ad.dispose();
          },
        ),
      );
      _ad = ad;
      debugPrint('${AdsInit.logTag}: native requesting');
      await ad.load();
    } catch (e) {
      debugPrint('${AdsInit.logTag}: native load threw $e');
    }
  }

  @override
  void initState() {
    super.initState();
    AdsInit.whenReady().then((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            widget.s.t('ad_label'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(height: 320, child: AdWidget(ad: ad)),
        ),
      ],
    );
  }
}

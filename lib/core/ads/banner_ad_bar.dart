import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ad_config.dart';
import 'ads_init.dart';

/// The app's banner, at the bottom of the main screen.
///
/// It collapses to nothing until an ad has actually loaded, so a build with
/// ads off, no consent, no fill or no network leaves no empty box behind. Only
/// the Banner placement is used.
class BannerAdBar extends StatefulWidget {
  const BannerAdBar({super.key, this.enabled = true});

  /// Every paid plan removes all ads: the home screen passes false for a
  /// Pro reader and the bar takes no space and requests nothing.
  final bool enabled;

  @override
  State<BannerAdBar> createState() => _BannerAdBarState();
}

class _BannerAdBarState extends State<BannerAdBar> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  Future<void> _load() async {
    if (_requested || !mounted || kIsWeb || !widget.enabled) return;
    _requested = true;
    try {
      // A fixed 320x50 banner, not an anchored adaptive one. The adaptive size
      // comes from a platform call made before the request, and a device run that
      // drew no ad also logged nothing at all after ready: exactly what a call
      // that hangs or throws there looks like from the outside. A fixed size has
      // nothing to hang on.
      const chosen = AdSize.banner;
      final ad = BannerAd(
        adUnitId: AdConfig.bannerUnitId,
        size: chosen,
        request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            debugPrint(
              '${AdsInit.logTag}: banner loaded ${_ad?.size.width}x${_ad?.size.height}',
            );
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint(
              '${AdsInit.logTag}: banner ${error.code} ${error.message}',
            );
            ad.dispose();
          },
        ),
      );
      _ad = ad;
      debugPrint(
        '${AdsInit.logTag}: banner requesting ${AdConfig.bannerUnitId}',
      );
      await ad.load();
    } catch (e) {
      debugPrint('${AdsInit.logTag}: banner load threw $e');
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Awaited, not listened for: the device run showed the flag going true
    // while the banner sat at nothing, so the banner waits on a Future.
    AdsInit.whenReady().then((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    // A centred band of the ad's exact height. The slim bottom bar
    // below it owns the safe area, so the banner is fully visible
    // above the bar and never clipped by the screen edge.
    return Container(
      width: double.infinity,
      height: ad.size.height.toDouble(),
      alignment: Alignment.center,
      color: const Color(0xFFFAF7EE),
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}

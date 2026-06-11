import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdManagerAdaptiveSizeNoRecyclePage extends StatefulWidget {
  const AdManagerAdaptiveSizeNoRecyclePage({super.key});

  @override
  State<StatefulWidget> createState() => _AdManagerAdaptiveSizeNoRecyclePageState();
}

class _AdManagerAdaptiveSizeNoRecyclePageState extends State<AdManagerAdaptiveSizeNoRecyclePage> {

  // A list of all the banners created.
  final List<AdManagerBannerAd> _banners = [];
  // Keep track of sizes of the banners (since they can be different sizes).
  final Map<AdManagerBannerAd, AdSize> _bannerSizes = {};
  // Keep track of banners that failed to load
  final Set<AdManagerBannerAd> _failedBanners = {};

  AdManagerBannerAd _createBannerAd(BuildContext context) {
    final String bannerId = Platform.isAndroid
        ? '/21775744923/example/adaptive-banner'
        : '/21775744923/example/adaptive-banner';
        
    final double screenWidth = MediaQuery.of(context).size.width;
    AdSize adSize = AdSize.getCurrentOrientationInlineAdaptiveBannerAdSize(screenWidth.truncate());
    
    final AdManagerBannerAd bannerAd = AdManagerBannerAd(
      adUnitId: bannerId,
      request: const AdManagerAdRequest(),
      sizes: [adSize],
      listener: AdManagerBannerAdListener(
        onAdLoaded: (Ad ad) async {
          AdManagerBannerAd bannerAd = (ad as AdManagerBannerAd);
          _failedBanners.remove(bannerAd);
          final AdSize? platformSize = await bannerAd.getPlatformAdSize();
          // When the banner size is updated, we want to rebuild.
          if (platformSize != null && platformSize != _bannerSizes[bannerAd]) {
            setState(() {
              _bannerSizes[bannerAd] = platformSize;
            });
          } else if (_bannerSizes[bannerAd] == null) {
            setState(() {
              _bannerSizes[bannerAd] = platformSize ?? adSize;
            });
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          _failedBanners.add(ad as AdManagerBannerAd);
          setState(() {}); 
        },
      ),
    );
    bannerAd.load();
    return bannerAd;
  }

  AdManagerBannerAd _getBannerAd(BuildContext context, int bannerPosition) {
    if (bannerPosition < _banners.length) {
      // If we already created a banner for this position, just reuse it.
      return _banners[bannerPosition];
    } else {
      // Otherwise, create a new banner.
      AdManagerBannerAd bannerAd = _createBannerAd(context);
      _banners.add(bannerAd);
      return bannerAd;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('AdManager Adaptive Size, No Recycle')),
      body: ListView.builder(
        // Arbitrary example of 1000 items in the list.
        itemCount: 1000,
        itemBuilder: (BuildContext context, int index) {
          if (index % 3 == 0) {
            // We show a banner every 3 rows (i.e. row index 0, 3, 6, 9, 12, etc will be banner row)
            AdManagerBannerAd bannerAd = _getBannerAd(context, index ~/ 3);
            AdSize? adSize = _bannerSizes[bannerAd];
            if (adSize == null || _failedBanners.contains(bannerAd)) {
              // Null adSize means the banner's content is not fetched yet.
              return SizedBox(height: 50, child: Center(child: Text("banner is loading")));
            } else {
              // Now this banner is loaded with ad content and corresponding ad size.
              return SizedBox(width: adSize.width.toDouble(), height: adSize.height.toDouble(), child: AdWidget(ad: bannerAd));
            }
          } else {
            // Show your regular non-ad content.
            return SizedBox(height: 200, child: ColoredBox(color: Colors.yellow));
          }
        },
      ),
    );
  }
}

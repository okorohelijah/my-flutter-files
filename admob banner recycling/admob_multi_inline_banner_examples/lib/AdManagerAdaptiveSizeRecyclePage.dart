import 'dart:io';

import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdManagerAdaptiveSizeRecyclePage extends StatefulWidget {
  const AdManagerAdaptiveSizeRecyclePage({super.key});

  @override
  State<StatefulWidget> createState() =>
      _AdManagerAdaptiveSizeRecyclePageState();
}

class _AdManagerAdaptiveSizeRecyclePageState
    extends State<AdManagerAdaptiveSizeRecyclePage> {
  // A list of all the banners created.
  final List<AdManagerBannerAd> _banners = [];
  // Keep track of sizes of the banners (since they can be different sizes).
  final Map<AdManagerBannerAd, AdSize> _bannerSizes = {};
  // Keep track of banners that failed to load
  final Set<AdManagerBannerAd> _failedBanners = {};

  // The maximum number of banners we create.
  static const _cacheSize = 10;
  // Keep track of the positions of banners.
  final Map<AdManagerBannerAd, int> _bannerPositions = {};

  AdManagerBannerAd _createBannerAd(BuildContext context) {
    final String bannerId = Platform.isAndroid
        ? '/21775744923/example/adaptive-banner'
        : '/21775744923/example/adaptive-banner';
        
    // Use the actual screen width instead of hardcoded 360
    final double screenWidth = MediaQuery.of(context).size.width;
    AdSize adSize = AdSize.getCurrentOrientationInlineAdaptiveBannerAdSize(screenWidth.truncate());
    
    print("[AdManagerRecycle] _createBannerAd: Creating new AdManager banner instance for width ${screenWidth.truncate()}");
    final AdManagerBannerAd bannerAd = AdManagerBannerAd(
      adUnitId: bannerId,
      request: const AdManagerAdRequest(),
      sizes: [adSize],
      listener: AdManagerBannerAdListener(
        onAdLoaded: (Ad ad) async {
          AdManagerBannerAd bannerAd = (ad as AdManagerBannerAd);
          _failedBanners.remove(bannerAd);
          final AdSize? platformSize = await bannerAd.getPlatformAdSize();
          print('[AdManagerRecycle] onAdLoaded: Banner loaded successfully. platformSize=$platformSize, fallbackSize=$adSize');
          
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
          print('[AdManagerRecycle] onAdFailedToLoad: Banner failed to load. Error: $error');
          _failedBanners.add(ad as AdManagerBannerAd);
          // Trigger rebuild so the UI can reflect the failure if needed, though we show "loading" for null sizes
          setState(() {}); 
        },
      ),
    );
    print("[AdManagerRecycle] _createBannerAd: Calling load() on new bannerAd");
    bannerAd.load();
    return bannerAd;
  }

  AdManagerBannerAd _getRecycledBannerAd(BuildContext context, int bannerPosition) {
    // If we already created a banner for this position, just reuse it.
    AdManagerBannerAd? bannerAd = _banners.firstWhereOrNull(
      (banner) => _bannerPositions[banner] == bannerPosition,
    );
    if (bannerAd != null) {
      if (_failedBanners.contains(bannerAd)) {
        print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Reloading previously failed banner');
        bannerAd.load();
        _failedBanners.remove(bannerAd);
      } else {
        print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Reusing existing banner from cache');
      }
      return bannerAd;
    }

    // If the cache is not full, create a new banner
    if (_banners.length < _cacheSize) {
      print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Cache not full (${_banners.length}/$_cacheSize), creating new banner');
      AdManagerBannerAd bannerAd = _createBannerAd(context);
      _banners.add(bannerAd);
      _bannerPositions[bannerAd] = bannerPosition;
      return bannerAd;
    }

    // Now the cache is full, we should recycle the banner (if possible).
    AdManagerBannerAd banner = _banners[bannerPosition % _cacheSize];
    if (banner.isMounted) {
      // Create a new banner if it's not possible to recycle the banner
      // e.g. show 15 banners on screen, but _cacheSize is only 10.
      print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Cache full, but target banner is still mounted. Creating extra banner');
      return _createBannerAd(context);
    } else {
      // Found a recyclable banner, mark it as being used by current banner position.
      print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Recycling unmounted banner from cache');
      _bannerPositions[banner] = bannerPosition;
      if (_failedBanners.contains(banner)) {
        print('[AdManagerRecycle] _getRecycledBannerAd: Position $bannerPosition -> Reloading recycled banner because it failed previously');
        banner.load();
        _failedBanners.remove(banner);
      }
      return banner;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('AdManager Adaptive Size, Recycle')),
      body: ListView.builder(
        // Arbitrary example of 1000 items in the list.
        itemCount: 1000,
        itemBuilder: (BuildContext context, int index) {
          // We show a banner every 3 rows (i.e. row index 0, 3, 6, 9, 12, etc will be banner row)
          if (index % 3 == 0) {
            int bannerPosition = index ~/ 3;
            AdManagerBannerAd bannerAd = _getRecycledBannerAd(context, bannerPosition);
            final AdSize? adSize = _bannerSizes[bannerAd];
            
            // If the banner is in failed state, we can still show loading since it's being reloaded
            if (adSize == null || _failedBanners.contains(bannerAd)) {
              // Null adSize means the banner's content is not fetched yet.
              return SizedBox(height: 50, child: Center(child: Text("banner is loading")));
            } else {
              // Now this banner is loaded with ad content and corresponding ad size.
              return SizedBox(
                width: adSize.width.toDouble(),
                height: adSize.height.toDouble(),
                child: AdWidget(ad: bannerAd),
              );
            }
          } else {
            // Show your regular non-ad content.
            return SizedBox(
              height: 200,
              child: ColoredBox(color: Colors.yellow),
            );
          }
        },
      ),
    );
  }
}

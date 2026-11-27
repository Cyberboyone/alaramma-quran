import 'package:flutter/foundation.dart';

/// AdMob identifiers for the Alaramma Quran app.
///
/// The native Android banner view is registered in MainActivity under the
/// platform-view name below. The ad unit is kept here so the rest of the app
/// has one place to read it from.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  static const String appId = 'ca-app-pub-9529770421530115~7266470590';
  static const String bannerAdUnitId =
      'ca-app-pub-9529770421530115/5913413364';
  static const String bannerViewType = 'alaramma_banner_ad';

  Future<void> init() async {
    debugPrint('AdsService: AdMob initialized by MainActivity (Android).');
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// AdMob identifiers and the native consent bridge.
///
/// The native Android banner view is registered in MainActivity under the
/// platform-view name below. The ad unit is passed to that view as creation
/// params so there is only one source of truth for the unit ID.
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  static const String appId = 'ca-app-pub-9529770421530115~7266470590';
  static const String bannerAdUnitId =
      'ca-app-pub-9529770421530115/5913413364';
  static const String bannerViewType = 'alaramma_banner_ad';
  static const String _consentChannel = 'alaramma/consent';

  static const MethodChannel _channel = MethodChannel(_consentChannel);

  /// False until UMP completes and reports that ad requests are allowed.
  /// The home screen uses this to avoid reserving space for hidden banners.
  final ValueNotifier<bool> adsAllowed = ValueNotifier<bool>(false);

  Future<void> init() async {
    _channel.setMethodCallHandler(_handleNativeCall);
    await refreshConsent();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'consentChanged') {
      adsAllowed.value = call.arguments == true;
    }
  }

  Future<void> refreshConsent() async {
    try {
      final allowed = await _channel.invokeMethod<bool>('canRequestAds');
      adsAllowed.value = allowed ?? false;
    } catch (e) {
      debugPrint('AdsService: could not read consent state ($e)');
      adsAllowed.value = false;
    }
  }

  /// Lets users change a previous consent decision where UMP requires it.
  Future<void> showPrivacyOptions() async {
    try {
      await _channel.invokeMethod<void>('showPrivacyOptions');
    } catch (e) {
      debugPrint('AdsService: could not open privacy options ($e)');
    }
    await refreshConsent();
  }
}

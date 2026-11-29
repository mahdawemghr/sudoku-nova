import 'dart:io';

import 'package:flutter/foundation.dart';

class AdConstants {
  // Google's official sample rewarded units. Debug builds must use these:
  // tapping your own live ads can get the AdMob account suspended.
  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedIos =
      'ca-app-pub-3940256099942544/1712485313';

  static const String _liveRewardedAndroid =
      'ca-app-pub-5397163982779650/4717709164';
  static const String _liveRewardedIos =
      'ca-app-pub-5397163982779650/2147065345';

  static String get reviveRewardedAdUnitId {
    if (Platform.isIOS) {
      return kReleaseMode ? _liveRewardedIos : _testRewardedIos;
    }
    return kReleaseMode ? _liveRewardedAndroid : _testRewardedAndroid;
  }
}

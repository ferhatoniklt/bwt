import 'dart:math';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();
  static final AdService I = AdService._();

  RewardedAd? _rewarded;
  bool get isRewardedReady => _rewarded != null;

  int _retry = 0;

  void init() {
    MobileAds.instance.initialize();
    loadRewarded();
  }

  void loadRewarded() {
    RewardedAd.load(
      adUnitId: AdIds.rewarded, // TEST: ca-app-pub-3940256099942544/5224354917
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _retry = 0;
          _rewarded = ad;
          _attachCallbacks(ad);
        },
        onAdFailedToLoad: (err) {
          _rewarded = null;
          final delay = Duration(seconds: min(32, 1 << _retry));
          _retry = min(_retry + 1, 5);
          Future.delayed(delay, loadRewarded);
        },
      ),
    );
  }

  Future<bool> showRewarded({required Function(RewardItem) onEarned}) async {
    final ad = _rewarded;
    if (ad == null) {
      loadRewarded();
      return false;
    }
    _rewarded = null; // tek kullanımlık
    await ad.show(onUserEarnedReward: (a, r) => onEarned(r));
    return true;
  }

  void _attachCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewarded(); // her gösterim sonrası yeniden preload
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        loadRewarded();
      },
    );
  }
}

class AdIds {
  // Derleme sırasında --dart-define ile gerçek ID geçmek için:
  static const rewarded = String.fromEnvironment(
    'REWARDED_ID',
    defaultValue: 'ca-app-pub-4870041250013322/9102129624', // TEST
  );
}

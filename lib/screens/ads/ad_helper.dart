// lib/screens/ads/ad_helper.dart
import 'dart:math';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdHelper {
  static String get rewardedAdUnitId => _rewardedId;
static String get bannerAdUnitId   => _bannerId;
  static BannerAd? loadBannerAd(void Function(BannerAd) onLoaded) {
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: _bannerId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => onLoaded(ad as BannerAd),
        onAdFailedToLoad: (ad, err) {
          // ignore: avoid_print
          print('BANNER LOAD FAIL: ${err.code} - ${err.message}');
          ad.dispose();
        },
      ),
    );
    ad.load();
    return ad;
  }

  static RewardedAd? _rewarded;
  static int _retry = 0;

  static bool get isRewardedReady => _rewarded != null;

  // 🔥 EKLENECEK: uygulama başında preload
  static void warmup() {
    loadRewardedAd((_) {}, onAdFailed: () {});
  }

  static void loadRewardedAd(
    void Function(RewardedAd ad) onAdLoaded, {
    void Function()? onAdFailed,
  }) {
    if (_rewarded != null) {
      onAdLoaded(_rewarded!);
      return;
    }

    RewardedAd.load(
      adUnitId: _rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _retry = 0;
          _rewarded = ad;

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _rewarded = null;
              loadRewardedAd((_) {}, onAdFailed: onAdFailed); // otomatik preload
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              // ignore: avoid_print
              print('REWARDED SHOW FAIL: ${error.code} - ${error.message}');
              ad.dispose();
              _rewarded = null;
              loadRewardedAd((_) {}, onAdFailed: onAdFailed);
            },
          );

          onAdLoaded(ad);
        },
        onAdFailedToLoad: (err) {
          _rewarded = null;
          onAdFailed?.call();
          // ignore: avoid_print
          print('REWARDED LOAD FAIL: ${err.code} - ${err.message}');
          final delay = Duration(seconds: min(32, 1 << _retry)); // 1,2,4,8,16,32
          _retry = min(_retry + 1, 5);
          Future.delayed(delay, () => loadRewardedAd((_) {}, onAdFailed: onAdFailed));
        },
      ),
    );
  }

  static Future<bool> showRewarded({
    required Function(RewardItem reward) onEarned,
  }) async {
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    await ad.show(onUserEarnedReward: (a, r) => onEarned(r));
    return true;
  }

  // ÜNİTE ID’LERİN
  static const _bannerId   = String.fromEnvironment(
    'BANNER_ID',
    defaultValue: 'ca-app-pub-4870041250013322/3252156700',
  );
  static const _rewardedId = String.fromEnvironment(
    'REWARDED_ID',
    defaultValue: 'ca-app-pub-4870041250013322/9102129624',
  );

}

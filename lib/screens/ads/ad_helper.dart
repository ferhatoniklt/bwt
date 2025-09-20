// lib/screens/ads/ad_helper.dart
import 'dart:async';
import 'dart:math';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdHelper {
  AdHelper._();

  // =============== AD UNIT IDS ===============
  // DİKKAT: Bunlar UNIT ID ("/" içerir). APP ID ("~") yalnızca AndroidManifest.xml'de kullanılır!
  static const String _bannerUnitId       = 'ca-app-pub-4870041250013322/3252156700';
  static const String _interstitialUnitId = 'ca-app-pub-4870041250013322/4259254028';
  static const String _rewardedUnitId     = 'ca-app-pub-4870041250013322/2563028970';
  static const String _appOpenUnitId      = 'ca-app-pub-4870041250013322/5652226742';

  // ----- Eski çağrılarla uyumlu public getter isimleri -----
  static String get bannerAdUnitId   => _bannerUnitId;
  static String get rewardedAdUnitId => _rewardedUnitId;

  // =============== BANNER ===============
  static BannerAd? loadBannerAd(void Function(BannerAd ad) onLoaded) {
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: _bannerUnitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => onLoaded(ad as BannerAd),
        onAdFailedToLoad: (ad, err) {
          // Logla ve sessizce geç
          // ignore: avoid_print
          print('BANNER LOAD FAIL: ${err.code} - ${err.message}');
          ad.dispose();
        },
      ),
    )..load();
    return ad;
  }

  // =============== INTERSTITIAL (Geçiş) ===============
  static InterstitialAd? _interstitial;
  static int _isRetry = 0;

  static bool get isInterstitialReady => _interstitial != null;

  static void _loadInterstitial({void Function(LoadAdError err)? onFailed}) {
    if (_interstitial != null) return;
    InterstitialAd.load(
      adUnitId: _interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isRetry = 0;
          _interstitial = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitial = null;
              Future.delayed(const Duration(seconds: 2), _loadInterstitial);
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              // ignore: avoid_print
              print('INTERSTITIAL SHOW FAIL: ${error.code} - ${error.message}');
              ad.dispose();
              _interstitial = null;
              Future.delayed(const Duration(seconds: 4), _loadInterstitial);
            },
          );
        },
        onAdFailedToLoad: (err) {
          // ignore: avoid_print
          print('INTERSTITIAL LOAD FAIL: ${err.code} - ${err.message}');
          onFailed?.call(err);
          _interstitial = null;
          final delay = Duration(seconds: min(32, 1 << _isRetry)); // 1,2,4,8,16,32
          _isRetry = min(_isRetry + 1, 5);
          Future.delayed(delay, _loadInterstitial);
        },
      ),
    );
  }

  static Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) return false;
    _interstitial = null;
    await ad.show();
    Future.delayed(const Duration(seconds: 2), _loadInterstitial);
    return true;
  }

  // =============== REWARDED (Ödüllü) ===============
  static RewardedAd? _rewarded;
  static int _rwRetry = 0;

  /// UI butonunu aç/kapa etmek için
  static void Function(bool ready)? onReadyChanged;
  static bool get isRewardedReady => _rewarded != null;
  static void _notifyReady() => onReadyChanged?.call(isRewardedReady);

  // UYUMLU: Eski kodun çağırdığı imza
  static void loadRewardedAd(
    void Function(RewardedAd ad) onAdLoaded, {
    void Function(LoadAdError err)? onAdFailed,
  }) {
    if (_rewarded != null) {
      onAdLoaded(_rewarded!);
      return;
    }
    RewardedAd.load(
      adUnitId: _rewardedUnitId,
      request: const AdRequest(), // EEA için istersen: AdRequest(nonPersonalizedAds: true)
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rwRetry = 0;
          _rewarded = ad;
          _notifyReady();
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (_) {
              _rewarded = null;
              _notifyReady();
            },
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              Future.delayed(const Duration(seconds: 2),
                  () => loadRewardedAd((_) {}, onAdFailed: onAdFailed));
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              // ignore: avoid_print
              print('REWARDED SHOW FAIL: ${error.code} - ${error.message}');
              ad.dispose();
              Future.delayed(const Duration(seconds: 4),
                  () => loadRewardedAd((_) {}, onAdFailed: onAdFailed));
            },
          );
          onAdLoaded(ad);
        },
        onAdFailedToLoad: (err) {
          _rewarded = null;
          _notifyReady();
          // ignore: avoid_print
          print('REWARDED LOAD FAIL: ${err.code} - ${err.message}');
          onAdFailed?.call(err);
          final delay = Duration(seconds: min(32, 1 << _rwRetry)); // 1,2,4,8,16,32
          _rwRetry = min(_rwRetry + 1, 5);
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
    _notifyReady();
    await ad.show(onUserEarnedReward: (a, r) => onEarned(r));
    Future.delayed(const Duration(seconds: 2), () => loadRewardedAd((_) {}));
    return true;
  }

  /// Reklam yoksa akışa devam et
  static Future<void> showRewardedOrProceed({
    required FutureOr<void> Function() onProceed,
    required void Function(RewardItem reward) onEarned,
  }) async {
    final ok = await showRewarded(onEarned: onEarned);
    if (!ok) await onProceed();
  }

  // =============== WARMUP (uygulama açılışında) ===============
  /// Eski kodlar `AdHelper.warmup()` çağırıyor; burada ikisini de hazırlarız.
  static Timer? _warmupTimer;
  static void warmup({Duration delay = const Duration(seconds: 3)}) {
    _warmupTimer?.cancel();
    _warmupTimer = Timer(delay, () {
      _loadInterstitial();
      loadRewardedAd((_) {});
      AppOpenAdManager.instance.load(); // AppOpen preload
    });
  }
}

// ================= APP OPEN AD =================
// SDK sürümü farklılıklarına takılmamak için orientation parametresi kullanmıyoruz.
class AppOpenAdManager {
  AppOpenAdManager._();
  static final AppOpenAdManager instance = AppOpenAdManager._();

  AppOpenAd? _ad;
  bool _showing = false;
  DateTime? _loadedAt;

  bool get isAvailable => _ad != null;

  void load() {
    if (_ad != null) return;
    AppOpenAd.load(
      adUnitId: AdHelper._appOpenUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _loadedAt = DateTime.now();
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _ad = null;
              Future.delayed(const Duration(seconds: 2), load);
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              // ignore: avoid_print
              print('APPOPEN SHOW FAIL: ${error.code} - ${error.message}');
              ad.dispose();
              _ad = null;
              Future.delayed(const Duration(seconds: 4), load);
            },
          );
        },
        onAdFailedToLoad: (err) {
          // ignore: avoid_print
          print('APPOPEN LOAD FAIL: ${err.code} - ${err.message}');
          _ad = null;
          Future.delayed(const Duration(seconds: 10), load);
        },
      ),
      // orientation paramını geçmiyoruz -> eski/yeni sürümlerde uyumlu
    );
  }

  void showIfAvailable() {
    if (_showing) return;
    final ad = _ad;
    if (ad == null) {
      load();
      return;
    }
    if (_loadedAt != null &&
        DateTime.now().difference(_loadedAt!) > const Duration(hours: 4)) {
      ad.dispose();
      _ad = null;
      load();
      return;
    }
    _showing = true;
    ad.show().whenComplete(() => _showing = false);
    _ad = null;
  }
}

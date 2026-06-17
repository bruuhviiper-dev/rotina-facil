import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Implementação mobile (Android/iOS) do serviço de anúncios (AdMob).
///
/// Usa IDs de teste. Para produção, troque pelos IDs reais.
class AdService {
  AdService._();
  static final AdService instance = AdService._();

  // ----- IDs de teste oficiais do Google AdMob -----
  static const String _bannerTestAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _interstitialTestAndroid =
      'ca-app-pub-3940256099942544/1033173712';

  // iOS (caso o app seja portado futuramente).
  static const String _bannerTestIOS =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _interstitialTestIOS =
      'ca-app-pub-3940256099942544/4411468910';

  bool _initialized = false;

  /// Controla se os anúncios devem aparecer (false se comprou "no_ads").
  bool adsEnabled = true;

  InterstitialAd? _interstitialAd;
  bool _interstitialShownThisSession = false;

  String get bannerAdUnitId =>
      Platform.isIOS ? _bannerTestIOS : _bannerTestAndroid;

  String get interstitialAdUnitId =>
      Platform.isIOS ? _interstitialTestIOS : _interstitialTestAndroid;

  Future<void> initialize() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
  }

  /// Cria e carrega um novo BannerAd. O chamador é responsável por dispor.
  BannerAd createBannerAd({void Function()? onLoaded}) {
    final ad = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onLoaded?.call(),
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner falhou: $error');
          ad.dispose();
        },
      ),
    );
    ad.load();
    return ad;
  }

  /// Pré-carrega o interstitial em memória.
  void loadInterstitial() {
    if (!adsEnabled) return;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial falhou: $error');
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Mostra o interstitial no máximo 1x por sessão de abertura, somente se free.
  void maybeShowInterstitial() {
    if (!adsEnabled) return;
    if (_interstitialShownThisSession) return;
    final ad = _interstitialAd;
    if (ad == null) return;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _interstitialAd = null;
      },
    );

    ad.show();
    _interstitialShownThisSession = true;
  }

  /// Desativa todos os anúncios (chamado após compra "no_ads").
  void disableAds() {
    adsEnabled = false;
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}

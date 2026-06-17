/// Stub web do AdService. Não há anúncios na web (modo preview/teste).
///
/// Mantém a mesma API pública da implementação mobile para que o restante
/// do app não precise saber em qual plataforma está rodando.
class AdService {
  AdService._();
  static final AdService instance = AdService._();

  /// Na web os anúncios ficam sempre desativados.
  bool adsEnabled = false;

  Future<void> initialize() async {}

  void loadInterstitial() {}

  void maybeShowInterstitial() {}

  void disableAds() {
    adsEnabled = false;
  }
}

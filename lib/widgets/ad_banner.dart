// Facade do banner de anúncio.
//
// Em mobile renderiza o BannerAd real; na web renderiza nada.
export 'ad_banner_io.dart' if (dart.library.html) 'ad_banner_web.dart';

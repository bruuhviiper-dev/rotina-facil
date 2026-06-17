// Facade do AdService.
//
// Em mobile usa a implementação real (AdMob via google_mobile_ads).
// Na web usa um stub sem anúncios — isso evita compilar o google_mobile_ads
// (que depende de dart:io) ao rodar em modo preview no navegador.
export 'ad_service_io.dart' if (dart.library.html) 'ad_service_web.dart';

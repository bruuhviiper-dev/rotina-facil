import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_themes.dart';
import 'data/seed_data.dart';
import 'models/habit_completion.dart';
import 'providers/habit_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/splash_screen.dart';
import 'services/ad_service.dart';
import 'services/notification_service.dart';
import 'services/purchase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Formatação de datas em pt-BR.
  await initializeDateFormatting('pt_BR', null);

  // Serviços base.
  await NotificationService.instance.initialize();
  await PurchaseService.instance.initialize();
  await AdService.instance.initialize();

  // Aplica estado de compra aos anúncios.
  if (PurchaseService.instance.hasNoAds) {
    AdService.instance.disableAds();
  } else {
    AdService.instance.loadInterstitial();
  }

  // Se comprar "no_ads" durante a sessão, desliga os ads na hora.
  PurchaseService.instance.onNoAdsUnlocked =
      () => AdService.instance.disableAds();

  // Providers.
  final settings = SettingsProvider();
  await settings.load();

  // Dados de demonstração apenas no preview web (em dispositivo real começa vazio).
  if (kIsWeb) {
    await DemoSeed.ensure();
  }

  final habits = HabitProvider();
  await habits.load();

  // Notificações agendadas (lembrete geral + motivacional). Ignorado na web.
  if (!kIsWeb) {
    await NotificationService.instance.requestPermissions();
    await settings.applyScheduledNotifications();
    await habits.rescheduleNotifications();
  }

  runApp(RotinaCertaApp(settings: settings, habits: habits));
}

class RotinaCertaApp extends StatefulWidget {
  final SettingsProvider settings;
  final HabitProvider habits;

  const RotinaCertaApp({
    super.key,
    required this.settings,
    required this.habits,
  });

  @override
  State<RotinaCertaApp> createState() => _RotinaCertaAppState();
}

class _RotinaCertaAppState extends State<RotinaCertaApp>
    with WidgetsBindingObserver {
  static const _kLastInterstitial = 'last_interstitial_date';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Interstitial na primeira abertura do dia (apenas free).
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowInterstitial());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _maybeShowInterstitial() async {
    if (!AdService.instance.adsEnabled) return;
    final prefs = await SharedPreferences.getInstance();
    final todayKey = HabitCompletion.keyFor(DateTime.now());
    final last = prefs.getString(_kLastInterstitial);
    if (last == todayKey) return; // já mostrou hoje

    // Pequeno atraso para o anúncio carregar.
    await Future.delayed(const Duration(seconds: 1));
    AdService.instance.maybeShowInterstitial();
    await prefs.setString(_kLastInterstitial, todayKey);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.settings),
        ChangeNotifierProvider.value(value: widget.habits),
        ChangeNotifierProvider.value(value: PurchaseService.instance),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          final theme = settings.currentTheme;
          return MaterialApp(
            title: 'RotinaCerta',
            debugShowCheckedModeBanner: false,
            theme: AppThemes.lightTheme(theme.seed),
            darkTheme: AppThemes.darkTheme(theme.seed),
            themeMode: settings.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

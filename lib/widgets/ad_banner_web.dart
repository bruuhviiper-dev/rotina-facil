import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/purchase_service.dart';

/// Banner de DEMONSTRAÇÃO (somente no preview web).
///
/// No app real (Android) este lugar é ocupado pelo BannerAd do AdMob.
/// Aqui mostramos exemplos de criativos para visualizar como ficaria o
/// posicionamento e o tamanho (formato padrão 320x50). Some se o usuário
/// comprou "Remover anúncios".
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  static const _samples = [
    _SampleAd(Icons.sports_esports_rounded, 'Jogo Aventura',
        'Baixe grátis e divirta-se!', 'INSTALAR', Color(0xFF6C63FF)),
    _SampleAd(Icons.shopping_bag_rounded, 'SuperLoja',
        'Ofertas de até 70% hoje', 'VER', Color(0xFFF4845F)),
    _SampleAd(Icons.menu_book_rounded, 'CursosPro',
        'Aprenda programação online', 'ABRIR', Color(0xFF0EA5E9)),
    _SampleAd(Icons.lunch_dining_rounded, 'FoodExpress',
        'Peça em 2 toques. Frete grátis!', 'PEDIR', Color(0xFF22C55E)),
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Alterna o criativo de exemplo a cada 6s para visualizar variações.
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) setState(() => _index = (_index + 1) % _samples.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasNoAds = context.watch<PurchaseService>().hasNoAds;
    if (hasNoAds) return const SizedBox.shrink();

    final ad = _samples[_index];
    final theme = Theme.of(context);

    return Container(
      height: 56,
      width: double.infinity,
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        children: [
          // Selo "Ad" como nos banners reais.
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFFFFC107),
              borderRadius: BorderRadius.circular(3),
            ),
            child: const Text('Ad',
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.black)),
          ),
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ad.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(ad.icon, color: ad.color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ad.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(ad.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: ad.color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(ad.cta,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _SampleAd {
  final IconData icon;
  final String title;
  final String subtitle;
  final String cta;
  final Color color;
  const _SampleAd(
      this.icon, this.title, this.subtitle, this.cta, this.color);
}

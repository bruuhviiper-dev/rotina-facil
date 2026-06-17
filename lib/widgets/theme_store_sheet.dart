import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_themes.dart';
import '../providers/settings_provider.dart';
import '../services/purchase_service.dart';

/// Loja de Temas: pré-visualização de cada tema, aplicação e compra do pack
/// premium (produto não-consumível "premium_themes").
class ThemeStoreSheet extends StatelessWidget {
  const ThemeStoreSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ThemeStoreSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final purchases = context.watch<PurchaseService>();
    final hasPremium = purchases.hasPremiumThemes;
    final price =
        purchases.productById(ProductIds.premiumThemes)?.price ?? 'R\$ 4,90';

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Stack(
          children: [
            ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(Icons.palette_rounded,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Text('Loja de Temas',
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  hasPremium
                      ? 'Todos os temas estão desbloqueados. Toque para aplicar.'
                      : 'Temas Padrão são grátis. Desbloqueie o pack premium '
                          'com uma única compra (sem assinatura).',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
                const SizedBox(height: 20),

                // Grátis
                _sectionLabel(theme, 'Grátis'),
                ...AppThemes.all.where((t) => !t.premium).map((t) =>
                    _ThemeTile(
                      option: t,
                      locked: false,
                      selected: settings.themeId == t.id,
                      onApply: () => settings.setThemeId(t.id),
                      onUnlock: null,
                    )),
                const SizedBox(height: 16),

                // Premium
                _sectionLabel(theme,
                    hasPremium ? 'Premium (desbloqueado)' : 'Premium'),
                ...AppThemes.premiumThemes.map((t) => _ThemeTile(
                      option: t,
                      locked: !hasPremium,
                      selected: settings.themeId == t.id,
                      onApply: () => settings.setThemeId(t.id),
                      onUnlock: () => _buy(context),
                    )),

                const SizedBox(height: 20),
                if (!hasPremium) ...[
                  FilledButton.icon(
                    onPressed: purchases.isProcessing
                        ? null
                        : () => _buy(context),
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    icon: const Icon(Icons.lock_open_rounded),
                    label: Text('Desbloquear todos os temas — $price'),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: purchases.isProcessing
                          ? null
                          : () => _restore(context),
                      child: const Text('Restaurar compras'),
                    ),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_rounded,
                            color: Color(0xFF22C55E)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Pack premium ativo. Obrigado!',
                              style: theme.textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            // Loading durante a compra.
            if (purchases.isProcessing)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _sectionLabel(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      );

  Future<void> _buy(BuildContext context) async {
    final purchases = context.read<PurchaseService>();
    if (!purchases.isAvailable) {
      _snack(context,
          'Loja indisponível (no preview web não há compras reais).');
      return;
    }
    final result = await purchases.buy(ProductIds.premiumThemes);
    if (!context.mounted) return;
    if (result == PurchaseResult.unavailable) {
      _snack(context, 'Produto indisponível.');
    } else if (result == PurchaseResult.error) {
      _snack(context, 'Não foi possível iniciar a compra.');
    }
  }

  Future<void> _restore(BuildContext context) async {
    await context.read<PurchaseService>().restorePurchases();
    if (context.mounted) _snack(context, 'Compras restauradas (se houver).');
  }

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// Item da loja: miniatura de pré-visualização + nome + ação.
class _ThemeTile extends StatelessWidget {
  final AppThemeOption option;
  final bool locked;
  final bool selected;
  final VoidCallback onApply;
  final VoidCallback? onUnlock;

  const _ThemeTile({
    required this.option,
    required this.locked,
    required this.selected,
    required this.onApply,
    required this.onUnlock,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLight = option.id == AppThemes.defaultLightId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: selected
            ? Border.all(color: option.seed, width: 2)
            : Border.all(color: Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          _ThemePreview(seed: option.seed, light: isLight),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  locked
                      ? 'Premium · bloqueado'
                      : selected
                          ? 'Em uso'
                          : (option.premium ? 'Premium' : 'Grátis'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: locked
                        ? const Color(0xFFF59E0B)
                        : selected
                            ? option.seed
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (locked)
            OutlinedButton.icon(
              onPressed: onUnlock,
              icon: const Icon(Icons.lock_rounded, size: 16),
              label: const Text('Desbloquear'),
            )
          else if (selected)
            Icon(Icons.check_circle_rounded, color: option.seed)
          else
            FilledButton.tonal(
              onPressed: onApply,
              child: const Text('Aplicar'),
            ),
        ],
      ),
    );
  }
}

/// Miniatura que simula a aparência do app com o tema.
class _ThemePreview extends StatelessWidget {
  final Color seed;
  final bool light;
  const _ThemePreview({required this.seed, required this.light});

  @override
  Widget build(BuildContext context) {
    final bg = light ? const Color(0xFFF7F7F7) : const Color(0xFF0F0F0F);
    final surface = light ? Colors.white : const Color(0xFF1A1A1A);
    final line = (light ? Colors.black : Colors.white).withValues(alpha: 0.15);

    return Container(
      width: 56,
      height: 56,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "Anel de progresso"
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: seed, width: 3),
            ),
          ),
          const SizedBox(height: 6),
          // "Card de hábito"
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(5),
                border: Border(left: BorderSide(color: seed, width: 3)),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 4),
              child: Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: seed, shape: BoxShape.circle),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

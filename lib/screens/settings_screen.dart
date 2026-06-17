import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_themes.dart';
import '../providers/settings_provider.dart';
import '../services/purchase_service.dart';
import '../widgets/theme_store_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _version = '';

  // Substitua pelo applicationId real ao publicar.
  static const String _packageName = 'com.rotinacerta.app';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = '${info.version}+${info.buildNumber}');
    } catch (_) {
      if (mounted) setState(() => _version = '1.0.0');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final purchases = context.watch<PurchaseService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              _sectionLabel(theme, 'Perfil'),
              _card(theme, [
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Seu nome'),
                  subtitle: Text(settings.userName.isEmpty
                      ? 'Toque para definir'
                      : settings.userName),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editName(context, settings),
                ),
              ]),
              const SizedBox(height: 16),

              _sectionLabel(theme, 'Lembretes'),
              _card(theme, [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Lembrete geral do dia'),
                  subtitle: Text(settings.generalReminderEnabled
                      ? 'Às ${_fmt(settings.generalReminderMinutes)}'
                      : 'Desativado'),
                  value: settings.generalReminderEnabled,
                  onChanged: settings.setGeneralReminderEnabled,
                ),
                if (settings.generalReminderEnabled)
                  ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: const Text('Horário do lembrete'),
                    trailing: Text(_fmt(settings.generalReminderMinutes)),
                    onTap: () => _pickReminderTime(context, settings),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Frase motivacional (8h)'),
                  value: settings.motivationalEnabled,
                  onChanged: settings.setMotivationalEnabled,
                ),
              ]),
              const SizedBox(height: 16),

              _sectionLabel(theme, 'Aparência'),
              _card(theme, [
                ListTile(
                  leading: const Icon(Icons.brightness_6_outlined),
                  title: const Text('Tema'),
                  trailing: DropdownButton<ThemeMode>(
                    value: settings.themeMode,
                    underline: const SizedBox.shrink(),
                    onChanged: (m) {
                      if (m != null) settings.setThemeMode(m);
                    },
                    items: const [
                      DropdownMenuItem(
                          value: ThemeMode.light, child: Text('Claro')),
                      DropdownMenuItem(
                          value: ThemeMode.dark, child: Text('Escuro')),
                      DropdownMenuItem(
                          value: ThemeMode.system, child: Text('Sistema')),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: _ThemePalette(
                    settings: settings,
                    hasPremium: purchases.hasPremiumThemes,
                    onLockedTap: () => ThemeStoreSheet.show(context),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.palette_rounded),
                  title: const Text('Loja de temas'),
                  subtitle: Text(purchases.hasPremiumThemes
                      ? 'Pack premium ativo'
                      : 'Pré-visualize e desbloqueie temas premium'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => ThemeStoreSheet.show(context),
                ),
              ]),
              const SizedBox(height: 16),

              _sectionLabel(theme, 'Compras'),
              _card(theme, [
                if (!purchases.hasNoAds)
                  ListTile(
                    leading: Icon(Icons.block_rounded,
                        color: theme.colorScheme.primary),
                    title: const Text('Remover anúncios'),
                    subtitle: Text(
                        purchases.productById(ProductIds.noAds)?.price ??
                            'R\$ 9,90'),
                    trailing: FilledButton(
                      onPressed: () => _buy(context, ProductIds.noAds),
                      child: const Text('Comprar'),
                    ),
                  )
                else
                  const ListTile(
                    leading: Icon(Icons.verified_rounded,
                        color: Color(0xFF22C55E)),
                    title: Text('Sem anúncios'),
                    subtitle: Text('Obrigado pelo apoio!'),
                  ),
                if (!purchases.hasPremiumThemes)
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Temas Premium'),
                    subtitle: Text(purchases
                            .productById(ProductIds.premiumThemes)
                            ?.price ??
                        'R\$ 4,90'),
                    trailing: FilledButton.tonal(
                      onPressed: () =>
                          _buy(context, ProductIds.premiumThemes),
                      child: const Text('Comprar'),
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restaurar compras'),
                  onTap: () => _restore(context),
                ),
              ]),
              const SizedBox(height: 16),

              _sectionLabel(theme, 'Sobre'),
              _card(theme, [
                ListTile(
                  leading: const Icon(Icons.star_outline_rounded),
                  title: const Text('Avalie o app'),
                  onTap: _openStore,
                ),
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: const Text('Compartilhar com amigos'),
                  onTap: _share,
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Versão'),
                  trailing: Text(_version),
                ),
              ]),
            ],
          ),

          // Loading overlay durante processamento de compra.
          if (purchases.isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.5),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  // ---------------- Helpers ----------------

  Widget _sectionLabel(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
        child: Text(
          text.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      );

  Widget _card(ThemeData theme, List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: children),
      );

  static String _fmt(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _editName(
      BuildContext context, SettingsProvider settings) async {
    final controller = TextEditingController(text: settings.userName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Seu nome'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Como devemos te chamar?'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Salvar')),
        ],
      ),
    );
    if (result != null) await settings.setUserName(result);
  }

  Future<void> _pickReminderTime(
      BuildContext context, SettingsProvider settings) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.generalReminderMinutes ~/ 60,
        minute: settings.generalReminderMinutes % 60,
      ),
    );
    if (picked != null) {
      await settings.setGeneralReminderMinutes(picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _buy(BuildContext context, String productId) async {
    final purchases = context.read<PurchaseService>();
    if (!purchases.isAvailable) {
      _snack(context, 'Loja indisponível no momento.');
      return;
    }
    final result = await purchases.buy(productId);
    if (!context.mounted) return;
    if (result == PurchaseResult.unavailable) {
      _snack(context, 'Produto indisponível.');
    } else if (result == PurchaseResult.error) {
      _snack(context, 'Não foi possível iniciar a compra.');
    }
    // Sucesso/cancelamento são tratados via stream no PurchaseService.
  }

  Future<void> _restore(BuildContext context) async {
    final purchases = context.read<PurchaseService>();
    await purchases.restorePurchases();
    if (context.mounted) {
      _snack(context, 'Compras restauradas (se houver).');
    }
  }

  void _snack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openStore() async {
    final uri = Uri.parse(
        'https://play.google.com/store/apps/details?id=$_packageName');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _share() async {
    await Share.share(
      'Estou usando o RotinaCerta para organizar minha rotina diária! '
      'Baixe grátis: https://play.google.com/store/apps/details?id=$_packageName',
    );
  }
}

/// Paleta de temas de cor. Os premium ficam bloqueados se não comprou o pack.
class _ThemePalette extends StatelessWidget {
  final SettingsProvider settings;
  final bool hasPremium;
  final VoidCallback onLockedTap;

  const _ThemePalette({
    required this.settings,
    required this.hasPremium,
    required this.onLockedTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: AppThemes.all.map((t) {
        final locked = t.premium && !hasPremium;
        final selected = settings.themeId == t.id;
        return GestureDetector(
          onTap: () {
            if (locked) {
              onLockedTap();
            } else {
              settings.setThemeId(t.id);
            }
          },
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: t.seed,
                  shape: BoxShape.circle,
                  border: selected
                      ? Border.all(color: Colors.white, width: 3)
                      : null,
                ),
                child: locked
                    ? const Icon(Icons.lock_rounded,
                        color: Colors.white70, size: 20)
                    : selected
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 56,
                child: Text(
                  t.name,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

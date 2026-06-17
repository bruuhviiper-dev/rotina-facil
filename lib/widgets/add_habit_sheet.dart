import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_icons.dart';
import '../data/app_themes.dart';
import '../data/habit_colors.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';

/// Bottom sheet animado para adicionar ou editar um hábito.
class AddHabitSheet extends StatefulWidget {
  final Habit? existing;
  const AddHabitSheet({super.key, this.existing});

  /// Abre o sheet. Retorna após salvar/cancelar.
  static Future<void> show(BuildContext context, {Habit? existing}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddHabitSheet(existing: existing),
    );
  }

  @override
  State<AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<AddHabitSheet> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late String _emoji;
  late int _colorValue;
  late HabitFrequency _frequency;
  late Set<int> _weekdays; // 1..7
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  bool _saving = false;

  static const _weekdayLabels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameController.text = e.name;
      _emoji = e.emoji;
      _colorValue = e.colorValue;
      _frequency = e.frequency;
      _weekdays = e.weekdays.toSet();
      if (e.hasReminder) {
        _reminderEnabled = true;
        _reminderTime = TimeOfDay(
          hour: e.reminderMinutes! ~/ 60,
          minute: e.reminderMinutes! % 60,
        );
      }
    } else {
      _emoji = AppIcons.defaultKey;
      _colorValue = HabitColors.palette.first.toARGB32();
      _frequency = HabitFrequency.daily;
      _weekdays = {1, 2, 3, 4, 5, 6, 7};
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _applyFrequency(HabitFrequency f) {
    setState(() {
      _frequency = f;
      switch (f) {
        case HabitFrequency.daily:
          _weekdays = {1, 2, 3, 4, 5, 6, 7};
          break;
        case HabitFrequency.weekend:
          _weekdays = {6, 7};
          break;
        case HabitFrequency.weekdaysCustom:
          if (_weekdays.length == 7 || _weekdays.isEmpty) {
            _weekdays = {1, 2, 3, 4, 5};
          }
          break;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione ao menos um dia.')),
      );
      return;
    }
    setState(() => _saving = true);

    final provider = context.read<HabitProvider>();
    final reminderMinutes = _reminderEnabled
        ? _reminderTime.hour * 60 + _reminderTime.minute
        : null;

    if (widget.existing == null) {
      await provider.addHabit(Habit(
        name: _nameController.text.trim(),
        emoji: _emoji,
        colorValue: _colorValue,
        frequency: _frequency,
        weekdays: _weekdays.toList()..sort(),
        reminderMinutes: reminderMinutes,
        createdAt: DateTime.now(),
      ));
    } else {
      await provider.updateHabit(widget.existing!.copyWith(
        name: _nameController.text.trim(),
        emoji: _emoji,
        colorValue: _colorValue,
        frequency: _frequency,
        weekdays: _weekdays.toList()..sort(),
        reminderMinutes: reminderMinutes,
        clearReminder: !_reminderEnabled,
      ));
    }

    if (!mounted) return;
    // Animação de check rápida antes de fechar.
    await _showSavedFeedback();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _showSavedFeedback() async {
    // Mostra a animação de check sem aguardar o fechamento do diálogo.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          builder: (context, v, _) => Transform.scale(
            scale: v,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Color(_colorValue),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 48),
            ),
          ),
        ),
      ),
    );
    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Form(
            key: _formKey,
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                Text(
                  widget.existing == null ? 'Novo hábito' : 'Editar hábito',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),

                // Nome
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nome do hábito',
                    hintText: 'Ex: Beber água',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe um nome'
                      : null,
                ),
                const SizedBox(height: 24),

                // Ícone
                _sectionTitle(theme, 'Ícone'),
                const SizedBox(height: 8),
                _IconPicker(
                  selected: _emoji,
                  color: Color(_colorValue),
                  onSelected: (e) => setState(() => _emoji = e),
                ),
                const SizedBox(height: 24),

                // Cor
                _sectionTitle(theme, 'Cor'),
                const SizedBox(height: 8),
                _ColorPicker(
                  selected: _colorValue,
                  onSelected: (c) => setState(() => _colorValue = c),
                ),
                const SizedBox(height: 24),

                // Frequência
                _sectionTitle(theme, 'Frequência'),
                const SizedBox(height: 8),
                SegmentedButton<HabitFrequency>(
                  segments: const [
                    ButtonSegment(
                        value: HabitFrequency.daily, label: Text('Todos')),
                    ButtonSegment(
                        value: HabitFrequency.weekdaysCustom,
                        label: Text('Dias')),
                    ButtonSegment(
                        value: HabitFrequency.weekend, label: Text('Fim de semana')),
                  ],
                  selected: {_frequency},
                  onSelectionChanged: (s) => _applyFrequency(s.first),
                ),
                if (_frequency == HabitFrequency.weekdaysCustom) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: List.generate(7, (i) {
                      final day = i + 1;
                      final selected = _weekdays.contains(day);
                      return FilterChip(
                        label: Text(_weekdayLabels[i]),
                        selected: selected,
                        onSelected: (s) => setState(() {
                          if (s) {
                            _weekdays.add(day);
                          } else {
                            _weekdays.remove(day);
                          }
                        }),
                      );
                    }),
                  ),
                ],
                const SizedBox(height: 24),

                // Lembrete
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Lembrete'),
                  subtitle: Text(_reminderEnabled
                      ? 'Todos os dias às ${_reminderTime.format(context)}'
                      : 'Desativado'),
                  value: _reminderEnabled,
                  onChanged: (v) => setState(() => _reminderEnabled = v),
                ),
                if (_reminderEnabled)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _reminderTime,
                      );
                      if (picked != null) {
                        setState(() => _reminderTime = picked);
                      }
                    },
                    icon: const Icon(Icons.access_time_rounded),
                    label: Text('Horário: ${_reminderTime.format(context)}'),
                  ),
                const SizedBox(height: 28),

                // Salvar
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: Color(_colorValue),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Salvar',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) => Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      );
}

/// Grid de ícones vetoriais organizado por categoria.
class _IconPicker extends StatelessWidget {
  final String selected;
  final Color color;
  final ValueChanged<String> onSelected;
  const _IconPicker({
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: AppIcons.categories.map((cat) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cat.name,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cat.icons.map((opt) {
                  final isSel = opt.key == selected;
                  return GestureDetector(
                    onTap: () => onSelected(opt.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: isSel ? AppThemes.brandGradient(color) : null,
                        color: isSel
                            ? null
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: isSel
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        opt.icon,
                        size: 22,
                        color: isSel
                            ? Colors.white
                            : theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Seletor de cor (10 cores predefinidas).
class _ColorPicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  const _ColorPicker({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: HabitColors.palette.map((c) {
        final isSel = c.toARGB32() == selected;
        return GestureDetector(
          onTap: () => onSelected(c.toARGB32()),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: isSel
                  ? Border.all(color: Colors.white, width: 3)
                  : null,
              boxShadow: isSel
                  ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 8)]
                  : null,
            ),
            child: isSel
                ? const Icon(Icons.check, color: Colors.white, size: 20)
                : null,
          ),
        );
      }).toList(),
    );
  }
}

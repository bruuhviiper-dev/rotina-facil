import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../data/app_icons.dart';
import '../data/app_themes.dart';
import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../widgets/add_habit_sheet.dart';

/// Tela de detalhes de um hábito: estatísticas próprias + histórico.
class HabitDetailScreen extends StatefulWidget {
  final int habitId;
  const HabitDetailScreen({super.key, required this.habitId});

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  DateTime _focusedDay = DateTime.now();

  static const _freqLabels = {
    HabitFrequency.daily: 'Todos os dias',
    HabitFrequency.weekend: 'Fins de semana',
    HabitFrequency.weekdaysCustom: 'Dias específicos',
  };
  static const _weekdayShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<HabitProvider>();

    final habit = provider.habits.cast<Habit?>().firstWhere(
          (h) => h?.id == widget.habitId,
          orElse: () => null,
        );

    // Se o hábito foi excluído, fecha a tela.
    if (habit == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final color = Color(habit.colorValue);
    final today = DateTime.now();
    final completedToday = provider.isCompleted(habit.id!, today);
    final scheduledToday = habit.isScheduledOn(today);

    return Scaffold(
      appBar: AppBar(
        title: Text(habit.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Editar',
            onPressed: () => AddHabitSheet.show(context, existing: habit),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Excluir',
            onPressed: () => _confirmDelete(context, provider, habit),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Cabeçalho
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppThemes.brandGradient(color),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.4),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(AppIcons.resolve(habit.emoji),
                      color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(habit.name,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(_scheduleDescription(habit),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.6))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Marcar hoje
          if (scheduledToday)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => provider.toggleCompletion(habit.id!, today),
                style: FilledButton.styleFrom(
                  backgroundColor: completedToday
                      ? theme.colorScheme.surfaceContainerHighest
                      : color,
                  foregroundColor:
                      completedToday ? theme.colorScheme.onSurface : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: Icon(completedToday
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded),
                label: Text(completedToday
                    ? 'Concluído hoje — desmarcar'
                    : 'Marcar como feito hoje'),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Não agendado para hoje.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.6))),
            ),
          const SizedBox(height: 16),

          // Estatísticas do hábito
          Row(
            children: [
              Expanded(
                  child: _stat(
                      theme,
                      Icons.local_fire_department_rounded,
                      const Color(0xFFF59E0B),
                      '${provider.habitCurrentStreak(habit)}',
                      'Streak atual')),
              const SizedBox(width: 12),
              Expanded(
                  child: _stat(
                      theme,
                      Icons.emoji_events_rounded,
                      const Color(0xFFEAB308),
                      '${provider.habitBestStreak(habit)}',
                      'Melhor streak')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _stat(
                      theme,
                      Icons.insights_rounded,
                      color,
                      '${(provider.habitCompletionRate(habit) * 100).round()}%',
                      'Taxa de conclusão')),
              const SizedBox(width: 12),
              Expanded(
                  child: _stat(
                      theme,
                      Icons.check_circle_rounded,
                      const Color(0xFF22C55E),
                      '${provider.habitTotalCompletions(habit)}',
                      'Total feito')),
            ],
          ),
          const SizedBox(height: 20),

          // Calendário do hábito
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text('Histórico',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2035, 12, 31),
                  focusedDay: _focusedDay,
                  locale: 'pt_BR',
                  availableGestures: AvailableGestures.horizontalSwipe,
                  headerStyle: const HeaderStyle(
                      formatButtonVisible: false, titleCentered: true),
                  onPageChanged: (d) => _focusedDay = d,
                  onDaySelected: (selected, focused) {
                    final d = DateTime(
                        selected.year, selected.month, selected.day);
                    final now = DateTime.now();
                    if (!d.isAfter(DateTime(now.year, now.month, now.day)) &&
                        habit.isScheduledOn(d)) {
                      provider.toggleCompletion(habit.id!, d);
                      setState(() => _focusedDay = focused);
                    }
                  },
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, day, _) =>
                        _dayCell(context, provider, habit, day, color),
                    todayBuilder: (context, day, _) => _dayCell(
                        context, provider, habit, day, color,
                        isToday: true),
                    outsideBuilder: (context, day, _) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text('Toque em um dia para marcar/desmarcar.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.5))),
        ],
      ),
    );
  }

  Widget _dayCell(BuildContext context, HabitProvider provider, Habit habit,
      DateTime day, Color color,
      {bool isToday = false}) {
    final theme = Theme.of(context);
    final status = provider.habitDayStatus(habit, day);
    Color? bg;
    if (status == true) {
      bg = color;
    } else if (status == false) {
      bg = const Color(0xFFEF4444).withValues(alpha: 0.6);
    }
    return Container(
      margin: const EdgeInsets.all(4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg ?? theme.colorScheme.onSurface.withValues(alpha: 0.04),
        shape: BoxShape.circle,
        border: isToday
            ? Border.all(color: theme.colorScheme.primary, width: 2)
            : null,
      ),
      child: Text('${day.day}',
          style: TextStyle(
            color: bg != null ? Colors.white : theme.colorScheme.onSurface,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
          )),
    );
  }

  Widget _stat(ThemeData theme, IconData icon, Color iconColor, String value,
      String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                  color:
                      theme.colorScheme.onSurface.withValues(alpha: 0.6))),
        ],
      ),
    );
  }

  String _scheduleDescription(Habit habit) {
    final freq = _freqLabels[habit.frequency] ?? '';
    if (habit.frequency == HabitFrequency.weekdaysCustom) {
      final days = (habit.weekdays.toList()..sort())
          .map((d) => _weekdayShort[d - 1])
          .join(', ');
      final reminder = habit.hasReminder ? ' · ${_fmt(habit.reminderMinutes!)}' : '';
      return '$days$reminder';
    }
    final reminder = habit.hasReminder ? ' · ${_fmt(habit.reminderMinutes!)}' : '';
    return '$freq$reminder';
  }

  static String _fmt(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _confirmDelete(
      BuildContext context, HabitProvider provider, Habit habit) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir hábito?'),
        content: Text('Tem certeza que deseja excluir "${habit.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar')),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () {
              provider.deleteHabit(habit.id!);
              Navigator.of(ctx).pop();
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}

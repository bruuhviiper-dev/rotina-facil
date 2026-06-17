import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../data/app_icons.dart';
import '../data/app_themes.dart';
import '../providers/habit_provider.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  DateTime _focusedDay = DateTime.now();

  static const _weekLabels = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<HabitProvider>();

    final currentStreak = provider.currentStreak;
    final bestStreak = provider.bestStreak;
    final perfectDays = provider.perfectDays;
    final weekRates = provider.weekCompletionRates();
    final mostConsistent = provider.mostConsistentHabit();

    return Scaffold(
      appBar: AppBar(title: const Text('Estatísticas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Streak atual destacado
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            decoration: BoxDecoration(
              gradient: AppThemes.brandGradient(theme.colorScheme.primary),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.local_fire_department_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(height: 12),
                Text(
                  '$currentStreak ${currentStreak == 1 ? 'dia' : 'dias'} seguidos',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Streak atual',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.emoji_events_rounded,
                  iconColor: const Color(0xFFEAB308),
                  value: '$bestStreak',
                  label: 'Melhor streak',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.auto_awesome_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  value: '$perfectDays',
                  label: 'Dias 100%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Conclusão da semana
          _SectionCard(
            title: 'Conclusão da semana',
            child: SizedBox(
              height: 130,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final rate = weekRates[i];
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${(rate * 100).round()}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: rate),
                          duration: const Duration(milliseconds: 600),
                          builder: (context, v, _) => Container(
                            width: 22,
                            height: 70 * v + 4,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.3 + 0.7 * v),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(_weekLabels[i],
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Hábito mais consistente
          if (mostConsistent != null)
            _SectionCard(
              title: 'Hábito mais consistente',
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppThemes.brandGradient(
                          Color(mostConsistent.habit.colorValue)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(AppIcons.resolve(mostConsistent.habit.emoji),
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mostConsistent.habit.name,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(mostConsistent.rate * 100).round()}% dos dias completados',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Calendário mensal
          _SectionCard(
            title: 'Calendário',
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2035, 12, 31),
              focusedDay: _focusedDay,
              locale: 'pt_BR',
              availableGestures: AvailableGestures.horizontalSwipe,
              headerStyle: const HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
              ),
              onPageChanged: (day) => _focusedDay = day,
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, _) =>
                    _dayCell(context, provider, day),
                todayBuilder: (context, day, _) =>
                    _dayCell(context, provider, day, isToday: true),
                outsideBuilder: (context, day, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _legend(theme),
        ],
      ),
    );
  }

  Widget _dayCell(BuildContext context, HabitProvider provider, DateTime day,
      {bool isToday = false}) {
    final theme = Theme.of(context);
    final status = provider.dayStatus(day);
    Color? bg;
    if (status == true) {
      bg = const Color(0xFF22C55E);
    } else if (status == false) {
      bg = const Color(0xFFEF4444).withValues(alpha: 0.7);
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
      child: Text(
        '${day.day}',
        style: TextStyle(
          color: bg != null ? Colors.white : theme.colorScheme.onSurface,
          fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );
  }

  Widget _legend(ThemeData theme) {
    Widget item(Color c, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 8,
      children: [
        item(const Color(0xFF22C55E), 'Completou tudo'),
        item(const Color(0xFFEF4444).withValues(alpha: 0.7), 'Perdeu'),
        item(theme.colorScheme.onSurface.withValues(alpha: 0.1), 'Futuro/livre'),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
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
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          Text(label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              )),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

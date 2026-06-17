import 'dart:math';

import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../services/database_service.dart';

/// Popula dados de demonstração (vários hábitos + histórico realista).
///
/// Usado apenas no preview web para mostrar o app "cheio", como nos grandes
/// apps de hábitos. Em dispositivos reais o app começa vazio (empty state).
class DemoSeed {
  DemoSeed._();

  /// Template de um hábito de exemplo.
  static const List<_HabitTemplate> _templates = [
    _HabitTemplate('Beber água', 'water', 0xFF0EA5E9, HabitFrequency.daily,
        [1, 2, 3, 4, 5, 6, 7], 8 * 60),
    _HabitTemplate('Meditar', 'meditate', 0xFF14B8A6, HabitFrequency.daily,
        [1, 2, 3, 4, 5, 6, 7], 7 * 60),
    _HabitTemplate('Ler 20 minutos', 'reading', 0xFF6C63FF,
        HabitFrequency.daily, [1, 2, 3, 4, 5, 6, 7], 21 * 60 + 30),
    _HabitTemplate('Correr', 'run', 0xFF22C55E, HabitFrequency.weekdaysCustom,
        [1, 3, 5], 6 * 60 + 30),
    _HabitTemplate('Estudar Flutter', 'laptop', 0xFF8B5CF6,
        HabitFrequency.weekdaysCustom, [1, 2, 3, 4, 5], 19 * 60),
    _HabitTemplate('Tomar vitamina', 'medication', 0xFFF59E0B,
        HabitFrequency.daily, [1, 2, 3, 4, 5, 6, 7], null),
    _HabitTemplate('Sem redes sociais', 'no_phone', 0xFFEF4444,
        HabitFrequency.daily, [1, 2, 3, 4, 5, 6, 7], null),
    _HabitTemplate('Planejar a semana', 'calendar', 0xFFF72585,
        HabitFrequency.weekend, [6, 7], 10 * 60),
  ];

  /// Insere os dados de demo se o banco estiver vazio.
  static Future<void> ensure() async {
    final db = DatabaseService.instance;
    final existing = await db.getHabits();
    if (existing.isNotEmpty) return;

    final rng = Random(42);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    const historyDays = 40;
    final createdAt = today.subtract(const Duration(days: historyDays));

    for (final t in _templates) {
      final id = await db.insertHabit(Habit(
        name: t.name,
        emoji: t.emoji,
        colorValue: t.color,
        frequency: t.frequency,
        weekdays: t.weekdays,
        reminderMinutes: t.reminderMinutes,
        createdAt: createdAt,
      ));

      for (int back = historyDays; back >= 0; back--) {
        final day = today.subtract(Duration(days: back));
        if (!t.weekdays.contains(day.weekday)) continue;

        final bool complete;
        if (back == 0) {
          // Hoje: completa ~55% para o usuário poder interagir e ver progresso.
          complete = rng.nextDouble() < 0.55;
        } else if (back <= 12) {
          // Últimos 12 dias: streak forte (100%).
          complete = true;
        } else {
          // Histórico mais antigo: ~82% (gera dias verdes e alguns vermelhos).
          complete = rng.nextDouble() < 0.82;
        }

        if (complete) {
          await db.setCompletion(HabitCompletion(
            habitId: id,
            dateKey: HabitCompletion.keyFor(day),
            completedAt: day.add(const Duration(hours: 12)),
          ));
        }
      }
    }
  }
}

class _HabitTemplate {
  final String name;
  final String emoji;
  final int color;
  final HabitFrequency frequency;
  final List<int> weekdays;
  final int? reminderMinutes;

  const _HabitTemplate(this.name, this.emoji, this.color, this.frequency,
      this.weekdays, this.reminderMinutes);
}

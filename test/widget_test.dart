import 'package:flutter_test/flutter_test.dart';

import 'package:rotina_certa/data/app_themes.dart';
import 'package:rotina_certa/models/habit.dart';
import 'package:rotina_certa/models/habit_completion.dart';

void main() {
  test('Habit serializa e desserializa corretamente', () {
    final habit = Habit(
      id: 1,
      name: 'Beber água',
      emoji: '💧',
      colorValue: 0xFF6C63FF,
      frequency: HabitFrequency.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      reminderMinutes: 480,
      createdAt: DateTime(2026, 1, 1),
    );

    final restored = Habit.fromMap(habit.toMap());
    expect(restored.name, habit.name);
    expect(restored.emoji, habit.emoji);
    expect(restored.weekdays, habit.weekdays);
    expect(restored.reminderMinutes, 480);
    expect(restored.frequency, HabitFrequency.daily);
  });

  test('HabitCompletion.keyFor gera chave yyyy-MM-dd', () {
    final key = HabitCompletion.keyFor(DateTime(2026, 3, 7));
    expect(key, '2026-03-07');
  });

  test('AppThemes contém temas grátis e premium', () {
    expect(AppThemes.all.length, 7);
    expect(AppThemes.premiumThemes.length, 5);
    expect(AppThemes.byId('forest').premium, isTrue);
    expect(AppThemes.byId(AppThemes.defaultDarkId).premium, isFalse);
  });
}

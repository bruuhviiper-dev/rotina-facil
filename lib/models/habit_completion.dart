/// Registro de conclusão de um hábito em uma data específica.
class HabitCompletion {
  final int habitId;

  /// Data normalizada (apenas ano/mês/dia) no formato yyyy-MM-dd.
  final String dateKey;

  final DateTime completedAt;

  const HabitCompletion({
    required this.habitId,
    required this.dateKey,
    required this.completedAt,
  });

  /// Gera a chave de data (yyyy-MM-dd) a partir de um DateTime.
  static String keyFor(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Map<String, dynamic> toMap() {
    return {
      'habit_id': habitId,
      'date_key': dateKey,
      'completed_at': completedAt.millisecondsSinceEpoch,
    };
  }

  factory HabitCompletion.fromMap(Map<String, dynamic> map) {
    return HabitCompletion(
      habitId: map['habit_id'] as int,
      dateKey: map['date_key'] as String,
      completedAt:
          DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int),
    );
  }
}

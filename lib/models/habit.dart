/// Tipo de frequência de um hábito.
enum HabitFrequency { daily, weekdaysCustom, weekend }

/// Modelo de um hábito.
///
/// [weekdays] usa convenção: 1 = Segunda ... 7 = Domingo (igual a DateTime.weekday).
class Habit {
  final int? id;
  final String name;
  final String emoji;
  final int colorValue;
  final HabitFrequency frequency;

  /// Dias da semana ativos quando frequency == weekdaysCustom.
  /// Para daily/weekend é derivado, mas guardamos sempre os dias efetivos.
  final List<int> weekdays;

  /// Horário do lembrete (em minutos desde a meia-noite). null = sem lembrete.
  final int? reminderMinutes;

  final int sortOrder;
  final DateTime createdAt;

  const Habit({
    this.id,
    required this.name,
    required this.emoji,
    required this.colorValue,
    required this.frequency,
    required this.weekdays,
    this.reminderMinutes,
    this.sortOrder = 0,
    required this.createdAt,
  });

  bool get hasReminder => reminderMinutes != null;

  /// Indica se o hábito está ativo num determinado dia da semana (1-7).
  bool isActiveOnWeekday(int weekday) => weekdays.contains(weekday);

  /// Indica se o hábito deve aparecer numa data específica.
  bool isScheduledOn(DateTime date) => weekdays.contains(date.weekday);

  Habit copyWith({
    int? id,
    String? name,
    String? emoji,
    int? colorValue,
    HabitFrequency? frequency,
    List<int>? weekdays,
    int? reminderMinutes,
    bool clearReminder = false,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      colorValue: colorValue ?? this.colorValue,
      frequency: frequency ?? this.frequency,
      weekdays: weekdays ?? this.weekdays,
      reminderMinutes:
          clearReminder ? null : (reminderMinutes ?? this.reminderMinutes),
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'emoji': emoji,
      'color': colorValue,
      'frequency': frequency.index,
      'weekdays': weekdays.join(','),
      'reminder_minutes': reminderMinutes,
      'sort_order': sortOrder,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    final raw = (map['weekdays'] as String?) ?? '';
    final days = raw
        .split(',')
        .where((s) => s.trim().isNotEmpty)
        .map((s) => int.parse(s.trim()))
        .toList();

    return Habit(
      id: map['id'] as int?,
      name: map['name'] as String,
      emoji: map['emoji'] as String,
      colorValue: map['color'] as int,
      frequency: HabitFrequency.values[map['frequency'] as int],
      weekdays: days,
      reminderMinutes: map['reminder_minutes'] as int?,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}

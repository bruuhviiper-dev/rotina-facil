import 'package:flutter/material.dart';

import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

/// Estatísticas agregadas de um hábito.
class HabitStats {
  final int currentStreak;
  final int bestStreak;
  final double completionRate; // 0..1
  const HabitStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.completionRate,
  });
}

/// Provider principal: gerencia hábitos e conclusões.
class HabitProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService.instance;

  List<Habit> _habits = [];
  // Conjunto de chaves "habitId|dateKey" das conclusões.
  final Set<String> _completions = {};

  bool _loading = true;

  List<Habit> get habits => List.unmodifiable(_habits);
  bool get loading => _loading;

  String _ck(int habitId, String dateKey) => '$habitId|$dateKey';

  // ---------------- Load ----------------

  Future<void> load() async {
    _loading = true;
    notifyListeners();

    _habits = await _db.getHabits();
    final all = await _db.getAllCompletions();
    _completions
      ..clear()
      ..addAll(all.map((c) => _ck(c.habitId, c.dateKey)));

    _loading = false;
    notifyListeners();
  }

  // ---------------- Today ----------------

  /// Hábitos agendados para uma data (padrão: hoje).
  List<Habit> habitsForDate([DateTime? date]) {
    final d = date ?? DateTime.now();
    return _habits.where((h) => h.isScheduledOn(d)).toList();
  }

  List<Habit> get todayHabits => habitsForDate();

  bool isCompleted(int habitId, DateTime date) {
    return _completions.contains(_ck(habitId, HabitCompletion.keyFor(date)));
  }

  /// Quantidade de hábitos completos / total agendados em uma data.
  ({int done, int total}) progressFor([DateTime? date]) {
    final d = date ?? DateTime.now();
    final scheduled = habitsForDate(d);
    final done = scheduled
        .where((h) => h.id != null && isCompleted(h.id!, d))
        .length;
    return (done: done, total: scheduled.length);
  }

  // ---------------- Mutations ----------------

  Future<void> addHabit(Habit habit) async {
    final order = _habits.length;
    final id = await _db.insertHabit(habit.copyWith(sortOrder: order));
    final saved = habit.copyWith(id: id, sortOrder: order);
    _habits.add(saved);
    if (saved.hasReminder) {
      await NotificationService.instance.scheduleHabitReminder(saved);
    }
    notifyListeners();
  }

  Future<void> updateHabit(Habit habit) async {
    await _db.updateHabit(habit);
    final i = _habits.indexWhere((h) => h.id == habit.id);
    if (i != -1) _habits[i] = habit;
    if (habit.id != null) {
      await NotificationService.instance.cancelHabitReminder(habit.id!);
      if (habit.hasReminder) {
        await NotificationService.instance.scheduleHabitReminder(habit);
      }
    }
    notifyListeners();
  }

  Future<void> deleteHabit(int id) async {
    await _db.deleteHabit(id);
    _completions.removeWhere((k) => k.startsWith('$id|'));
    _habits.removeWhere((h) => h.id == id);
    await NotificationService.instance.cancelHabitReminder(id);
    notifyListeners();
  }

  /// Alterna a conclusão de um hábito numa data.
  Future<void> toggleCompletion(int habitId, DateTime date) async {
    final key = HabitCompletion.keyFor(date);
    final ck = _ck(habitId, key);
    if (_completions.contains(ck)) {
      _completions.remove(ck);
      await _db.removeCompletion(habitId, key);
    } else {
      _completions.add(ck);
      await _db.setCompletion(HabitCompletion(
        habitId: habitId,
        dateKey: key,
        completedAt: DateTime.now(),
      ));
    }
    notifyListeners();
  }

  // ---------------- Estatísticas ----------------

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Streak atual considerando todos os hábitos (dias 100% completos consecutivos).
  /// Conta para trás a partir de hoje. Dias sem hábitos agendados são pulados.
  int get currentStreak {
    int streak = 0;
    var day = _dayOnly(DateTime.now());

    // Se hoje ainda não está 100%, começa a contar a partir de ontem.
    final todayProgress = progressFor(day);
    if (todayProgress.total > 0 &&
        todayProgress.done < todayProgress.total) {
      day = day.subtract(const Duration(days: 1));
    }

    while (true) {
      final p = progressFor(day);
      if (p.total == 0) {
        // dia sem hábitos: não quebra a sequência, apenas pula.
        day = day.subtract(const Duration(days: 1));
        if (DateTime.now().difference(day).inDays > 366) break;
        continue;
      }
      if (p.done >= p.total) {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
      if (DateTime.now().difference(day).inDays > 366 * 3) break;
    }
    return streak;
  }

  /// Melhor streak histórico de dias 100% completos.
  int get bestStreak {
    if (_habits.isEmpty) return 0;
    final earliest = _habits
        .map((h) => _dayOnly(h.createdAt))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final today = _dayOnly(DateTime.now());

    int best = 0;
    int run = 0;
    for (var day = earliest;
        !day.isAfter(today);
        day = day.add(const Duration(days: 1))) {
      final p = progressFor(day);
      if (p.total == 0) continue; // não quebra
      if (p.done >= p.total) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  /// Total de dias com rotina 100% completa.
  int get perfectDays {
    if (_habits.isEmpty) return 0;
    final earliest = _habits
        .map((h) => _dayOnly(h.createdAt))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final today = _dayOnly(DateTime.now());
    int count = 0;
    for (var day = earliest;
        !day.isAfter(today);
        day = day.add(const Duration(days: 1))) {
      final p = progressFor(day);
      if (p.total > 0 && p.done >= p.total) count++;
    }
    return count;
  }

  /// Taxa de conclusão por dia da semana atual (Seg..Dom).
  /// Retorna 7 valores 0..1.
  List<double> weekCompletionRates() {
    final now = _dayOnly(DateTime.now());
    // Segunda-feira desta semana.
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final result = <double>[];
    for (int i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      if (day.isAfter(now)) {
        result.add(0);
        continue;
      }
      final p = progressFor(day);
      result.add(p.total == 0 ? 0 : p.done / p.total);
    }
    return result;
  }

  /// Hábito mais consistente: maior % de dias completados desde a criação.
  ({Habit habit, double rate})? mostConsistentHabit() {
    Habit? best;
    double bestRate = -1;
    final today = _dayOnly(DateTime.now());

    for (final h in _habits) {
      if (h.id == null) continue;
      int scheduled = 0;
      int done = 0;
      for (var day = _dayOnly(h.createdAt);
          !day.isAfter(today);
          day = day.add(const Duration(days: 1))) {
        if (!h.isScheduledOn(day)) continue;
        scheduled++;
        if (isCompleted(h.id!, day)) done++;
      }
      if (scheduled == 0) continue;
      final rate = done / scheduled;
      if (rate > bestRate) {
        bestRate = rate;
        best = h;
      }
    }
    if (best == null) return null;
    return (habit: best, rate: bestRate);
  }

  /// Status de um dia para o calendário: true=100%, false=perdeu, null=futuro/sem hábito.
  bool? dayStatus(DateTime date) {
    final today = _dayOnly(DateTime.now());
    final d = _dayOnly(date);
    if (d.isAfter(today)) return null;
    final p = progressFor(d);
    if (p.total == 0) return null;
    return p.done >= p.total;
  }

  // ---------------- Estatísticas por hábito ----------------

  /// Streak atual de um hábito específico (dias agendados completados em sequência).
  int habitCurrentStreak(Habit habit) {
    if (habit.id == null) return 0;
    final today = _dayOnly(DateTime.now());
    var day = today;

    // Se hoje está agendado e ainda não concluído, começa de ontem.
    if (habit.isScheduledOn(day) && !isCompleted(habit.id!, day)) {
      day = day.subtract(const Duration(days: 1));
    }

    int streak = 0;
    final created = _dayOnly(habit.createdAt);
    while (!day.isBefore(created)) {
      if (habit.isScheduledOn(day)) {
        if (isCompleted(habit.id!, day)) {
          streak++;
        } else {
          break;
        }
      }
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Melhor streak histórico de um hábito.
  int habitBestStreak(Habit habit) {
    if (habit.id == null) return 0;
    final today = _dayOnly(DateTime.now());
    int best = 0, run = 0;
    for (var day = _dayOnly(habit.createdAt);
        !day.isAfter(today);
        day = day.add(const Duration(days: 1))) {
      if (!habit.isScheduledOn(day)) continue;
      if (isCompleted(habit.id!, day)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  /// Total de conclusões registradas de um hábito.
  int habitTotalCompletions(Habit habit) {
    if (habit.id == null) return 0;
    return _completions.where((k) => k.startsWith('${habit.id}|')).length;
  }

  /// Taxa de conclusão (0..1) de um hábito desde a criação.
  double habitCompletionRate(Habit habit) {
    if (habit.id == null) return 0;
    final today = _dayOnly(DateTime.now());
    int scheduled = 0, done = 0;
    for (var day = _dayOnly(habit.createdAt);
        !day.isAfter(today);
        day = day.add(const Duration(days: 1))) {
      if (!habit.isScheduledOn(day)) continue;
      scheduled++;
      if (isCompleted(habit.id!, day)) done++;
    }
    return scheduled == 0 ? 0 : done / scheduled;
  }

  /// Status de um dia para o calendário de um hábito específico.
  /// true=feito, false=agendado e perdido, null=não agendado/futuro.
  bool? habitDayStatus(Habit habit, DateTime date) {
    if (habit.id == null) return null;
    final today = _dayOnly(DateTime.now());
    final d = _dayOnly(date);
    if (d.isAfter(today)) return null;
    if (d.isBefore(_dayOnly(habit.createdAt))) return null;
    if (!habit.isScheduledOn(d)) return null;
    return isCompleted(habit.id!, d);
  }

  // ---------------- Reordenação ----------------

  /// Reordena os hábitos visíveis (ex.: lista de hoje) preservando a posição
  /// relativa dos demais e persistindo o novo sortOrder.
  /// [newIndex] já vem ajustado (contrato do onReorderItem).
  Future<void> reorderVisible(
      List<Habit> visible, int oldIndex, int newIndex) async {
    final newVisible = [...visible];
    final moved = newVisible.removeAt(oldIndex);
    newVisible.insert(newIndex, moved);

    final visibleIds = visible.map((h) => h.id).toSet();
    final result = <Habit>[];
    int vi = 0;
    for (final h in _habits) {
      if (visibleIds.contains(h.id)) {
        result.add(newVisible[vi++]);
      } else {
        result.add(h);
      }
    }
    _habits = result;

    for (int i = 0; i < _habits.length; i++) {
      if (_habits[i].sortOrder != i) {
        _habits[i] = _habits[i].copyWith(sortOrder: i);
        await _db.updateHabit(_habits[i]);
      }
    }
    notifyListeners();
  }

  /// Reagenda todos os lembretes (após restaurar/iniciar app).
  Future<void> rescheduleNotifications() async {
    await NotificationService.instance.rescheduleAll(_habits);
  }
}

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/habit.dart';
import '../models/habit_completion.dart';

/// Serviço de persistência local (sqflite) para hábitos e conclusões.
///
/// Em mobile usa sqflite. Na web (modo preview/teste, onde sqflite não está
/// disponível) usa um armazenamento em memória — os dados não persistem entre
/// recarregamentos da página, mas a UI fica totalmente navegável.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  static const _dbName = 'rotina_certa.db';
  static const _dbVersion = 1;

  Database? _db;

  // --------- Armazenamento em memória (apenas web) ---------
  final List<Habit> _memHabits = [];
  final List<HabitCompletion> _memCompletions = [];
  int _memNextId = 1;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        color INTEGER NOT NULL,
        frequency INTEGER NOT NULL,
        weekdays TEXT NOT NULL,
        reminder_minutes INTEGER,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE completions (
        habit_id INTEGER NOT NULL,
        date_key TEXT NOT NULL,
        completed_at INTEGER NOT NULL,
        PRIMARY KEY (habit_id, date_key),
        FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_completions_date ON completions (date_key)');
  }

  // ---------------- Habits ----------------

  Future<List<Habit>> getHabits() async {
    if (kIsWeb) {
      final list = [..._memHabits];
      list.sort((a, b) {
        final c = a.sortOrder.compareTo(b.sortOrder);
        return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
      });
      return list;
    }
    final db = await database;
    final rows = await db.query('habits', orderBy: 'sort_order ASC, id ASC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<int> insertHabit(Habit habit) async {
    if (kIsWeb) {
      final id = _memNextId++;
      _memHabits.add(habit.copyWith(id: id));
      return id;
    }
    final db = await database;
    final map = habit.toMap()..remove('id');
    return db.insert('habits', map);
  }

  Future<void> updateHabit(Habit habit) async {
    if (kIsWeb) {
      final i = _memHabits.indexWhere((h) => h.id == habit.id);
      if (i != -1) _memHabits[i] = habit;
      return;
    }
    final db = await database;
    await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<void> deleteHabit(int id) async {
    if (kIsWeb) {
      _memHabits.removeWhere((h) => h.id == id);
      _memCompletions.removeWhere((c) => c.habitId == id);
      return;
    }
    final db = await database;
    await db.delete('completions', where: 'habit_id = ?', whereArgs: [id]);
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Completions ----------------

  Future<List<HabitCompletion>> getAllCompletions() async {
    if (kIsWeb) return [..._memCompletions];
    final db = await database;
    final rows = await db.query('completions');
    return rows.map(HabitCompletion.fromMap).toList();
  }

  Future<List<HabitCompletion>> getCompletionsForDate(String dateKey) async {
    if (kIsWeb) {
      return _memCompletions.where((c) => c.dateKey == dateKey).toList();
    }
    final db = await database;
    final rows = await db.query(
      'completions',
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
    return rows.map(HabitCompletion.fromMap).toList();
  }

  Future<void> setCompletion(HabitCompletion completion) async {
    if (kIsWeb) {
      _memCompletions.removeWhere((c) =>
          c.habitId == completion.habitId && c.dateKey == completion.dateKey);
      _memCompletions.add(completion);
      return;
    }
    final db = await database;
    await db.insert(
      'completions',
      completion.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeCompletion(int habitId, String dateKey) async {
    if (kIsWeb) {
      _memCompletions.removeWhere(
          (c) => c.habitId == habitId && c.dateKey == dateKey);
      return;
    }
    final db = await database;
    await db.delete(
      'completions',
      where: 'habit_id = ? AND date_key = ?',
      whereArgs: [habitId, dateKey],
    );
  }
}

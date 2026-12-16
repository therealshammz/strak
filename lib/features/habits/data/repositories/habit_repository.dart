import 'dart:convert';

import '../../../../core/database/database_service.dart';
import '../../domain/entities/habit.dart';

class HabitRepository {
  final DatabaseService _db;

  HabitRepository(this._db);

  Future<List<Habit>> getAll({bool includeInactive = false}) async {
    final db = await _db.database;
    final where = includeInactive ? null : 'isActive = 1';
    final maps = await db.query(
      habitsTable,
      where: where,
      orderBy: 'createdAt DESC',
    );
    return maps.map(Habit.fromMap).toList();
  }

  Future<Habit?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query(habitsTable, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Habit.fromMap(maps.first);
  }

  Future<Habit> create(Habit habit) async {
    final db = await _db.database;
    await db.insert(habitsTable, habit.toMap());
    return habit;
  }

  Future<void> update(Habit habit) async {
    final db = await _db.database;
    await db.update(
      habitsTable,
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  Future<void> deactivate(String id) async {
    final db = await _db.database;
    await db.update(
      habitsTable,
      {'isActive': 0, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> archive(String id) async {
    final db = await _db.database;
    await db.update(
      habitsTable,
      {
        'archivedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> unarchive(String id) async {
    final db = await _db.database;
    await db.update(
      habitsTable,
      {'archivedAt': null, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(habitsTable, where: 'id = ?', whereArgs: [id]);
  }

  // Completion operations
  Future<void> toggleCompletion(String habitId, DateTime date) async {
    final habit = await getById(habitId);
    if (habit == null) return;
    final db = await _db.database;
    final updated = _toggleCompletion(habit, date);
    await db.update(
      habitsTable,
      {
        'completions': _encodeCompletions(updated),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<void> setStep(
    String habitId,
    DateTime date,
    String stepId,
    bool checked,
  ) async {
    final habit = await getById(habitId);
    if (habit == null) return;
    final db = await _db.database;
    final updated = _setStep(habit, date, stepId, checked);
    await db.update(
      habitsTable,
      {
        'completions': _encodeCompletions(updated),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<void> addProgress(String habitId, DateTime date, double delta) async {
    final habit = await getById(habitId);
    if (habit == null) return;
    final db = await _db.database;
    final updated = _addProgress(habit, date, delta);
    await db.update(
      habitsTable,
      {
        'completions': _encodeCompletions(updated),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<void> setProgress(String habitId, DateTime date, double value) async {
    final habit = await getById(habitId);
    if (habit == null) return;
    final db = await _db.database;
    final updated = _setProgress(habit, date, value);
    await db.update(
      habitsTable,
      {
        'completions': _encodeCompletions(updated),
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  String _encodeCompletions(Map<String, Completion> completions) => json.encode(
    completions.map((key, value) => MapEntry(key, value.toMap())),
  );

  Map<String, Completion> _toggleCompletion(Habit habit, DateTime date) {
    final completions = Map<String, Completion>.from(habit.completions);
    if (habit.kind == HabitKind.negative) {
      if (date.atMidnight.isBefore(habit.createdAt.atMidnight)) {
        completions.remove(date.dayKey);
      } else if (completions.containsKey(date.dayKey)) {
        // A completion entry marks a relapse; toggling again returns to clean.
        completions.remove(date.dayKey);
      } else {
        completions[date.dayKey] = Completion(
          date: date.dayKey,
          hour: DateTime.now().hour,
          minute: DateTime.now().minute,
          marks: [DateTime.now().hour * 60 + DateTime.now().minute],
        );
      }
    } else {
      if (habit.hasSubsteps) {
        final all = habit.substeps.map((s) => s.id).toSet();
        if (habit.isCompletedOn(date)) {
          completions.remove(date.dayKey);
        } else {
          completions[date.dayKey] = Completion(
            date: date.dayKey,
            count: all.length.toDouble(),
            steps: all,
            hour: DateTime.now().hour,
            minute: DateTime.now().minute,
            marks: [DateTime.now().hour * 60 + DateTime.now().minute],
          );
        }
      } else {
        if (habit.isCompletedOn(date)) {
          completions.remove(date.dayKey);
        } else {
          completions[date.dayKey] = Completion(
            date: date.dayKey,
            count: habit.kind == HabitKind.quantitative
                ? (habit.perDayTarget <= 0 ? 1 : habit.perDayTarget)
                : 1,
            hour: DateTime.now().hour,
            minute: DateTime.now().minute,
            marks: [DateTime.now().hour * 60 + DateTime.now().minute],
          );
        }
      }
    }
    return completions;
  }

  Map<String, Completion> _setStep(
    Habit habit,
    DateTime date,
    String stepId,
    bool checked,
  ) {
    final completions = Map<String, Completion>.from(habit.completions);
    final entry = completions[date.dayKey];
    final steps = {...?entry?.steps};
    if (checked) {
      steps.add(stepId);
    } else {
      steps.remove(stepId);
    }
    final valid = habit.substeps.map((s) => s.id).toSet();
    steps.retainWhere(valid.contains);
    if (steps.isEmpty) {
      completions.remove(date.dayKey);
    } else {
      completions[date.dayKey] = Completion(
        date: date.dayKey,
        count: steps.length.toDouble(),
        steps: steps,
        hour: DateTime.now().hour,
        minute: DateTime.now().minute,
        marks: checked
            ? (entry?.plus(DateTime.now().hour * 60 + DateTime.now().minute) ??
                  [DateTime.now().hour * 60 + DateTime.now().minute])
            : (entry?.marks ?? const []),
      );
    }
    return completions;
  }

  Map<String, Completion> _addProgress(
    Habit habit,
    DateTime date,
    double delta,
  ) {
    final completions = Map<String, Completion>.from(habit.completions);
    final next = _roundAmount((completions[date.dayKey]?.count ?? 0) + delta);
    if (next <= 0) {
      completions.remove(date.dayKey);
    } else {
      completions[date.dayKey] = Completion(
        date: date.dayKey,
        count: next,
        hour: DateTime.now().hour,
        minute: DateTime.now().minute,
        marks: delta > 0
            ? (completions[date.dayKey]?.plus(
                    DateTime.now().hour * 60 + DateTime.now().minute,
                  ) ??
                  [DateTime.now().hour * 60 + DateTime.now().minute])
            : (completions[date.dayKey]?.marks ?? const []),
      );
    }
    return completions;
  }

  Map<String, Completion> _setProgress(
    Habit habit,
    DateTime date,
    double value,
  ) {
    final completions = Map<String, Completion>.from(habit.completions);
    final rounded = _roundAmount(value);
    if (rounded <= 0) {
      completions.remove(date.dayKey);
    } else {
      completions[date.dayKey] = Completion(
        date: date.dayKey,
        count: rounded,
        hour: DateTime.now().hour,
        minute: DateTime.now().minute,
        marks:
            completions[date.dayKey]?.marks ??
            [DateTime.now().hour * 60 + DateTime.now().minute],
      );
    }
    return completions;
  }

  double _roundAmount(double value) {
    if (value < 10) return (value * 10).round() / 10;
    if (value < 100) return value.round().toDouble();
    return value.round().toDouble();
  }
}

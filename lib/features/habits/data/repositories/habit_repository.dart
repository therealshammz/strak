import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/habit.dart';

class HabitRepository {
  final DatabaseService _db;

  HabitRepository(this._db);

  Future<List<Habit>> getAll({bool includeInactive = false}) async {
    final db = await _db.database;
    final where = includeInactive ? null : 'isActive = 1';
    final maps = await db.query(habitsTable, where: where, orderBy: 'createdAt DESC');
    return maps.map(Habit.fromMap).toList();
  }

  Future<Habit?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query(habitsTable, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Habit.fromMap(maps.first);
  }

  Future<Habit> create(String name, {String? description, int colorIndex = 0}) async {
    final db = await _db.database;
    final now = DateTime.now();
    final habit = Habit(
      id: const Uuid().v4(),
      name: name,
      description: description,
      colorIndex: colorIndex,
      createdAt: now,
      updatedAt: now,
    );
    await db.insert(habitsTable, habit.toMap());
    return habit;
  }

  Future<void> update(Habit habit) async {
    final db = await _db.database;
    await db.update(habitsTable, habit.toMap(), where: 'id = ?', whereArgs: [habit.id]);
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

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(habitsTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<HabitCheckin>> getCheckins(String habitId, {int limit = 365}) async {
    final db = await _db.database;
    final maps = await db.query(
      habitCheckinsTable,
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'checkedAt DESC',
      limit: limit,
    );
    return maps.map(HabitCheckin.fromMap).toList();
  }

  Future<List<HabitCheckin>> getCheckinsForDateRange(
    String habitId,
    DateTime start,
    DateTime end,
  ) async {
    final db = await _db.database;
    final maps = await db.query(
      habitCheckinsTable,
      where: 'habitId = ? AND checkedAt >= ? AND checkedAt < ?',
      whereArgs: [habitId, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'checkedAt DESC',
    );
    return maps.map(HabitCheckin.fromMap).toList();
  }

  Future<bool> hasCheckedInToday(String habitId) async {
    final db = await _db.database;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final maps = await db.query(
      habitCheckinsTable,
      where: 'habitId = ? AND checkedAt >= ? AND checkedAt <= ?',
      whereArgs: [habitId, todayStart.toIso8601String(), todayEnd.toIso8601String()],
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  Future<HabitCheckin?> getTodayCheckin(String habitId) async {
    final db = await _db.database;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final maps = await db.query(
      habitCheckinsTable,
      where: 'habitId = ? AND checkedAt >= ? AND checkedAt <= ?',
      whereArgs: [habitId, todayStart.toIso8601String(), todayEnd.toIso8601String()],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return HabitCheckin.fromMap(maps.first);
  }

  Future<HabitCheckin> checkin(String habitId, CheckinType type, {String? notes}) async {
    final alreadyChecked = await hasCheckedInToday(habitId);
    if (alreadyChecked) {
      throw StateError('Already checked in today');
    }
    final db = await _db.database;
    final checkin = HabitCheckin(
      id: const Uuid().v4(),
      habitId: habitId,
      type: type,
      checkedAt: DateTime.now(),
      notes: notes,
    );
    await db.insert(habitCheckinsTable, checkin.toMap());
    return checkin;
  }

  Future<int> getCurrentStreak(String habitId) async {
    final checkins = await getCheckins(habitId);
    if (checkins.isEmpty) return 0;
    int streak = 0;
    DateTime? expectedDate;
    for (final checkin in checkins) {
      if (checkin.type == CheckinType.relapse) break;
      final checkinDate = DateTime(
        checkin.checkedAt.year, checkin.checkedAt.month, checkin.checkedAt.day,
      );
      if (expectedDate == null) {
        expectedDate = checkinDate;
        streak = 1;
      } else {
        final diff = expectedDate.difference(checkinDate).inDays;
        if (diff == 1) {
          streak++;
          expectedDate = checkinDate;
        } else if (diff == 0) {
          continue;
        } else {
          break;
        }
      }
    }
    return streak;
  }

  Future<int> getLongestStreak(String habitId) async {
    final checkins = await getCheckins(habitId);
    if (checkins.isEmpty) return 0;
    int longestStreak = 0;
    int currentStreak = 0;
    DateTime? lastDate;
    final reversed = List<HabitCheckin>.from(checkins).reversed.toList();
    for (final checkin in reversed) {
      final date = DateTime(
        checkin.checkedAt.year, checkin.checkedAt.month, checkin.checkedAt.day,
      );
      if (checkin.type == CheckinType.relapse) {
        longestStreak = longestStreak > currentStreak ? longestStreak : currentStreak;
        currentStreak = 0;
        lastDate = null;
        continue;
      }
      if (lastDate == null) {
        currentStreak = 1;
      } else {
        final diff = date.difference(lastDate).inDays;
        if (diff == 1) {
          currentStreak++;
        } else if (diff > 1) {
          longestStreak = longestStreak > currentStreak ? longestStreak : currentStreak;
          currentStreak = 1;
        }
      }
      lastDate = date;
    }
    longestStreak = longestStreak > currentStreak ? longestStreak : currentStreak;
    return longestStreak;
  }

  Future<int> getRelapseCount(String habitId) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $habitCheckinsTable WHERE habitId = ? AND type = 1',
      [habitId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}

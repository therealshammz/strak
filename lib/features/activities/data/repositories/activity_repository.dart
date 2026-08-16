import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/activity.dart';

export '../../domain/entities/activity.dart';
export '../../domain/entities/subtask.dart';
export '../../domain/entities/completion.dart';
export '../../domain/entities/category.dart';

class ActivityRepository {
  final DatabaseService _db;

  ActivityRepository(this._db);

  Future<List<Activity>> getAll({bool includeArchived = false}) async {
    final db = await _db.database;
    final where = includeArchived ? null : 'isArchived = 0';
    final maps = await db.query(activitiesTable, where: where, orderBy: 'createdAt DESC');
    return maps.map(Activity.fromMap).toList();
  }

  Future<Activity?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query(activitiesTable, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Activity.fromMap(maps.first);
  }

  Future<List<Activity>> getByCategory(String categoryId) async {
    final db = await _db.database;
    final maps = await db.query(
      activitiesTable,
      where: 'categoryId = ? AND isArchived = 0',
      whereArgs: [categoryId],
      orderBy: 'createdAt DESC',
    );
    return maps.map(Activity.fromMap).toList();
  }

  Future<List<Activity>> getOverdue() async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final maps = await db.rawQuery('''
      SELECT a.* FROM $activitiesTable a
      WHERE a.isArchived = 0
      AND a.deadline IS NOT NULL
      AND a.deadline < ?
      ORDER BY a.deadline ASC
    ''', [now]);
    return maps.map(Activity.fromMap).toList();
  }

  Future<Activity> create(Activity activity) async {
    final db = await _db.database;
    await db.insert(activitiesTable, activity.toMap());
    return activity;
  }

  Future<void> update(Activity activity) async {
    final db = await _db.database;
    await db.update(
      activitiesTable,
      activity.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  Future<void> archive(String id) async {
    final db = await _db.database;
    await db.update(
      activitiesTable,
      {'isArchived': 1, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> unarchive(String id) async {
    final db = await _db.database;
    await db.update(
      activitiesTable,
      {'isArchived': 0, 'updatedAt': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(activitiesTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<Activity> duplicate(Activity activity) async {
    final newActivity = Activity(
      id: const Uuid().v4(),
      title: '${activity.title} (copy)',
      description: activity.description,
      categoryId: activity.categoryId,
      priority: activity.priority,
      plannedDuration: activity.plannedDuration,
      recurrenceType: activity.recurrenceType,
      recurrenceDays: activity.recurrenceDays,
      completionType: activity.completionType,
      notes: activity.notes,
      reminderMinutesBefore: activity.reminderMinutesBefore,
      hasReminder: activity.hasReminder,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return create(newActivity);
  }

  Future<int> getCompletedCount({DateTime? date}) async {
    final db = await _db.database;
    final targetDate = date ?? DateTime.now();
    final dateStr = DateTime(targetDate.year, targetDate.month, targetDate.day).toIso8601String();
    final nextDay = DateTime(targetDate.year, targetDate.month, targetDate.day + 1).toIso8601String();
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $completionsTable WHERE completedAt >= ? AND completedAt < ?',
      [dateStr, nextDay],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Activity>> search(String query) async {
    final db = await _db.database;
    final maps = await db.query(
      activitiesTable,
      where: 'isArchived = 0 AND (title LIKE ? OR description LIKE ? OR notes LIKE ?)',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'createdAt DESC',
    );
    return maps.map(Activity.fromMap).toList();
  }

  Future<int> getTotalActiveCount() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM $activitiesTable WHERE isArchived = 0',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }
}

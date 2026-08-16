import 'package:uuid/uuid.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/completion.dart';
import '../../domain/entities/activity.dart';

class CompletionRepository {
  final DatabaseService _db;

  CompletionRepository(this._db);

  Future<Completion> recordCompletion({
    required String activityId,
    required CompletionType completionType,
    double partialProgress = 1.0,
    Duration actualDuration = Duration.zero,
    Duration plannedDuration = Duration.zero,
    DateTime? plannedStartTime,
    DateTime? actualStartTime,
    DateTime? deadline,
    double procrastinationScore = 0.0,
  }) async {
    final db = await _db.database;
    final completion = Completion(
      id: const Uuid().v4(),
      activityId: activityId,
      completedAt: DateTime.now(),
      completionType: completionType,
      partialProgress: partialProgress,
      actualDuration: actualDuration,
      plannedDuration: plannedDuration,
      plannedStartTime: plannedStartTime,
      actualStartTime: actualStartTime,
      deadline: deadline,
      procrastinationScore: procrastinationScore,
    );
    await db.insert(completionsTable, completion.toMap());
    return completion;
  }

  Future<List<Completion>> getAll() async {
    final db = await _db.database;
    final maps = await db.query(completionsTable, orderBy: 'completedAt DESC');
    return maps.map(Completion.fromMap).toList();
  }

  Future<List<Completion>> getByActivity(String activityId) async {
    final db = await _db.database;
    final maps = await db.query(
      completionsTable,
      where: 'activityId = ?',
      whereArgs: [activityId],
      orderBy: 'completedAt DESC',
    );
    return maps.map(Completion.fromMap).toList();
  }

  Future<List<Completion>> getForDateRange(DateTime start, DateTime end) async {
    final db = await _db.database;
    final maps = await db.query(
      completionsTable,
      where: 'completedAt >= ? AND completedAt < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'completedAt DESC',
    );
    return maps.map(Completion.fromMap).toList();
  }

  Future<List<Completion>> getToday() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return getForDateRange(today, tomorrow);
  }

  Future<double> getOverallCompletionRate() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT AVG(partialProgress) as avgProgress FROM $completionsTable',
    );
    return (result.first['avgProgress'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getAverageProcrastinationScore() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT AVG(procrastinationScore) as avgScore FROM $completionsTable',
    );
    return (result.first['avgScore'] as num?)?.toDouble() ?? 0.0;
  }

  Future<Completion?> getTodayCompletionForActivity(String activityId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final db = await _db.database;
    final maps = await db.query(
      completionsTable,
      where: 'activityId = ? AND completedAt >= ? AND completedAt < ?',
      whereArgs: [activityId, today.toIso8601String(), tomorrow.toIso8601String()],
      orderBy: 'completedAt DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Completion.fromMap(maps.first);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(completionsTable, where: 'id = ?', whereArgs: [id]);
  }
}

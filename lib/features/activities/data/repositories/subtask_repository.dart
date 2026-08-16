import 'package:uuid/uuid.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/subtask.dart';

class SubtaskRepository {
  final DatabaseService _db;

  SubtaskRepository(this._db);

  Future<List<Subtask>> getByActivity(String activityId) async {
    final db = await _db.database;
    final maps = await db.query(
      subtasksTable,
      where: 'activityId = ?',
      whereArgs: [activityId],
      orderBy: 'sortOrder ASC',
    );
    return maps.map(Subtask.fromMap).toList();
  }

  Future<Subtask> create(String activityId, String title) async {
    final db = await _db.database;
    final subtask = Subtask(
      id: const Uuid().v4(),
      activityId: activityId,
      title: title,
      createdAt: DateTime.now(),
    );
    await db.insert(subtasksTable, subtask.toMap());
    return subtask;
  }

  Future<void> toggleComplete(String id, bool isCompleted) async {
    final db = await _db.database;
    await db.update(
      subtasksTable,
      {'isCompleted': isCompleted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> update(Subtask subtask) async {
    final db = await _db.database;
    await db.update(subtasksTable, subtask.toMap(), where: 'id = ?', whereArgs: [subtask.id]);
  }

  Future<void> reorder(List<String> orderedIds) async {
    final db = await _db.database;
    final batch = db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(subtasksTable, {'sortOrder': i}, where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(subtasksTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteByActivity(String activityId) async {
    final db = await _db.database;
    await db.delete(subtasksTable, where: 'activityId = ?', whereArgs: [activityId]);
  }

  Future<double> getProgress(String activityId) async {
    final subtasks = await getByActivity(activityId);
    if (subtasks.isEmpty) return 0;
    final completed = subtasks.where((s) => s.isCompleted).length;
    return completed / subtasks.length;
  }
}

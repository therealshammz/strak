import 'package:uuid/uuid.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/focus_session.dart';

class FocusSessionRepository {
  final DatabaseService _db;

  FocusSessionRepository(this._db);

  Future<List<FocusSession>> getAll() async {
    final db = await _db.database;
    final maps = await db.query(
      focusSessionsTable,
      orderBy: 'startedAt DESC',
    );
    return maps.map(FocusSession.fromMap).toList();
  }

  Future<List<FocusSession>> getByHabit(String habitId) async {
    final db = await _db.database;
    final maps = await db.query(
      focusSessionsTable,
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'startedAt DESC',
    );
    return maps.map(FocusSession.fromMap).toList();
  }

  Future<FocusSession> create({
    required String habitId,
    required int targetMinutes,
    required DateTime startedAt,
  }) async {
    final db = await _db.database;
    final session = FocusSession(
      id: const Uuid().v4(),
      habitId: habitId,
      targetMinutes: targetMinutes,
      seconds: 0,
      completed: false,
      startedAt: startedAt,
    );
    await db.insert(focusSessionsTable, session.toMap());
    return session;
  }

  Future<void> update(FocusSession session) async {
    final db = await _db.database;
    await db.update(
      focusSessionsTable,
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<FocusSession?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query(
      focusSessionsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return FocusSession.fromMap(maps.first);
  }

  Future<void> updateSeconds(String id, int seconds, {bool completed = false}) async {
    final db = await _db.database;
    await db.update(
      focusSessionsTable,
      {'seconds': seconds, 'completed': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(focusSessionsTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteByHabit(String habitId) async {
    final db = await _db.database;
    await db.delete(focusSessionsTable, where: 'habitId = ?', whereArgs: [habitId]);
  }
}

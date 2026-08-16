import 'package:uuid/uuid.dart';
import '../../../../core/database/database_service.dart';
import '../../../activities/domain/entities/timer_session.dart';

class TimerSessionRepository {
  final DatabaseService _db;

  TimerSessionRepository(this._db);

  Future<TimerSession> startSession(String activityId, Duration plannedDuration) async {
    final db = await _db.database;
    final session = TimerSession(
      id: const Uuid().v4(),
      activityId: activityId,
      actualStartTime: DateTime.now(),
      plannedDuration: plannedDuration,
      actualDuration: Duration.zero,
    );
    await db.insert(timerSessionsTable, session.toMap());
    return session;
  }

  Future<void> completeSession(String sessionId, Duration actualDuration) async {
    final db = await _db.database;
    await db.update(
      timerSessionsTable,
      {
        'actualEndTime': DateTime.now().toIso8601String(),
        'actualDurationMinutes': actualDuration.inMinutes,
        'isCompleted': 1,
      },
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> stopSession(String sessionId, Duration actualDuration) async {
    final db = await _db.database;
    await db.update(
      timerSessionsTable,
      {
        'actualEndTime': DateTime.now().toIso8601String(),
        'actualDurationMinutes': actualDuration.inMinutes,
        'isCompleted': 0,
      },
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<List<TimerSession>> getByActivity(String activityId) async {
    final db = await _db.database;
    final maps = await db.query(
      timerSessionsTable,
      where: 'activityId = ?',
      whereArgs: [activityId],
      orderBy: 'actualStartTime DESC',
    );
    return maps.map(TimerSession.fromMap).toList();
  }

  Future<List<TimerSession>> getTodaySessions() async {
    final db = await _db.database;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).toIso8601String();
    final tomorrow = DateTime(now.year, now.month, now.day + 1).toIso8601String();
    final maps = await db.query(
      timerSessionsTable,
      where: 'actualStartTime >= ? AND actualStartTime < ?',
      whereArgs: [today, tomorrow],
      orderBy: 'actualStartTime DESC',
    );
    return maps.map(TimerSession.fromMap).toList();
  }

  Future<Duration> getTotalFocusTimeToday() async {
    final sessions = await getTodaySessions();
    var total = Duration.zero;
    for (final s in sessions) {
      total += s.actualDuration;
    }
    return total;
  }

  Future<Duration> getTotalFocusTimeForPeriod(DateTime start, DateTime end) async {
    final db = await _db.database;
    final maps = await db.query(
      timerSessionsTable,
      where: 'actualStartTime >= ? AND actualStartTime < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
    );
    var total = Duration.zero;
    for (final map in maps) {
      total += Duration(minutes: map['actualDurationMinutes'] as int);
    }
    return total;
  }
}

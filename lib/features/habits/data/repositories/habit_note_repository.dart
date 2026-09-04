import 'package:uuid/uuid.dart';
import '../../../../core/database/database_service.dart';
import '../../domain/entities/habit_note.dart';

class HabitNoteRepository {
  final DatabaseService _db;

  HabitNoteRepository(this._db);

  Future<List<HabitNote>> getByHabit(String habitId) async {
    final db = await _db.database;
    final maps = await db.query(
      habitNotesTable,
      where: 'habitId = ?',
      whereArgs: [habitId],
      orderBy: 'createdAt DESC',
    );
    return maps.map(HabitNote.fromMap).toList();
  }

  Future<List<HabitNote>> getByDate(String habitId, String date) async {
    final db = await _db.database;
    final maps = await db.query(
      habitNotesTable,
      where: 'habitId = ? AND date = ?',
      whereArgs: [habitId, date],
      orderBy: 'createdAt DESC',
    );
    return maps.map(HabitNote.fromMap).toList();
  }

  Future<HabitNote> create({
    required String habitId,
    required String date,
    required NoteType type,
    required String text,
    int? minutes,
    List<String> photos = const [],
  }) async {
    final db = await _db.database;
    final note = HabitNote(
      id: const Uuid().v4(),
      habitId: habitId,
      date: date,
      type: type,
      text: text,
      minutes: minutes,
      photos: photos,
      createdAt: DateTime.now(),
    );
    await db.insert(habitNotesTable, note.toMap());
    return note;
  }

  Future<void> update(HabitNote note) async {
    final db = await _db.database;
    await db.update(
      habitNotesTable,
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete(habitNotesTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteByHabit(String habitId) async {
    final db = await _db.database;
    await db.delete(habitNotesTable, where: 'habitId = ?', whereArgs: [habitId]);
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:activity_tracker/core/database/database_service.dart';
import 'package:activity_tracker/features/export/providers/backup_service.dart';
import 'package:activity_tracker/features/export/providers/export_service.dart';
import 'package:activity_tracker/features/focus/data/repositories/focus_session_repository.dart';
import 'package:activity_tracker/features/habits/data/repositories/habit_note_repository.dart';
import 'package:activity_tracker/features/habits/data/repositories/habit_repository.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit_note.dart';

Future<String> _dbPath() async {
  return p.join(await databaseFactory.getDatabasesPath(), dbName);
}

Habit _habit({String id = 'h1'}) {
  final now = DateTime(2026, 8, 1, 9);
  return Habit(
    id: id,
    name: 'Read',
    description: 'Daily reading',
    category: 'Study',
    colorIndex: 3,
    createdAt: now,
    updatedAt: now,
    scheduleWeekdays: const [1, 3, 5],
    restDays: const [6, 7],
    substeps: [
      Substep(id: 's1', title: 'Chapter 1', sortOrder: 0, createdAt: now),
      Substep(id: 's2', title: 'Chapter 2', sortOrder: 1, createdAt: now),
    ],
    reminders: const [
      Reminder(id: 'r1', hour: 9, minute: 0, days: [1, 3, 5]),
    ],
    completions: {
      '2026-08-01': const Completion(
        date: '2026-08-01',
        count: 1,
        hour: 9,
        minute: 30,
        steps: {'s1', 's2'},
      ),
    },
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseService().close();
    final path = await _dbPath();
    await databaseFactory.deleteDatabase(path);
  });

  test('habit structured fields survive a sqlite round trip', () async {
    final repo = HabitRepository(DatabaseService());
    await repo.create(_habit());

    final loaded = (await repo.getById('h1'))!;
    expect(loaded.name, 'Read');
    expect(loaded.scheduleWeekdays, [1, 3, 5]);
    expect(loaded.restDays, [6, 7]);
    expect(loaded.substeps.map((s) => s.id), ['s1', 's2']);
    expect(loaded.reminders.single.id, 'r1');
    expect(loaded.reminders.single.days, [1, 3, 5]);
    expect(loaded.completions['2026-08-01']!.hour, 9);
    expect(loaded.completions['2026-08-01']!.steps, {'s1', 's2'});
    expect(loaded.isCompletedOn(DateTime(2026, 8, 1)), isTrue);
  });

  test('habit notes with photos persist through sqlite', () async {
    await HabitRepository(DatabaseService()).create(_habit());
    final notes = HabitNoteRepository(DatabaseService());
    final note = await notes.create(
      habitId: 'h1',
      date: '2026-08-01',
      type: NoteType.note,
      text: 'Great chapter',
      minutes: 30,
      photos: const ['a.jpg', 'b.jpg'],
    );

    final loaded = await notes.getByHabit('h1');
    expect(loaded, hasLength(1));
    expect(loaded.single.id, note.id);
    expect(loaded.single.photos, ['a.jpg', 'b.jpg']);
    expect(loaded.single.minutes, 30);
  });

  test('focus sessions persist completion state through sqlite', () async {
    await HabitRepository(DatabaseService()).create(_habit());
    final sessions = FocusSessionRepository(DatabaseService());
    final session = await sessions.create(
      habitId: 'h1',
      targetMinutes: 25,
      startedAt: DateTime(2026, 8, 1, 9),
    );

    await sessions.updateSeconds(session.id, 1500, completed: true);
    final loaded = await sessions.getById(session.id);
    expect(loaded, isNotNull);
    expect(loaded!.completed, isTrue);
    expect(loaded.seconds, 1500);
  });

  test('backup JSON restores habits, notes and focus sessions', () async {
    final habits = HabitRepository(DatabaseService());
    await habits.create(_habit());
    await HabitNoteRepository(DatabaseService()).create(
      habitId: 'h1',
      date: '2026-08-01',
      type: NoteType.note,
      text: 'note',
      photos: const ['a.jpg'],
    );
    final session = await FocusSessionRepository(DatabaseService()).create(
      habitId: 'h1',
      targetMinutes: 25,
      startedAt: DateTime(2026, 8, 1, 9),
    );
    await FocusSessionRepository(
      DatabaseService(),
    ).updateSeconds(session.id, 1500, completed: true);

    final backup = BackupService(ExportService(DatabaseService()));
    final raw = await backup.createBackupJson();
    final data = BackupService.parse(raw);
    expect(data.habits, hasLength(1));
    expect(data.notes, hasLength(1));
    expect(data.focus, hasLength(1));

    // Wipe the habit (children cascade) and restore.
    await habits.delete('h1');
    expect(await habits.getById('h1'), isNull);

    await backup.restore(data);

    final restored = (await habits.getById('h1'))!;
    expect(restored.scheduleWeekdays, [1, 3, 5]);
    expect(restored.completions['2026-08-01']!.steps, {'s1', 's2'});
    expect(
      await HabitNoteRepository(DatabaseService()).getByHabit('h1'),
      hasLength(1),
    );
    final focus = await FocusSessionRepository(
      DatabaseService(),
    ).getByHabit('h1');
    expect(focus, hasLength(1));
    expect(focus.single.completed, isTrue);
  });
}

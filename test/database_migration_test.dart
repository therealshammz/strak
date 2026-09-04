import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:activity_tracker/core/database/database_service.dart';

/// Recreates a legacy schema for migration testing.
///
/// The CREATE TABLE statements are copied verbatim from
/// `lib/core/database/database_service.dart` `_onCreate`, with the
/// differences the migrations introduce:
///   * v1: `activities` lacks `isPreset`, `reminderMinutesBefore` and
///     `hasReminder` (added by the v2 migration), and the
///     `daily_summaries` table is absent (added by the v3 migration).
///   * v2: `activities` includes the three new columns.
///   * v3: additionally includes `daily_summaries`.
Future<void> _createLegacySchema(Database db, {required int version}) async {
  await db.execute('''
    CREATE TABLE categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      colorIndex INTEGER DEFAULT 0,
      sortOrder INTEGER DEFAULT 0,
      isDefault INTEGER DEFAULT 0,
      createdAt TEXT NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE activities (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT DEFAULT '',
      categoryId TEXT NOT NULL,
      priority INTEGER DEFAULT 1,
      plannedDurationMinutes INTEGER DEFAULT 60,
      plannedStartTime TEXT,
      deadline TEXT,
      recurrenceType INTEGER DEFAULT 0,
      recurrenceDays TEXT DEFAULT '[]',
      completionType INTEGER DEFAULT 0,
      isArchived INTEGER DEFAULT 0,
      ${version >= 2 ? 'isPreset INTEGER DEFAULT 0,\n      reminderMinutesBefore INTEGER DEFAULT 15,\n      hasReminder INTEGER DEFAULT 0,' : ''}
      notes TEXT,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL,
      FOREIGN KEY (categoryId) REFERENCES categories(id)
    )
  ''');

  await db.execute('''
    CREATE TABLE subtasks (
      id TEXT PRIMARY KEY,
      activityId TEXT NOT NULL,
      title TEXT NOT NULL,
      isCompleted INTEGER DEFAULT 0,
      sortOrder INTEGER DEFAULT 0,
      createdAt TEXT NOT NULL,
      FOREIGN KEY (activityId) REFERENCES activities(id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE TABLE timer_sessions (
      id TEXT PRIMARY KEY,
      activityId TEXT NOT NULL,
      actualStartTime TEXT NOT NULL,
      actualEndTime TEXT,
      plannedDurationMinutes INTEGER NOT NULL,
      actualDurationMinutes INTEGER DEFAULT 0,
      isCompleted INTEGER DEFAULT 0,
      sessionNumber INTEGER DEFAULT 1,
      FOREIGN KEY (activityId) REFERENCES activities(id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE TABLE completions (
      id TEXT PRIMARY KEY,
      activityId TEXT NOT NULL,
      completedAt TEXT NOT NULL,
      completionType INTEGER DEFAULT 0,
      partialProgress REAL DEFAULT 1.0,
      actualDurationMinutes INTEGER DEFAULT 0,
      plannedDurationMinutes INTEGER DEFAULT 0,
      plannedStartTime TEXT,
      actualStartTime TEXT,
      deadline TEXT,
      procrastinationScore REAL DEFAULT 0.0,
      notes TEXT,
      FOREIGN KEY (activityId) REFERENCES activities(id) ON DELETE CASCADE
    )
  ''');

  await db.execute('''
    CREATE TABLE habits (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      iconName TEXT,
      colorIndex INTEGER DEFAULT 0,
      isActive INTEGER DEFAULT 1,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE habit_checkins (
      id TEXT PRIMARY KEY,
      habitId TEXT NOT NULL,
      type INTEGER DEFAULT 0,
      checkedAt TEXT NOT NULL,
      notes TEXT,
      FOREIGN KEY (habitId) REFERENCES habits(id) ON DELETE CASCADE
    )
  ''');

  if (version >= 3) {
    await db.execute('''
      CREATE TABLE daily_summaries (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL UNIQUE,
        totalPlannedMinutes INTEGER DEFAULT 0,
        totalActualMinutes INTEGER DEFAULT 0,
        activitiesCompleted INTEGER DEFAULT 0,
        activitiesPlanned INTEGER DEFAULT 0,
        procrastinationScore REAL DEFAULT 0.0,
        productivityScore REAL DEFAULT 0.0
      )
    ''');
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    // Close any cached connection and wipe the database file so each
    // test starts from a clean state.
    await DatabaseService().close();
    final path = await _dbPath();
    await databaseFactory.deleteDatabase(path);
  });

  test('upgrades a v1 database to the current version', () async {
    final path = await _dbPath();
    final oldDb = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await _createLegacySchema(db, version: 1);
        },
      ),
    );

    await oldDb.insert(categoriesTable, {
      'id': 'v1_cat',
      'name': 'Legacy Category',
      'colorIndex': 0,
      'sortOrder': 0,
      'isDefault': 1,
      'createdAt': '2025-01-01T00:00:00.000',
    });
    await oldDb.insert(activitiesTable, {
      'id': 'v1_act',
      'title': 'Legacy activity',
      'description': '',
      'categoryId': 'v1_cat',
      'priority': 1,
      'plannedDurationMinutes': 30,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': 0,
      'recurrenceDays': '[]',
      'completionType': 0,
      'isArchived': 0,
      'notes': null,
      'createdAt': '2025-01-01T00:00:00.000',
      'updatedAt': '2025-01-01T00:00:00.000',
    });
    await oldDb.insert(completionsTable, {
      'id': 'v1_comp',
      'activityId': 'v1_act',
      'completedAt': '2025-01-02T00:00:00.000',
      'completionType': 0,
      'partialProgress': 1.0,
      'actualDurationMinutes': 30,
      'plannedDurationMinutes': 30,
      'plannedStartTime': null,
      'actualStartTime': null,
      'deadline': null,
      'procrastinationScore': 0.0,
      'notes': null,
    });
    await oldDb.insert(habitsTable, {
      'id': 'v1_habit',
      'name': 'Legacy habit',
      'description': null,
      'iconName': null,
      'colorIndex': 0,
      'isActive': 1,
      'createdAt': '2025-01-01T00:00:00.000',
      'updatedAt': '2025-01-01T00:00:00.000',
    });
    await oldDb.close();

    final service = DatabaseService();
    final db = await service.database;

    expect(await db.getVersion(), dbVersion);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final tableNames = tables.map((row) => row['name'] as String).toSet();
    expect(
      tableNames.containsAll([
        activitiesTable,
        categoriesTable,
        subtasksTable,
        timerSessionsTable,
        completionsTable,
        habitsTable,
        habitCheckinsTable,
        habitNotesTable,
        focusSessionsTable,
        dailySummariesTable,
      ]),
      isTrue,
      reason: 'expected all tables to exist after migration',
    );

    // Existing rows must survive the upgrade.
    final category = (await db.query(
      categoriesTable,
      where: 'id = ?',
      whereArgs: ['v1_cat'],
    )).single;
    expect(category['name'], 'Legacy Category');

    // v2 columns are added with their defaults.
    final activity = (await db.query(
      activitiesTable,
      where: 'id = ?',
      whereArgs: ['v1_act'],
    )).single;
    expect(activity['title'], 'Legacy activity');
    expect(activity['isPreset'], 0);
    expect(activity['reminderMinutesBefore'], 15);
    expect(activity['hasReminder'], 0);

    final completion = (await db.query(
      completionsTable,
      where: 'id = ?',
      whereArgs: ['v1_comp'],
    )).single;
    expect(completion['procrastinationScore'], 0.0);

    // The v4 migration seeds student presets.
    final presetCount = (await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $activitiesTable WHERE isPreset = 1',
    )).single['c'] as int;
    expect(presetCount, 10);

    // v5 migration adds habit columns
    final habit = (await db.query(
      habitsTable,
      where: 'id = ?',
      whereArgs: ['v1_habit'],
    )).single;
    expect(habit['name'], 'Legacy habit');
    expect(habit['kind'], 0); // default HabitKind.positive

    // v6 migration creates habit_notes and focus_sessions tables
    expect(tableNames.contains(habitNotesTable), isTrue);
    expect(tableNames.contains(focusSessionsTable), isTrue);

    await service.close();
  });

  test('upgrades a v3 database to the current version', () async {
    final path = await _dbPath();
    final oldDb = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, version) async {
          await _createLegacySchema(db, version: 3);
        },
      ),
    );

    await oldDb.insert(habitsTable, {
      'id': 'v3_habit',
      'name': 'Legacy habit',
      'description': null,
      'iconName': null,
      'colorIndex': 0,
      'isActive': 1,
      'createdAt': '2025-02-01T00:00:00.000',
      'updatedAt': '2025-02-01T00:00:00.000',
    });
    await oldDb.close();

    final service = DatabaseService();
    final db = await service.database;

    expect(await db.getVersion(), dbVersion);

    final habit = (await db.query(
      habitsTable,
      where: 'id = ?',
      whereArgs: ['v3_habit'],
    )).single;
    expect(habit['name'], 'Legacy habit');

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final tableNames = tables.map((row) => row['name'] as String).toSet();
    expect(tableNames.contains(dailySummariesTable), isTrue);

    final presetCount = (await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $activitiesTable WHERE isPreset = 1',
    )).single['c'] as int;
    expect(presetCount, 10);

    await service.close();
  });

  test('creates a fresh database at the current version with seed data', () async {
    final service = DatabaseService();
    final db = await service.database;

    expect(await db.getVersion(), dbVersion);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final tableNames = tables.map((row) => row['name'] as String).toSet();
    expect(
      tableNames.containsAll([
        activitiesTable,
        categoriesTable,
        subtasksTable,
        timerSessionsTable,
        completionsTable,
        habitsTable,
        habitCheckinsTable,
        habitNotesTable,
        focusSessionsTable,
        dailySummariesTable,
      ]),
      isTrue,
    );

    final categoryCount = (await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $categoriesTable',
    )).single['c'] as int;
    expect(categoryCount, 6);

    final presetCount = (await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $activitiesTable WHERE isPreset = 1',
    )).single['c'] as int;
    expect(presetCount, 10);

    await service.close();
  });
}

Future<String> _dbPath() async {
  return p.join(await databaseFactory.getDatabasesPath(), dbName);
}

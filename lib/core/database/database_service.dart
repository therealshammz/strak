import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

import 'package:activity_tracker/features/activities/data/datasources/student_presets.dart';

const String dbName = 'activity_tracker.db';
const int dbVersion = 4;

const String activitiesTable = 'activities';
const String categoriesTable = 'categories';
const String subtasksTable = 'subtasks';
const String timerSessionsTable = 'timer_sessions';
const String completionsTable = 'completions';
const String habitsTable = 'habits';
const String habitCheckinsTable = 'habit_checkins';
const String dailySummariesTable = 'daily_summaries';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, dbName);
    return await openDatabase(
      path,
      version: dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $categoriesTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        colorIndex INTEGER DEFAULT 0,
        sortOrder INTEGER DEFAULT 0,
        isDefault INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $activitiesTable (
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
        isPreset INTEGER DEFAULT 0,
        notes TEXT,
        reminderMinutesBefore INTEGER DEFAULT 15,
        hasReminder INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (categoryId) REFERENCES $categoriesTable(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE $subtasksTable (
        id TEXT PRIMARY KEY,
        activityId TEXT NOT NULL,
        title TEXT NOT NULL,
        isCompleted INTEGER DEFAULT 0,
        sortOrder INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (activityId) REFERENCES $activitiesTable(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $timerSessionsTable (
        id TEXT PRIMARY KEY,
        activityId TEXT NOT NULL,
        actualStartTime TEXT NOT NULL,
        actualEndTime TEXT,
        plannedDurationMinutes INTEGER NOT NULL,
        actualDurationMinutes INTEGER DEFAULT 0,
        isCompleted INTEGER DEFAULT 0,
        sessionNumber INTEGER DEFAULT 1,
        FOREIGN KEY (activityId) REFERENCES $activitiesTable(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $completionsTable (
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
        FOREIGN KEY (activityId) REFERENCES $activitiesTable(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $habitsTable (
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
      CREATE TABLE $habitCheckinsTable (
        id TEXT PRIMARY KEY,
        habitId TEXT NOT NULL,
        type INTEGER DEFAULT 0,
        checkedAt TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (habitId) REFERENCES $habitsTable(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $dailySummariesTable (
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

    // Indexes
    await db.execute('CREATE INDEX idx_activities_category ON $activitiesTable(categoryId)');
    await db.execute('CREATE INDEX idx_activities_archived ON $activitiesTable(isArchived)');
    await db.execute('CREATE INDEX idx_activities_deadline ON $activitiesTable(deadline)');
    await db.execute('CREATE INDEX idx_subtasks_activity ON $subtasksTable(activityId)');
    await db.execute('CREATE INDEX idx_timer_activity ON $timerSessionsTable(activityId)');
    await db.execute('CREATE INDEX idx_completions_activity ON $completionsTable(activityId)');
    await db.execute('CREATE INDEX idx_completions_date ON $completionsTable(completedAt)');
    await db.execute('CREATE INDEX idx_habit_checkins ON $habitCheckinsTable(habitId)');
    await db.execute('CREATE INDEX idx_daily_summaries_date ON $dailySummariesTable(date)');

    await _insertDefaultCategories(db);
    await _seedStudentPresets(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $activitiesTable ADD COLUMN isPreset INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE $activitiesTable ADD COLUMN reminderMinutesBefore INTEGER DEFAULT 15');
      await db.execute('ALTER TABLE $activitiesTable ADD COLUMN hasReminder INTEGER DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $dailySummariesTable (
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
      await db.execute('CREATE INDEX IF NOT EXISTS idx_daily_summaries_date ON $dailySummariesTable(date)');
    }
    if (oldVersion < 4) {
      await _insertDefaultCategories(db);
      await _seedStudentPresets(db);
    }
  }

  static const List<String> _defaultCategories = [
    'Work', 'Study', 'Exercise', 'Health', 'Personal', 'Creative',
  ];

  Future<void> _insertDefaultCategories(Database db) async {
    final existingIds = (await db.query(categoriesTable, columns: ['id']))
        .map((row) => row['id'] as String)
        .toSet();
    final now = DateTime.now().toIso8601String();
    for (var i = 0; i < _defaultCategories.length; i++) {
      final id = 'cat_${_defaultCategories[i].toLowerCase()}';
      if (existingIds.contains(id)) continue;
      await db.insert(categoriesTable, {
        'id': id,
        'name': _defaultCategories[i],
        'colorIndex': i,
        'sortOrder': i,
        'isDefault': 1,
        'createdAt': now,
      });
    }
  }

  /// Seeds the 10 student-oriented activity presets on first launch.
  ///
  /// Safe to call multiple times — skips insertion if any preset rows
  /// already exist (detected via the `isPreset = 1` flag).
  Future<void> _seedStudentPresets(Database db) async {
    final result = await db.query(
      activitiesTable,
      columns: ['id'],
      where: 'isPreset = ?',
      whereArgs: [1],
      limit: 1,
    );
    if (result.isNotEmpty) return;

    final presets = buildStudentPresets(DateTime.now());
    for (final preset in presets) {
      await db.insert(activitiesTable, preset);
    }
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  Future<void> resetStatistics() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(completionsTable);
      await txn.delete(timerSessionsTable);
      await txn.delete(habitCheckinsTable);
    });
  }
}

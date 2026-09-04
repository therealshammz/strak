import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/database_service.dart';

class ExportService {
  final DatabaseService _db;

  ExportService(this._db);

  Future<void> exportCSV() async {
    final db = await _db.database;

    final activities = await db.query(activitiesTable, orderBy: 'createdAt DESC');
    final completions = await db.query(completionsTable, orderBy: 'completedAt DESC');
    final habits = await db.query(habitsTable);

    final csvString = buildCsvString(
      activities: activities,
      completions: completions,
      habits: habits,
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/activity_tracker_export.csv');
    await file.writeAsString(csvString);

    await Share.shareXFiles([XFile(file.path)], text: 'StraK Export');
  }

  static String buildCsvString({
    required List<Map<String, Object?>> activities,
    required List<Map<String, Object?>> completions,
    required List<Map<String, Object?>> habits,
  }) {
    final csvData = <List<String>>[];

    csvData.add(['=== ACTIVITIES ===']);
    csvData.add(['ID', 'Title', 'Category', 'Priority', 'Planned Duration (min)', 'Created']);
    for (final a in activities) {
      csvData.add([
        a['id'] as String,
        _sanitizeCsvField(a['title'] as String),
        a['categoryId'] as String,
        _priorityName((a['priority'] as num?)?.toInt() ?? 0),
        ((a['plannedDurationMinutes'] as num?)?.toInt() ?? 0).toString(),
        a['createdAt'] as String,
      ]);
    }

    csvData.add([]);
    csvData.add(['=== COMPLETIONS ===']);
    csvData.add(['Activity ID', 'Completed At', 'Type', 'Progress', 'Procrastination Score']);
    for (final c in completions) {
      csvData.add([
        c['activityId'] as String,
        c['completedAt'] as String,
        ((c['completionType'] as num?)?.toInt() ?? 0).toString(),
        (c['partialProgress'] as num?)?.toDouble().toStringAsFixed(2) ?? '0.00',
        (c['procrastinationScore'] as num?)?.toDouble().toStringAsFixed(1) ?? '0.0',
      ]);
    }

    csvData.add([]);
    csvData.add(['=== HABITS ===']);
    csvData.add(['ID', 'Name', 'Kind', 'Active', 'Created', 'Category', 'Daily Target', 'Unit']);
    for (final h in habits) {
      csvData.add([
        h['id'] as String,
        _sanitizeCsvField(h['name'] as String),
        _habitKindName((h['kind'] as num?)?.toInt() ?? 0),
        ((h['isActive'] as num?)?.toInt() ?? 0) == 1 ? 'Yes' : 'No',
        h['createdAt'] as String,
        _sanitizeCsvField(h['category'] as String? ?? ''),
        ((h['perDayTarget'] as num?)?.toDouble() ?? 0).toStringAsFixed(1),
        _sanitizeCsvField(h['unitLabel'] as String? ?? ''),
      ]);
    }

    return const ListToCsvConverter().convert(csvData);
  }

  /// Defuses CSV formula injection: fields starting with =, +, -, @, tab or
  /// CR are prefixed with a single quote so spreadsheet apps treat them as
  /// literal text instead of formulas.
  static String _sanitizeCsvField(String value) {
    if (value.startsWith('=') ||
        value.startsWith('+') ||
        value.startsWith('-') ||
        value.startsWith('@') ||
        value.startsWith('\t') ||
        value.startsWith('\r')) {
      return "'$value";
    }
    return value;
  }

  static String _priorityName(int index) {
    const names = ['Low', 'Medium', 'High', 'Urgent'];
    return names[index.clamp(0, names.length - 1)];
  }

  static String _habitKindName(int index) {
    const names = ['Positive', 'Negative', 'Quantitative'];
    return names[index.clamp(0, names.length - 1)];
  }

  Future<Map<String, dynamic>> createBackup() async {
    final db = await _db.database;
    return {
      'activities': await db.query(activitiesTable),
      'categories': await db.query(categoriesTable),
      'subtasks': await db.query(subtasksTable),
      'completions': await db.query(completionsTable),
      'timerSessions': await db.query(timerSessionsTable),
      'habits': await db.query(habitsTable),
      'habitCheckins': await db.query(habitCheckinsTable),
      'habitNotes': await db.query(habitNotesTable),
      'focusSessions': await db.query(focusSessionsTable),
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  Future<void> restoreBackup(Map<String, dynamic> data) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.delete(activitiesTable);
      await txn.delete(categoriesTable);
      await txn.delete(subtasksTable);
      await txn.delete(completionsTable);
      await txn.delete(timerSessionsTable);
      await txn.delete(habitsTable);
      await txn.delete(habitCheckinsTable);
      await txn.delete(habitNotesTable);
      await txn.delete(focusSessionsTable);

      for (final cat in data['categories'] as List) {
        await txn.insert(categoriesTable, Map<String, dynamic>.from(cat));
      }
      for (final act in data['activities'] as List) {
        await txn.insert(activitiesTable, Map<String, dynamic>.from(act));
      }
      for (final sub in data['subtasks'] as List) {
        await txn.insert(subtasksTable, Map<String, dynamic>.from(sub));
      }
      for (final comp in data['completions'] as List) {
        await txn.insert(completionsTable, Map<String, dynamic>.from(comp));
      }
      for (final timer in data['timerSessions'] as List) {
        await txn.insert(timerSessionsTable, Map<String, dynamic>.from(timer));
      }
      for (final habit in data['habits'] as List) {
        await txn.insert(habitsTable, Map<String, dynamic>.from(habit));
      }
      for (final checkin in data['habitCheckins'] as List) {
        await txn.insert(habitCheckinsTable, Map<String, dynamic>.from(checkin));
      }
      for (final note in data['habitNotes'] as List? ?? []) {
        await txn.insert(habitNotesTable, Map<String, dynamic>.from(note));
      }
      for (final session in data['focusSessions'] as List? ?? []) {
        await txn.insert(focusSessionsTable, Map<String, dynamic>.from(session));
      }
    });
  }
}

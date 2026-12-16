import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:activity_tracker/features/export/providers/export_service.dart';
import 'package:activity_tracker/features/import/import_service.dart';
import 'package:activity_tracker/features/settings/providers/settings_repository.dart';

const kBackupVersion = 3;
const _kAutoBackupKeep = 5;

const _tableKeys = [
  'activities',
  'categories',
  'subtasks',
  'completions',
  'timerSessions',
  'habits',
  'habitCheckins',
  'habitNotes',
  'focusSessions',
];

class BackupData {
  BackupData({
    required this.tables,
    required this.skipped,
    this.app = 'strak',
    this.version,
    this.exportedAt,
  });

  /// Normalized table name -> list of row maps ready for SQLite.
  final Map<String, List<Map<String, dynamic>>> tables;
  final int skipped;
  final String app;
  final int? version;
  final DateTime? exportedAt;

  List<Map<String, dynamic>> get habits => tables['habits'] ?? const [];
  List<Map<String, dynamic>> get notes => tables['habitNotes'] ?? const [];
  List<Map<String, dynamic>> get focus => tables['focusSessions'] ?? const [];
  List<Map<String, dynamic>> get categories => tables['categories'] ?? const [];

  bool get isEmpty => tables.values.every((rows) => rows.isEmpty);
}

class BackupService {
  BackupService(this._exportService);

  final ExportService _exportService;

  /// Wraps [ExportService.createBackup] output with app metadata.
  static Map<String, dynamic> payloadFor(Map<String, dynamic> backup) {
    return <String, dynamic>{
      ...backup,
      'app': 'strak',
      'version': kBackupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
    };
  }

  static String encode(Map<String, dynamic> backup) =>
      const JsonEncoder.withIndent('  ').convert(payloadFor(backup));

  /// Reads the current database and returns a JSON string.
  Future<String> createBackupJson() async {
    final tables = await _exportService.createBackup();
    return encode(tables);
  }

  /// Persists a parsed backup into the database.
  Future<void> restore(BackupData data) async {
    final compatible = <String, dynamic>{
      for (final key in _tableKeys)
        key: data.tables[key] ?? const <Map<String, dynamic>>[],
    };
    await _exportService.restoreBackup(compatible);
  }

  // ---------------------------------------------------------------------------
  // Parsing
  // ---------------------------------------------------------------------------

  static BackupData parse(String raw) {
    dynamic decoded;
    try {
      decoded = json.decode(raw);
    } catch (_) {
      throw Exception('That file is not a valid backup');
    }

    final Map<String, dynamic> root;
    final List<dynamic> legacyList;
    if (decoded is List) {
      legacyList = decoded;
      root = const {};
    } else if (decoded is Map && decoded['habits'] is List) {
      legacyList = const [];
      root = Map<String, dynamic>.from(decoded);
    } else {
      throw Exception('Unrecognised backup format');
    }

    final isStreakBackup = root['app'] == 'streak';
    var skipped = 0;

    List<Map<String, dynamic>> collectList(
      Object? source,
      Map<String, dynamic> Function(Map<String, dynamic>) convert,
    ) {
      if (source is! List) return <Map<String, dynamic>>[];
      final out = <Map<String, dynamic>>[];
      for (final raw in source) {
        if (raw is! Map) {
          skipped++;
          continue;
        }
        try {
          out.add(convert(Map<String, dynamic>.from(raw)));
        } catch (e) {
          skipped++;
          debugPrint('Skipped a backup record: $e');
        }
      }
      return out;
    }

    Map<String, dynamic> passthrough(Map<String, dynamic> row) => row;

    Map<String, dynamic> convertHabit(Map<String, dynamic> row) {
      if (row.containsKey('colorIndex') && row.containsKey('perDayTarget')) {
        return row;
      }
      return ImportService.habitFromStreakMap(row).toMap();
    }

    Map<String, dynamic> convertCategory(Map<String, dynamic> row) {
      if (row['id'] is! String || row['name'] is! String) {
        throw const FormatException('Invalid category row');
      }
      if (row.containsKey('colorIndex')) return row;
      final color = row['color'];
      return {
        'id': row['id'],
        'name': row['name'],
        'colorIndex': ImportService.nearestColorIndex(
          color is num ? color.toInt() : null,
        ),
        'sortOrder': 0,
        'isDefault': 0,
        'createdAt': DateTime.now().toIso8601String(),
      };
    }

    Map<String, dynamic> convertHabitNote(Map<String, dynamic> row) {
      if (row['id'] is! String || row['habitId'] is! String) {
        throw const FormatException('Invalid habit note row');
      }
      return row;
    }

    Map<String, dynamic> convertFocusSession(Map<String, dynamic> row) {
      if (row['id'] is! String || row['habitId'] is! String) {
        throw const FormatException('Invalid focus session row');
      }
      return row;
    }

    final tables = <String, List<Map<String, dynamic>>>{
      'activities': collectList(root['activities'], passthrough),
      'categories': collectList(root['categories'], convertCategory),
      'subtasks': collectList(root['subtasks'], passthrough),
      'completions': collectList(root['completions'], passthrough),
      'timerSessions': collectList(
        root['timerSessions'] ?? root['timer_sessions'],
        passthrough,
      ),
      'habits': collectList(
        legacyList.isNotEmpty ? legacyList : root['habits'],
        convertHabit,
      ),
      'habitCheckins': collectList(
        root['habitCheckins'] ?? root['habit_checkins'],
        passthrough,
      ),
      'habitNotes': collectList(
        root['habitNotes'] ?? root['notes'] ?? root['habit_notes'],
        convertHabitNote,
      ),
      'focusSessions': collectList(
        root['focusSessions'] ?? root['focus'] ?? root['focus_sessions'],
        convertFocusSession,
      ),
    };

    final data = BackupData(
      tables: tables,
      skipped: skipped,
      app: (root['app'] ?? (isStreakBackup ? 'streak' : 'strak')).toString(),
      version: root['version'] is num ? (root['version'] as num).toInt() : null,
      exportedAt: root['exportedAt'] is String
          ? DateTime.tryParse(root['exportedAt'] as String)
          : null,
    );

    if (data.isEmpty) throw Exception('No habits found in that file');
    return data;
  }

  // ---------------------------------------------------------------------------
  // Files
  // ---------------------------------------------------------------------------

  static Future<Directory?> defaultBackupDir() async {
    try {
      final root = Platform.isAndroid
          ? await getExternalStorageDirectory()
          : await getApplicationDocumentsDirectory();
      if (root == null) return null;
      return Directory('${root.path}/backups');
    } catch (_) {
      return null;
    }
  }

  static Future<String?> pickBackupFolder() async {
    final path = await FilePicker.platform.getDirectoryPath();
    if (path == null) return null;
    try {
      final probe = File('$path/.strak_write_test');
      await probe.writeAsString('ok');
      await probe.delete();
    } catch (_) {
      return '';
    }
    return path;
  }

  Future<String?> runAuto({String folder = ''}) async {
    final dir = folder.isEmpty ? await defaultBackupDir() : Directory(folder);
    if (dir == null) return null;
    try {
      if (!dir.existsSync()) await dir.create(recursive: true);
    } catch (_) {
      return null;
    }

    try {
      final backup = await _exportService.createBackup();
      final stamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final file = File('${dir.path}/strak_backup_$stamp.json');
      await file.writeAsString(encode(backup));

      final old =
          dir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.endsWith('.json'))
              .toList()
            ..sort((a, b) => b.path.compareTo(a.path));
      for (final stale in old.skip(_kAutoBackupKeep)) {
        try {
          stale.deleteSync();
        } catch (_) {}
      }
      return file.path;
    } catch (e) {
      debugPrint('Auto backup failed: $e');
      return null;
    }
  }

  /// Runs an automatic backup when the configured cadence says one is due.
  ///
  /// [SettingsRepository.autoBackup]: 0 = off, 1 = daily, 2 = weekly.
  /// Set [force] to ignore the last-run timestamp (e.g. when the user
  /// enables auto backup).
  Future<String?> runAutoIfDue(
    SettingsRepository settings, {
    bool force = false,
  }) async {
    final cadence = settings.autoBackup;
    if (cadence == 0) return null;
    final last = settings.autoBackupAt;
    if (!force && last != null) {
      final due = cadence == 1
          ? last.add(const Duration(days: 1))
          : last.add(const Duration(days: 7));
      if (DateTime.now().isBefore(due)) return null;
    }
    final path = await runAuto(folder: settings.autoBackupFolder);
    if (path != null) settings.autoBackupAt = DateTime.now();
    return path;
  }

  static Future<bool> export(String json, {Rect? origin}) async {
    final stamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final name = 'strak_backup_$stamp.json';

    if (!(Platform.isAndroid || Platform.isIOS)) {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save your StraK backup',
        fileName: name,
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (path == null) return false;
      await File(path).writeAsString(json);
      return true;
    }

    final dir = await Directory.systemTemp.createTemp('strak_backup');
    final file = File('${dir.path}/$name');
    await file.writeAsString(json);

    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'StraK backup',
      sharePositionOrigin: origin,
    );
    return result.status == ShareResultStatus.success ||
        result.status == ShareResultStatus.dismissed;
  }

  static Future<BackupData> read() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Select a StraK backup file',
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      throw Exception('No file selected');
    }

    final picked = result.files.single;
    List<int>? bytes = picked.bytes;
    if (bytes == null && picked.path != null) {
      try {
        bytes = await File(picked.path!).readAsBytes();
      } catch (e) {
        debugPrint('Could not read ${picked.path}: $e');
        throw Exception('That file could not be read');
      }
    }
    if (bytes == null) {
      throw Exception('Could not read the selected file');
    }
    if (ImportService.looksLikeZip(bytes) ||
        ImportService.looksLikeSqlite(bytes)) {
      throw Exception(
        'That is an export from another app, not a StraK backup. '
        'Use "Import from another app" for it.',
      );
    }

    return parse(const Utf8Decoder(allowMalformed: true).convert(bytes));
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:activity_tracker/core/database/database_service.dart';
import 'package:activity_tracker/features/export/providers/backup_service.dart';
import 'package:activity_tracker/features/export/providers/export_service.dart';
import 'package:activity_tracker/features/settings/providers/settings_repository.dart';

Future<String> _dbPath() async {
  return p.join(await databaseFactory.getDatabasesPath(), dbName);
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

  test('auto backup does nothing when off', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository();
    await settings.initialize();
    final service = BackupService(ExportService(DatabaseService()));

    settings.autoBackup = 0;
    expect(await service.runAutoIfDue(settings), isNull);
    expect(settings.autoBackupAt, isNull);
  });

  test('auto backup is skipped while inside the cadence window', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository();
    await settings.initialize();
    final service = BackupService(ExportService(DatabaseService()));

    final last = DateTime.now();
    settings.autoBackup = 1;
    settings.autoBackupAt = last;

    expect(await service.runAutoIfDue(settings), isNull);
    expect(settings.autoBackupAt, last);

    settings.autoBackup = 2;
    settings.autoBackupAt = DateTime.now().subtract(const Duration(days: 3));
    final stillRecent = settings.autoBackupAt!;
    expect(await service.runAutoIfDue(settings), isNull);
    expect(settings.autoBackupAt, stillRecent);
  });

  test('due auto backup writes a JSON file and stamps autoBackupAt', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsRepository();
    await settings.initialize();

    final dir = await Directory.systemTemp.createTemp('strak_auto_test');
    addTearDown(() => dir.deleteSync(recursive: true));

    settings.autoBackup = 1;
    settings.autoBackupFolder = dir.path;
    settings.autoBackupAt = DateTime.now().subtract(const Duration(days: 2));

    final service = BackupService(ExportService(DatabaseService()));
    final path = await service.runAutoIfDue(settings);

    expect(path, isNotNull);
    expect(File(path!).existsSync(), isTrue);
    expect(settings.autoBackupAt, isNotNull);
    expect(
      settings.autoBackupAt!.isAfter(
        DateTime.now().subtract(const Duration(minutes: 1)),
      ),
      isTrue,
    );

    final data = BackupService.parse(File(path).readAsStringSync());
    expect(data.app, 'strak');
    expect(data.categories, isNotEmpty);

    // Running again right away is a no-op because the timestamp was updated.
    expect(await service.runAutoIfDue(settings), isNull);
  });
}

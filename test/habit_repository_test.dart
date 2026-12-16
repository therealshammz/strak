import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:activity_tracker/core/database/database_service.dart';
import 'package:activity_tracker/features/habits/data/repositories/habit_repository.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';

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

  test('negative habit toggles between clean and relapse', () async {
    final repo = HabitRepository(DatabaseService());
    final today = DateTime.now();
    final habit = Habit(
      id: 'neg_1',
      name: 'Quit sugar',
      kind: HabitKind.negative,
      createdAt: today.subtract(const Duration(days: 3)),
      updatedAt: today,
    );
    await repo.create(habit);

    expect((await repo.getById('neg_1'))!.isCompletedOn(today), isTrue);

    // Record a relapse.
    await repo.toggleCompletion('neg_1', today);
    var updated = (await repo.getById('neg_1'))!;
    expect(updated.completions.containsKey(today.dayKey), isTrue);
    expect(updated.isCompletedOn(today), isFalse);

    // Return to clean.
    await repo.toggleCompletion('neg_1', today);
    updated = (await repo.getById('neg_1'))!;
    expect(updated.completions.containsKey(today.dayKey), isFalse);
    expect(updated.isCompletedOn(today), isTrue);
  });

  test('positive habit toggles completed and back', () async {
    final repo = HabitRepository(DatabaseService());
    final today = DateTime.now();
    final habit = Habit(
      id: 'pos_1',
      name: 'Read',
      createdAt: today.subtract(const Duration(days: 3)),
      updatedAt: today,
    );
    await repo.create(habit);

    expect((await repo.getById('pos_1'))!.isCompletedOn(today), isFalse);

    await repo.toggleCompletion('pos_1', today);
    expect((await repo.getById('pos_1'))!.isCompletedOn(today), isTrue);

    await repo.toggleCompletion('pos_1', today);
    expect((await repo.getById('pos_1'))!.isCompletedOn(today), isFalse);
  });
}

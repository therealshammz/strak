import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';

void main() {
  group('Habit', () {
    late Habit habit;

    setUp(() {
      habit = Habit(
        id: 'test_habit',
        name: 'Test Habit',
        description: 'A test habit',
        colorIndex: 0,
        isActive: true,
        createdAt: DateTime(2025, 1, 1),
        updatedAt: DateTime(2025, 1, 1),
        kind: HabitKind.positive,
        interval: HabitInterval.daily,
        targetFrequency: 1,
        perDayTarget: 1.0,
        unitLabel: '',
        incrementAmount: 1.0,
        quantKind: QuantKind.generic,
        dailyCost: 0.0,
        focusOnly: false,
        focusMinutes: 25,
        focusBreakMinutes: 5,
        tracking: false,
        startMinute: -1,
        durationMinutes: 0,
        substeps: [],
        vacations: [],
        restDays: [],
        reminders: [],
        completions: {},
        archivedAt: null,
      );
    });

    group('isArchived', () {
      test('returns false when archivedAt is null', () {
        expect(habit.isArchived, isFalse);
      });

      test('returns true when archivedAt is set', () {
        final archived = habit.copyWith(archivedAt: DateTime(2025, 1, 2));
        expect(archived.isArchived, isTrue);
      });
    });

    group('hasSubsteps', () {
      test('returns false when substeps is empty', () {
        expect(habit.hasSubsteps, isFalse);
      });

      test('returns true when substeps is not empty', () {
        final withSubsteps = habit.copyWith(
          substeps: [Substep(id: 's1', title: 'Step 1', createdAt: DateTime(2025, 1, 1))],
        );
        expect(withSubsteps.hasSubsteps, isTrue);
      });
    });

    group('isPlanned', () {
      test('returns true when startMinute is set', () {
        final planned = habit.copyWith(startMinute: 540); // 9:00 AM
        expect(planned.isPlanned, isTrue);
      });

      test('returns false when startMinute is -1', () {
        expect(habit.isPlanned, isFalse);
      });
    });

    group('isCompletedOn', () {
      test('returns false when no completion exists', () {
        expect(habit.isCompletedOn(DateTime(2025, 1, 15)), isFalse);
      });

      test('returns true when completion exists', () {
        final withCompletion = habit.copyWith(
          completions: {
            '2025-01-15': Completion(
              date: '2025-01-15',
              count: 1,
              hour: 10,
              minute: 30,
              marks: [],
              steps: {},
            ),
          },
        );
        expect(withCompletion.isCompletedOn(DateTime(2025, 1, 15)), isTrue);
      });
    });

    group('isRestDay', () {
      test('returns false when restDays is empty', () {
        expect(habit.isRestDay(DateTime(2025, 1, 15)), isFalse);
      });

      test('returns true when day is in restDays', () {
        final withRestDay = habit.copyWith(restDays: [3]); // Wednesday
        expect(withRestDay.isRestDay(DateTime(2025, 1, 15)), isTrue);
      });
    });

    group('isOnVacation', () {
      test('returns false when vacations is empty', () {
        expect(habit.isOnVacation, isFalse);
      });

      test('returns true when a vacation is ongoing', () {
        final withVacation = habit.copyWith(
          vacations: [
            VacationPeriod(
              id: 'vac1',
              start: DateTime.now().subtract(const Duration(days: 5)),
              end: DateTime.now().add(const Duration(days: 5)),
            ),
          ],
        );
        expect(withVacation.isOnVacation, isTrue);
      });
    });

    group('moneySaved', () {
      test('returns 0 when dailyCost is 0', () {
        expect(habit.moneySaved, 0.0);
      });

      test('returns correct amount for negative habit with cost', () {
        final today = DateTime.now();
        final dayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
        final negativeHabit = habit.copyWith(
          kind: HabitKind.negative,
          dailyCost: 5.0,
          createdAt: today,
          completions: {
            dayKey: Completion(
              date: dayKey,
              count: 1,
              hour: 10,
              minute: 30,
              marks: [],
              steps: {},
            ),
          },
        );
        // cleanDays = span - relapses = 1 - 1 = 0 (one relapse today)
        expect(negativeHabit.moneySaved, 0.0);
      });
    });

    group('currentStreak', () {
      test('returns 0 when no completions', () {
        expect(habit.currentStreak, 0);
      });

      test('returns correct streak for consecutive days', () {
        final today = DateTime.now();
        final completions = <String, Completion>{};
        for (var i = 0; i < 5; i++) {
          final date = today.subtract(Duration(days: i));
          final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          completions[dayKey] = Completion(
            date: dayKey,
            count: 1,
            hour: 10,
            minute: 30,
            marks: [],
            steps: {},
          );
        }
        final withCompletions = habit.copyWith(completions: completions);
        expect(withCompletions.currentStreak, 5);
      });
    });

    group('longestStreak', () {
      test('returns 0 when no completions', () {
        expect(habit.longestStreak, 0);
      });

      test('returns correct longest streak', () {
        final today = DateTime.now();
        final completions = <String, Completion>{};
        // 3 consecutive days
        for (var i = 0; i < 3; i++) {
          final date = today.subtract(Duration(days: i + 10));
          final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          completions[dayKey] = Completion(
            date: dayKey,
            count: 1,
            hour: 10,
            minute: 30,
            marks: [],
            steps: {},
          );
        }
        // 5 consecutive days
        for (var i = 0; i < 5; i++) {
          final date = today.subtract(Duration(days: i));
          final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
          completions[dayKey] = Completion(
            date: dayKey,
            count: 1,
            hour: 10,
            minute: 30,
            marks: [],
            steps: {},
          );
        }
        final withCompletions = habit.copyWith(completions: completions);
        expect(withCompletions.longestStreak, 5);
      });
    });

    group('totalCompletions', () {
      test('returns 0 when no completions', () {
        expect(habit.totalCompletions, 0);
      });

      test('returns correct count', () {
        final withCompletions = habit.copyWith(
          completions: {
            '2025-01-15': Completion(
              date: '2025-01-15',
              count: 1,
              hour: 10,
              minute: 30,
              marks: [],
              steps: {},
            ),
            '2025-01-16': Completion(
              date: '2025-01-16',
              count: 1,
              hour: 10,
              minute: 30,
              marks: [],
              steps: {},
            ),
          },
        );
        expect(withCompletions.totalCompletions, 2);
      });
    });

    group('cleanDays', () {
      test('returns 0 for positive habit', () {
        expect(habit.cleanDays, 0);
      });

      test('returns correct count for negative habit', () {
        final today = DateTime.now();
        final dayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
        final negativeHabit = habit.copyWith(
          kind: HabitKind.negative,
          createdAt: today,
          completions: {
            dayKey: Completion(
              date: dayKey,
              count: 1,
              hour: 10,
              minute: 30,
              marks: [],
              steps: {},
            ),
          },
        );
        // cleanDays = span - relapses = 1 - 1 = 0 (one relapse today)
        expect(negativeHabit.cleanDays, 0);
      });
    });

    group('copyWith', () {
      test('returns a copy with updated values', () {
        final updated = habit.copyWith(
          name: 'Updated Habit',
          isActive: false,
        );
        expect(updated.name, 'Updated Habit');
        expect(updated.isActive, isFalse);
        expect(updated.id, habit.id);
      });

      test('returns a copy with original values when no args', () {
        final copy = habit.copyWith();
        expect(copy.name, habit.name);
        expect(copy.isActive, habit.isActive);
      });
    });

    group('toMap and fromMap', () {
      test('round-trips correctly', () {
        final map = habit.toMap();
        final restored = Habit.fromMap(map);
        expect(restored.id, habit.id);
        expect(restored.name, habit.name);
        expect(restored.kind, habit.kind);
        expect(restored.interval, habit.interval);
        expect(restored.perDayTarget, habit.perDayTarget);
      });
    });

    group('toJson and fromJson', () {
      test('round-trips correctly', () {
        final json = habit.toJson();
        final restored = Habit.fromJson(json);
        expect(restored.id, habit.id);
        expect(restored.name, habit.name);
        expect(restored.kind, habit.kind);
        expect(restored.interval, habit.interval);
      });
    });
  });
}

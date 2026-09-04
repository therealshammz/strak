import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';
import 'package:activity_tracker/features/habits/domain/entities/quant_stats.dart';

void main() {
  group('QuantStats', () {
    late Habit habit;

    setUp(() {
      habit = Habit(
        id: 'test_habit',
        name: 'Water',
        description: '',
        colorIndex: 0,
        isActive: true,
        createdAt: DateTime(2025, 1, 1),
        updatedAt: DateTime(2025, 1, 1),
        kind: HabitKind.quantitative,
        interval: HabitInterval.daily,
        targetFrequency: 1,
        perDayTarget: 8.0,
        unitLabel: 'glasses',
        incrementAmount: 1.0,
        quantKind: QuantKind.water,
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

    test('compute returns zero stats for empty completions', () {
      final stats = QuantStats.compute(
        habit: habit,
        range: QuantRange.week,
        now: DateTime(2025, 1, 15),
        weekStart: 1,
      );

      expect(stats.totals.total, 0);
      expect(stats.totals.average, 0);
      expect(stats.today, 0);
      expect(stats.week, 0);
      expect(stats.month, 0);
    });

    test('compute calculates totals correctly', () {
      final today = DateTime(2025, 1, 15);
      final completions = <String, Completion>{};

      // Add completions for 3 days
      for (var i = 0; i < 3; i++) {
        final date = today.subtract(Duration(days: i));
        final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        completions[dayKey] = Completion(
          date: dayKey,
          count: 8.0,
          hour: 10,
          minute: 30,
          marks: [],
          steps: {},
        );
      }

      final withCompletions = habit.copyWith(completions: completions);
      final stats = QuantStats.compute(
        habit: withCompletions,
        range: QuantRange.week,
        now: today,
        weekStart: 1,
      );

      expect(stats.totals.total, 24);
      expect(stats.totals.average, 8);
      expect(stats.totals.best, 8);
      expect(stats.totals.loggedDays, 3);
      expect(stats.today, 8);
      expect(stats.week, 24);
    });

    test('compute handles goal days correctly', () {
      final today = DateTime(2025, 1, 15);
      final completions = <String, Completion>{};

      // Add completions meeting target for 2 days, below target for 1 day
      for (var i = 0; i < 2; i++) {
        final date = today.subtract(Duration(days: i));
        final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        completions[dayKey] = Completion(
          date: dayKey,
          count: 8.0,
          hour: 10,
          minute: 30,
          marks: [],
          steps: {},
        );
      }
      // Below target
      final date = today.subtract(const Duration(days: 2));
      final dayKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      completions[dayKey] = Completion(
        date: dayKey,
        count: 4.0,
        hour: 10,
        minute: 30,
        marks: [],
        steps: {},
      );

      final withCompletions = habit.copyWith(completions: completions);
      final stats = QuantStats.compute(
        habit: withCompletions,
        range: QuantRange.week,
        now: today,
        weekStart: 1,
      );

      expect(stats.totals.goalDays, 2);
    });
  });
}

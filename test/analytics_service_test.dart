import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/activities/domain/entities/activity.dart';
import 'package:activity_tracker/features/activities/domain/entities/completion.dart';
import 'package:activity_tracker/features/analytics/domain/entities/analytics_service.dart';

Activity _activity({
  required String id,
  required String categoryId,
  RecurrenceType recurrenceType = RecurrenceType.none,
  DateTime? plannedStartTime,
  bool isArchived = false,
  DateTime? createdAt,
}) {
  return Activity(
    id: id,
    title: 'Activity $id',
    categoryId: categoryId,
    recurrenceType: recurrenceType,
    plannedStartTime: plannedStartTime,
    isArchived: isArchived,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

Completion _completion({
  required String id,
  required String activityId,
  required DateTime completedAt,
  Duration actualDuration = Duration.zero,
  Duration plannedDuration = Duration.zero,
  double partialProgress = 1.0,
  double procrastinationScore = 0.0,
}) {
  return Completion(
    id: id,
    activityId: activityId,
    completedAt: completedAt,
    completionType: CompletionType.binary,
    actualDuration: actualDuration,
    plannedDuration: plannedDuration,
    partialProgress: partialProgress,
    procrastinationScore: procrastinationScore,
  );
}

void main() {
  final service = AnalyticsService();
  final start = DateTime(2026, 8, 10);
  final end = DateTime(2026, 8, 12);

  group('AnalyticsService.compute', () {
    test('computes completion rate from daily recurrence', () {
      // 3 days in range -> 3 planned for a daily activity
      final activities = [_activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily)];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 12)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 8, 11, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.activitiesPlanned, 3);
      expect(data.activitiesCompleted, 2);
      expect(data.completionRate, closeTo(2 / 3, 0.0001));
      expect(data.skippedActivities, 1);
    });

    test('guards against zero planned activities', () {
      final data = service.compute(
        activities: const [],
        completions: const [],
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );
      expect(data.activitiesCompleted, 0);
      expect(data.activitiesPlanned, 0);
      expect(data.completionRate, 0.0);
      expect(data.skippedActivities, 0);
    });

    test('returns zero rate and skipped when completions exist but nothing planned', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.none),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 11, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.activitiesCompleted, 1);
      expect(data.activitiesPlanned, 0);
      expect(data.completionRate, 0.0);
      expect(data.skippedActivities, 0);
    });

    test('aggregates completions per category', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat_study', recurrenceType: RecurrenceType.daily),
        _activity(id: 'a2', categoryId: 'cat_health', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(
          id: 'c1',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 12),
          actualDuration: const Duration(minutes: 30),
          procrastinationScore: 10,
        ),
        _completion(
          id: 'c2',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 11, 12),
          actualDuration: const Duration(minutes: 30),
          procrastinationScore: 20,
        ),
        _completion(
          id: 'c3',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 13),
          actualDuration: const Duration(minutes: 30),
          procrastinationScore: 30,
        ),
        _completion(
          id: 'c4',
          activityId: 'a2',
          completedAt: DateTime(2026, 8, 11, 9),
          actualDuration: const Duration(minutes: 15),
          procrastinationScore: 50,
        ),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {'cat_study': 'Study', 'cat_health': 'Health'},
        startDate: start,
        endDate: end,
      );

      expect(data.categoryCompletionCounts['Study'], 3);
      expect(data.categoryCompletionCounts['Health'], 1);
      expect(data.categoryTimeSpent['Study'], const Duration(minutes: 90));
      expect(data.categoryTimeSpent['Health'], const Duration(minutes: 15));
      expect(data.categoryProcrastinationScores['Study'], closeTo(20.0, 0.0001));
      expect(data.categoryProcrastinationScores['Health'], closeTo(50.0, 0.0001));
    });

    test('names uncategorised completions "Unknown"', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat_missing', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {'cat_study': 'Study'},
        startDate: start,
        endDate: end,
      );

      expect(data.categoryCompletionCounts['Unknown'], 1);
    });

    test('computes planned-vs-actual time variance', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
        _activity(id: 'a2', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(
          id: 'c1',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 12),
          plannedDuration: const Duration(minutes: 60),
          actualDuration: const Duration(minutes: 90),
        ),
        _completion(
          id: 'c2',
          activityId: 'a2',
          completedAt: DateTime(2026, 8, 11, 12),
          plannedDuration: const Duration(minutes: 60),
          actualDuration: const Duration(minutes: 30),
        ),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.totalPlannedTime, const Duration(minutes: 120));
      expect(data.totalActualTime, const Duration(minutes: 120));
      expect(data.timeVariance, closeTo(0.0, 0.0001));
    });

    test('time variance guards against zero planned time', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(
          id: 'c1',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 12),
          actualDuration: const Duration(minutes: 90),
        ),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.timeVariance, 0.0);
    });

    test('calculates the current streak when the chain reaches the end of the range', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 8, 12)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 8, 9, 12)),
        _completion(id: 'c3', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 12)),
        _completion(id: 'c4', activityId: 'a1', completedAt: DateTime(2026, 8, 1, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 11),
      );

      expect(data.currentStreak, 3);
    });

    test('current streak is zero when the latest completion is 2+ days before the end', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 8, 12)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 8, 9, 12)),
        _completion(id: 'c3', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 12),
      );

      expect(data.currentStreak, 0);
    });

    test('calculates the longest streak across all completions', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 1, 12)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 8, 2, 12)),
        _completion(id: 'c3', activityId: 'a1', completedAt: DateTime(2026, 8, 5, 12)),
        _completion(id: 'c4', activityId: 'a1', completedAt: DateTime(2026, 8, 6, 12)),
        _completion(id: 'c5', activityId: 'a1', completedAt: DateTime(2026, 8, 7, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 12),
      );

      expect(data.longestStreak, 3);
    });

    test('returns zero streaks when there are no completions', () {
      final data = service.compute(
        activities: const [],
        completions: const [],
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.currentStreak, 0);
      expect(data.longestStreak, 0);
    });

    test('computes average delay and completion progress', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(
          id: 'c1',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 12),
          procrastinationScore: 0,
          partialProgress: 1.0,
        ),
        _completion(
          id: 'c2',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 11, 12),
          procrastinationScore: 50,
          partialProgress: 0.5,
        ),
        _completion(
          id: 'c3',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10, 13),
          procrastinationScore: 100,
          partialProgress: 1.0,
        ),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.averageDelay, closeTo(75.0, 0.0001));
      expect(data.averageCompletion, closeTo((1.0 + 0.5 + 1.0) / 3, 0.0001));
      expect(data.averageProcrastinationScore, closeTo(50.0, 0.0001));
    });

    test('identifies the most and least productive days', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 9)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 10)),
        _completion(id: 'c3', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 11)),
        _completion(id: 'c4', activityId: 'a1', completedAt: DateTime(2026, 8, 11, 9)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.mostProductiveDay, 'Mon');
      expect(data.leastProductiveDay, 'Tue');
    });

    test('ranks activities by completion count', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
        _activity(id: 'a2', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
        _activity(id: 'a3', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 9)),
        _completion(id: 'c2', activityId: 'a2', completedAt: DateTime(2026, 8, 10, 10)),
        _completion(id: 'c3', activityId: 'a2', completedAt: DateTime(2026, 8, 10, 11)),
        _completion(id: 'c4', activityId: 'a2', completedAt: DateTime(2026, 8, 10, 12)),
        _completion(id: 'c5', activityId: 'a1', completedAt: DateTime(2026, 8, 11, 9)),
        _completion(id: 'c6', activityId: 'a3', completedAt: DateTime(2026, 8, 11, 10)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.activityRanking.map((e) => e.key).toList(), ['a2', 'a1', 'a3']);
      expect(data.activityRanking.map((e) => e.value).toList(), [3, 2, 1]);
    });

    test('filters completions outside the requested date range', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.daily),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 10, 12)),
        _completion(id: 'c2', activityId: 'a1', completedAt: DateTime(2026, 7, 1, 12)),
        _completion(id: 'c3', activityId: 'a1', completedAt: DateTime(2026, 8, 20, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.activitiesCompleted, 1);
    });

    test('skips archived activities when counting planned', () {
      final activities = [
        _activity(
          id: 'a1',
          categoryId: 'cat',
          recurrenceType: RecurrenceType.daily,
          isArchived: true,
        ),
        _activity(
          id: 'a2',
          categoryId: 'cat',
          recurrenceType: RecurrenceType.none,
          plannedStartTime: DateTime(2026, 8, 11, 9),
        ),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a2', completedAt: DateTime(2026, 8, 11, 10)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      // Only the one-shot activity counts as planned.
      expect(data.activitiesPlanned, 1);
      expect(data.completionRate, closeTo(1.0, 0.0001));
    });

    test('counts weekly recurrence once per matching weekday in the range', () {
      // Range: Mon Aug 10 - Wed Aug 12. Weekly activity anchored to a Tuesday.
      final activities = [
        _activity(
          id: 'a1',
          categoryId: 'cat',
          recurrenceType: RecurrenceType.weekly,
          plannedStartTime: DateTime(2026, 8, 11, 9),
        ),
      ];

      final data = service.compute(
        activities: activities,
        completions: const [],
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      // Only the Tuesday matches within the range.
      expect(data.activitiesPlanned, 1);
    });

    test('weekly recurrence without plannedStartTime contributes zero planned', () {
      final activities = [
        _activity(id: 'a1', categoryId: 'cat', recurrenceType: RecurrenceType.weekly),
      ];
      final completions = [
        _completion(id: 'c1', activityId: 'a1', completedAt: DateTime(2026, 8, 11, 12)),
      ];

      final data = service.compute(
        activities: activities,
        completions: completions,
        categoryNames: const {},
        startDate: start,
        endDate: end,
      );

      expect(data.activitiesPlanned, 0);
      expect(data.completionRate, 0.0);
      expect(data.skippedActivities, 0);
    });
  });
}

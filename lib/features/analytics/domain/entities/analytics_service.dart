import '../../../activities/domain/entities/activity.dart';
import '../../../activities/domain/entities/completion.dart';

class AnalyticsData {
  final int activitiesCompleted;
  final int activitiesPlanned;
  final double completionRate;
  final Duration totalActualTime;
  final Duration totalPlannedTime;
  final double timeVariance;
  final int currentStreak;
  final int longestStreak;
  final int skippedActivities;
  final double averageDelay;
  final double averageCompletion;
  final double averageProcrastinationScore;
  final Map<String, int> categoryCompletionCounts;
  final Map<String, Duration> categoryTimeSpent;
  final Map<String, double> categoryProcrastinationScores;
  final String mostProductiveDay;
  final String leastProductiveDay;
  final List<MapEntry<String, int>> activityRanking;

  const AnalyticsData({
    required this.activitiesCompleted,
    required this.activitiesPlanned,
    required this.completionRate,
    required this.totalActualTime,
    required this.totalPlannedTime,
    required this.timeVariance,
    required this.currentStreak,
    required this.longestStreak,
    required this.skippedActivities,
    required this.averageDelay,
    required this.averageCompletion,
    required this.averageProcrastinationScore,
    required this.categoryCompletionCounts,
    required this.categoryTimeSpent,
    required this.categoryProcrastinationScores,
    required this.mostProductiveDay,
    required this.leastProductiveDay,
    required this.activityRanking,
  });
}

class AnalyticsService {
  AnalyticsData compute({
    required List<Activity> activities,
    required List<Completion> completions,
    required Map<String, String> categoryNames,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final start = startDate ?? DateTime.now().subtract(const Duration(days: 7));
    final end = endDate ?? DateTime.now();

    final rangeCompletions = completions.where((c) =>
      c.completedAt.isAfter(start) && c.completedAt.isBefore(end)).toList();

    final rangeActivities = activities.where((a) =>
      a.createdAt.isAfter(start.subtract(const Duration(days: 365)))).toList();

    final completedCount = rangeCompletions.length;
    final plannedCount = _countPlannedInRange(rangeActivities, start, end);
    final completionRate = plannedCount > 0 ? completedCount / plannedCount : 0.0;

    var totalActual = Duration.zero;
    var totalPlanned = Duration.zero;
    for (final c in rangeCompletions) {
      totalActual += c.actualDuration;
      totalPlanned += c.plannedDuration;
    }

    final timeVariance = totalPlanned.inMinutes > 0
        ? ((totalActual.inMinutes - totalPlanned.inMinutes) / totalPlanned.inMinutes * 100)
        : 0.0;

    final currentStreak = _calculateCurrentStreak(rangeCompletions, end);
    final longestStreak = _calculateLongestStreak(rangeCompletions);
    final skipped = (plannedCount - completedCount).clamp(0, 1 << 31);

    final delays = rangeCompletions.where((c) => c.procrastinationScore > 0).map((c) => c.procrastinationScore).toList();
    final avgDelay = delays.isEmpty ? 0.0 : delays.reduce((a, b) => a + b) / delays.length;

    final avgCompletion = rangeCompletions.isEmpty
        ? 0.0
        : rangeCompletions.map((c) => c.partialProgress).reduce((a, b) => a + b) / rangeCompletions.length;

    final avgProcrastination = rangeCompletions.isEmpty
        ? 0.0
        : rangeCompletions.map((c) => c.procrastinationScore).reduce((a, b) => a + b) / rangeCompletions.length;

    // Build activity ID -> category ID lookup so we can group completions by category
    final activityToCategory = <String, String>{};
    for (final a in activities) {
      activityToCategory[a.id] = a.categoryId;
    }

    final categoryCounts = <String, int>{};
    final categoryTimes = <String, Duration>{};
    final categoryScores = <String, List<double>>{};

    for (final c in rangeCompletions) {
      final categoryId = activityToCategory[c.activityId];
      final catName = (categoryId != null ? categoryNames[categoryId] : null) ?? 'Unknown';
      categoryCounts[catName] = (categoryCounts[catName] ?? 0) + 1;
      categoryTimes[catName] = (categoryTimes[catName] ?? Duration.zero) + c.actualDuration;
      categoryScores.putIfAbsent(catName, () => []).add(c.procrastinationScore);
    }

    final catAvgScores = <String, double>{};
    for (final entry in categoryScores.entries) {
      catAvgScores[entry.key] = entry.value.reduce((a, b) => a + b) / entry.value.length;
    }

    final dayCounts = <String, int>{};
    for (final c in rangeCompletions) {
      final day = _dayName(c.completedAt.weekday);
      dayCounts[day] = (dayCounts[day] ?? 0) + 1;
    }

    String mostProductiveDay = 'N/A';
    String leastProductiveDay = 'N/A';
    if (dayCounts.isNotEmpty) {
      mostProductiveDay = dayCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      leastProductiveDay = dayCounts.entries.reduce((a, b) => a.value < b.value ? a : b).key;
    }

    final activityCompletions = <String, int>{};
    for (final c in rangeCompletions) {
      activityCompletions[c.activityId] = (activityCompletions[c.activityId] ?? 0) + 1;
    }
    final ranking = activityCompletions.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return AnalyticsData(
      activitiesCompleted: completedCount,
      activitiesPlanned: plannedCount,
      completionRate: completionRate,
      totalActualTime: totalActual,
      totalPlannedTime: totalPlanned,
      timeVariance: timeVariance,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      skippedActivities: skipped,
      averageDelay: avgDelay,
      averageCompletion: avgCompletion,
      averageProcrastinationScore: avgProcrastination,
      categoryCompletionCounts: categoryCounts,
      categoryTimeSpent: categoryTimes,
      categoryProcrastinationScores: catAvgScores,
      mostProductiveDay: mostProductiveDay,
      leastProductiveDay: leastProductiveDay,
      activityRanking: ranking.take(10).toList(),
    );
  }

  int _countPlannedInRange(List<Activity> activities, DateTime start, DateTime end) {
    int count = 0;
    for (final a in activities) {
      if (a.isArchived) continue;
      if (a.recurrenceType == RecurrenceType.none) {
        // One-shot activity: counts once if scheduled within the range.
        if (a.plannedStartTime != null &&
            a.plannedStartTime!.isAfter(start) &&
            a.plannedStartTime!.isBefore(end)) {
          count++;
        }
        continue;
      }
      final days = end.difference(start).inDays;
      for (var i = 0; i <= days; i++) {
        final day = start.add(Duration(days: i));
        if (a.recurrenceType == RecurrenceType.daily) {
          count++;
        } else if (a.recurrenceType == RecurrenceType.specificDays) {
          if (a.recurrenceDays.contains(day.weekday % 7)) count++;
        } else if (a.recurrenceType == RecurrenceType.weekly) {
          final plannedStart = a.plannedStartTime;
          if (plannedStart != null && day.weekday == plannedStart.weekday) {
            count++;
          }
        }
      }
    }
    return count;
  }

  int _calculateCurrentStreak(List<Completion> completions, DateTime end) {
    if (completions.isEmpty) return 0;

    final sorted = List<Completion>.from(completions)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final latest = sorted.first.completedAt;
    final latestDate = DateTime(latest.year, latest.month, latest.day);
    final endDate = DateTime(end.year, end.month, end.day);
    if (endDate.difference(latestDate).inDays > 1) return 0;

    int streak = 0;
    DateTime? expectedDate;

    for (final c in sorted) {
      final date = DateTime(c.completedAt.year, c.completedAt.month, c.completedAt.day);
      if (expectedDate == null) {
        expectedDate = date;
        streak = 1;
      } else if (expectedDate.difference(date).inDays == 1) {
        streak++;
        expectedDate = date;
      } else if (expectedDate.difference(date).inDays == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  int _calculateLongestStreak(List<Completion> completions) {
    if (completions.isEmpty) return 0;

    final sorted = List<Completion>.from(completions)
      ..sort((a, b) => a.completedAt.compareTo(b.completedAt));

    int longest = 0;
    int current = 0;
    DateTime? lastDate;

    for (final c in sorted) {
      final date = DateTime(c.completedAt.year, c.completedAt.month, c.completedAt.day);
      if (lastDate == null) {
        current = 1;
      } else {
        final diff = date.difference(lastDate).inDays;
        if (diff == 1) {
          current++;
        } else if (diff > 1) {
          longest = longest > current ? longest : current;
          current = 1;
        }
      }
      lastDate = date;
    }
    longest = longest > current ? longest : current;
    return longest;
  }

  String _dayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }
}

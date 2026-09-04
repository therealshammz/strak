import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:activity_tracker/features/habits/providers/habit_providers.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';
import 'package:activity_tracker/shared/widgets/shared_widgets.dart';
import 'package:activity_tracker/features/statistics/domain/entities/habit_stats.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: habitsAsync.when(
        data: (habits) {
          final activeHabits = habits.where((h) => !h.isArchived).toList();
          if (activeHabits.isEmpty) {
            return const EmptyState(
              icon: Icons.insights,
              title: 'No statistics yet',
              subtitle: 'Track habits to see your progress here',
            );
          }

          final stats = HabitStats.compute(activeHabits, DateTime.now().year);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Overview stats
              _buildOverviewStats(context, stats),
              const SizedBox(height: 20),

              // Streak chart
              _buildStreakChart(context, stats),
              const SizedBox(height: 20),

              // Monthly distribution
              _buildMonthlyChart(context, stats),
              const SizedBox(height: 20),

              // Weekday distribution
              _buildWeekdayChart(context, stats),
              const SizedBox(height: 20),

              // Per-habit breakdown
              _buildPerHabitStats(context, activeHabits, stats),
            ],
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Error', subtitle: e.toString()),
      ),
    );
  }

  Widget _buildOverviewStats(BuildContext context, HabitStats stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Total',
                    value: '${stats.total}',
                    icon: Icons.check_circle,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Active Days',
                    value: '${stats.activeDays}',
                    icon: Icons.calendar_today,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Consistency',
                    value: '${stats.consistency}%',
                    icon: Icons.favorite,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Current Streak',
                    value: '${stats.currentStreak}',
                    icon: Icons.local_fire_department,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Best Streak',
                    value: '${stats.bestStreak}',
                    icon: Icons.emoji_events,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Month Rate',
                    value: '${stats.monthRate}%',
                    icon: Icons.trending_up,
                    color: AppColors.secondaryLight,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakChart(BuildContext context, HabitStats stats) {
    final color = AppColors.primaryLight;
    final maxStreak = stats.streakSeries.isEmpty
        ? 1.0
        : stats.streakSeries.reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Streak (last 90 days)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(stats.streakSeries.length, (index) {
                  final value = stats.streakSeries[index];
                  final barHeight = maxStreak > 0 ? (value / maxStreak) * 100 : 0.0;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Container(
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: value > 0
                              ? color.withValues(alpha: 0.4 + (0.6 * barHeight / 100))
                              : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyChart(BuildContext context, HabitStats stats) {
    final color = AppColors.primaryLight;
    final maxCount = stats.monthly.isEmpty
        ? 1
        : stats.monthly.reduce((a, b) => a > b ? a : b);

    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Distribution',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(12, (index) {
                  final count = stats.monthly[index];
                  final barHeight = maxCount > 0 ? (count / maxCount) * 100 : 0;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: count > 0
                                    ? color.withValues(alpha: 0.4 + (0.6 * barHeight / 100))
                                    : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Text(
                            monthNames[index],
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                                  fontSize: 10,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdayChart(BuildContext context, HabitStats stats) {
    final color = AppColors.primaryLight;
    final maxCount = stats.weekday.isEmpty
        ? 1
        : stats.weekday.reduce((a, b) => a > b ? a : b);

    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekday Distribution',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: List.generate(7, (index) {
                final count = stats.weekday[index];
                final barHeight = maxCount > 0 ? (count / maxCount) * 100 : 0;
                return Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: count > 0
                                ? color.withValues(alpha: 0.4 + (0.6 * barHeight / 100))
                                : Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Text(
                        dayNames[index],
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                              fontSize: 10,
                            ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerHabitStats(BuildContext context, List<Habit> habits, HabitStats stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Per Habit',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            ...habits.map((habit) {
              final count = stats.perHabit[habit.id] ?? 0;
              final color = AppColors.getCategoryColor(habit.colorIndex);
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    habit.kind == HabitKind.negative
                        ? Icons.warning_amber
                        : habit.kind == HabitKind.quantitative
                            ? Icons.track_changes
                            : Icons.check_circle,
                    color: color,
                    size: 20,
                  ),
                ),
                title: Text(habit.name),
                subtitle: Text(
                  '${habit.currentStreak} current streak · ${habit.longestStreak} best',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                ),
                trailing: Text(
                  '$count',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

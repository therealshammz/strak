import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../providers/habit_providers.dart';
import '../../domain/entities/habit.dart';
import '../../../../core/providers.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class HabitDetailScreen extends ConsumerStatefulWidget {
  final String habitId;

  const HabitDetailScreen({super.key, required this.habitId});

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final habitAsync = ref.watch(habitListProvider);
    final checkins = ref.watch(habitCheckinsProvider(widget.habitId));
    final streak = ref.watch(habitStreakProvider(widget.habitId));
    final longestStreak = ref.watch(habitLongestStreakProvider(widget.habitId));
    final relapseCount = ref.watch(habitRelapseCountProvider(widget.habitId));
    final todayCheckin = ref.watch(habitTodayCheckinProvider(widget.habitId));

    return habitAsync.when(
      data: (habits) {
        final habit = habits.firstWhere(
          (h) => h.id == widget.habitId,
          orElse: () => Habit(id: '', name: 'Unknown', createdAt: DateTime.now(), updatedAt: DateTime.now()),
        );

        if (habit.id.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Habit')),
            body: const EmptyState(icon: Icons.error_outline, title: 'Habit not found', subtitle: ''),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(habit.name),
            actions: [
              PopupMenuButton(
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('Delete'),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Delete Habit'),
                          content: Text('Delete "${habit.name}"? All history will be lost.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Delete', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        final repo = ref.read(habitRepositoryProvider);
                        await repo.delete(habit.id);
                        ref.invalidate(habitListProvider);
                        if (context.mounted) context.pop();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Stats
              _buildStatsRow(context, streak, longestStreak, relapseCount),
              const SizedBox(height: 20),

              // Check-in buttons
              _buildCheckinButtons(context, ref, todayCheckin),
              const SizedBox(height: 20),

              // Calendar
              _buildCalendar(context, checkins),
              const SizedBox(height: 20),

              // History chart
              _buildHistoryChart(context, checkins),
              const SizedBox(height: 20),

              // Recent checkins
              _buildRecentCheckins(context, checkins),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
      loading: () => const Scaffold(body: LoadingWidget()),
      error: (e, _) => Scaffold(body: EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString())),
    );
  }

  Widget _buildStatsRow(BuildContext context, AsyncValue<int> streak, AsyncValue<int> longestStreak, AsyncValue<int> relapseCount) {
    return Row(
      children: [
        Expanded(child: StatCard(
          label: 'Current Streak',
          value: streak.when(data: (s) => '$s', loading: () => '-', error: (_, _) => '-'),
          icon: Icons.local_fire_department,
          color: Colors.orange,
        )),
        const SizedBox(width: 12),
        Expanded(child: StatCard(
          label: 'Longest Streak',
          value: longestStreak.when(data: (s) => '$s', loading: () => '-', error: (_, _) => '-'),
          icon: Icons.emoji_events,
          color: Colors.amber,
        )),
        const SizedBox(width: 12),
        Expanded(child: StatCard(
          label: 'Relapses',
          value: relapseCount.when(data: (s) => '$s', loading: () => '-', error: (_, _) => '-'),
          icon: Icons.warning_amber,
          color: Colors.red,
        )),
      ],
    );
  }

  Widget _buildCheckinButtons(BuildContext context, WidgetRef ref, AsyncValue<HabitCheckin?> todayCheckin) {
    final theme = Theme.of(context);
    final alreadyCheckedIn = todayCheckin.valueOrNull != null;
    final todayType = todayCheckin.valueOrNull?.type;

    if (alreadyCheckedIn) {
      final isClean = todayType == CheckinType.clean;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                isClean ? Icons.check_circle : Icons.warning_amber,
                color: isClean ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isClean ? 'Already checked in today — stayed clean' : 'Already checked in today — relapse recorded',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () async {
              final repo = ref.read(habitRepositoryProvider);
              try {
                await repo.checkin(widget.habitId, CheckinType.clean);
              } on StateError catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Already checked in today'), behavior: SnackBarBehavior.floating),
                  );
                }
                return;
              }
              ref.invalidate(habitCheckinsProvider(widget.habitId));
              ref.invalidate(habitStreakProvider(widget.habitId));
              ref.invalidate(habitTodayCheckinProvider(widget.habitId));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Stayed clean today!'), behavior: SnackBarBehavior.floating),
                );
              }
            },
            icon: const Icon(Icons.check_circle, size: 18),
            label: const Text('Stayed Clean'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green,
              minimumSize: const Size(0, 52),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: () async {
              final repo = ref.read(habitRepositoryProvider);
              try {
                await repo.checkin(widget.habitId, CheckinType.relapse);
              } on StateError catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Already checked in today'), behavior: SnackBarBehavior.floating),
                  );
                }
                return;
              }
              ref.invalidate(habitCheckinsProvider(widget.habitId));
              ref.invalidate(habitStreakProvider(widget.habitId));
              ref.invalidate(habitRelapseCountProvider(widget.habitId));
              ref.invalidate(habitTodayCheckinProvider(widget.habitId));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Relapse recorded. Stay strong!'), behavior: SnackBarBehavior.floating),
                );
              }
            },
            icon: const Icon(Icons.warning_amber, size: 18),
            label: const Text('Relapse'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              minimumSize: const Size(0, 52),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context, AsyncValue<List<HabitCheckin>> checkinsAsync) {
    final theme = Theme.of(context);
    return Card(
      child: checkinsAsync.when(
        data: (checkins) {
          final cleanDates = checkins
              .where((c) => c.type == CheckinType.clean)
              .map((c) => DateTime(c.checkedAt.year, c.checkedAt.month, c.checkedAt.day))
              .toSet();

          final relapseDates = checkins
              .where((c) => c.type == CheckinType.relapse)
              .map((c) => DateTime(c.checkedAt.year, c.checkedAt.month, c.checkedAt.day))
              .toSet();

          return TableCalendar(
            firstDay: DateTime(2020),
            lastDay: DateTime(2030),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            onFormatChanged: (format) => setState(() => _calendarFormat = format),
            onPageChanged: (focusedDay) => _focusedDay = focusedDay,
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, _) {
                final isClean = cleanDates.contains(day);
                final isRelapse = relapseDates.contains(day);
                if (isClean) {
                  return Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                    ),
                  );
                }
                if (isRelapse) {
                  return Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    ),
                  );
                }
                return null;
              },
            ),
          );
        },
        loading: () => const SizedBox(height: 300, child: Center(child: CircularProgressIndicator())),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
    );
  }

  Widget _buildHistoryChart(BuildContext context, AsyncValue<List<HabitCheckin>> checkinsAsync) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Last 30 Days', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: checkinsAsync.when(
                data: (checkins) {
                  final now = DateTime.now();
                  final dailyData = <int, int>{};
                  for (var i = 29; i >= 0; i--) {
                    dailyData[i] = 0;
                  }

                  for (final c in checkins) {
                    final daysAgo = now.difference(DateTime(c.checkedAt.year, c.checkedAt.month, c.checkedAt.day)).inDays;
                    if (daysAgo >= 0 && daysAgo < 30) {
                      if (c.type == CheckinType.clean) {
                        dailyData[29 - daysAgo] = (dailyData[29 - daysAgo] ?? 0) + 1;
                      }
                    }
                  }

                  final spots = dailyData.entries.map((e) =>
                    FlSpot(e.key.toDouble(), e.value.toDouble()),
                  ).toList();

                  return BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 3,
                      barTouchData: BarTouchData(enabled: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 5,
                            getTitlesWidget: (value, meta) {
                              return Text('${(29 - value.toInt())}d', style: theme.textTheme.bodySmall);
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      barGroups: spots.map((spot) => BarChartGroupData(
                        x: spot.x.toInt(),
                        barRods: [
                          BarChartRodData(
                            toY: spot.y,
                            color: Colors.green,
                            width: 8,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ],
                      )).toList(),
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(e.toString())),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentCheckins(BuildContext context, AsyncValue<List<HabitCheckin>> checkinsAsync) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent Activity', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            checkinsAsync.when(
              data: (checkins) {
                if (checkins.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No activity yet'),
                  );
                }
                return Column(
                  children: checkins.take(10).map((c) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      c.type == CheckinType.clean ? Icons.check_circle : Icons.warning_amber,
                      color: c.type == CheckinType.clean ? Colors.green : Colors.red,
                      size: 20,
                    ),
                    title: Text(
                      c.type == CheckinType.clean ? 'Stayed clean' : 'Relapse',
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      '${c.checkedAt.day}/${c.checkedAt.month}/${c.checkedAt.year}',
                      style: theme.textTheme.bodySmall,
                    ),
                  )).toList(),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (e, _) => Text(e.toString()),
            ),
          ],
        ),
      ),
    );
  }
}

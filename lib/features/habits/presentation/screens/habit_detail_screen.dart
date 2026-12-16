import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../providers/habit_providers.dart';
import '../../domain/entities/habit.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';
import 'package:activity_tracker/shared/widgets/celebration_overlay.dart';
import 'package:activity_tracker/shared/widgets/shared_widgets.dart';
import '../widgets/vacation_sheet.dart';
import 'package:activity_tracker/features/focus/providers/focus_providers.dart';
import 'package:activity_tracker/features/focus/domain/entities/focus_session.dart';

class HabitDetailScreen extends ConsumerStatefulWidget {
  final String habitId;

  const HabitDetailScreen({super.key, required this.habitId});

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  int _celebrationTrigger = 0;

  void _celebrate() {
    if (!mounted) return;
    setState(() => _celebrationTrigger++);
  }

  @override
  Widget build(BuildContext context) {
    final habitAsync = ref.watch(habitDetailProvider(widget.habitId));
    final streak = ref.watch(habitStreakProvider(widget.habitId));
    final longestStreak = ref.watch(habitLongestStreakProvider(widget.habitId));
    final totalCompletions = ref.watch(
      habitTotalCompletionsProvider(widget.habitId),
    );
    final moneySaved = ref.watch(habitMoneySavedProvider(widget.habitId));
    final cleanDays = ref.watch(habitCleanDaysProvider(widget.habitId));

    return habitAsync.when(
      data: (habit) {
        if (habit == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Habit')),
            body: const EmptyState(
              icon: Icons.error_outline,
              title: 'Habit not found',
              subtitle: '',
            ),
          );
        }

        final color = AppColors.getCategoryColor(habit.colorIndex);

        return Stack(
          children: [
            Scaffold(
              appBar: AppBar(
                title: Text(habit.name),
                actions: [
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: Text(habit.isArchived ? 'Unarchive' : 'Archive'),
                        onTap: () async {
                          final repo = ref.read(habitRepositoryProvider);
                          if (habit.isArchived) {
                            await repo.unarchive(habit.id);
                          } else {
                            await repo.archive(habit.id);
                          }
                          ref.invalidate(habitDetailProvider(widget.habitId));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  habit.isArchived
                                      ? 'Habit unarchived'
                                      : 'Habit archived',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                      ),
                      PopupMenuItem(
                        child: const Text('Delete'),
                        onTap: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Habit'),
                              content: Text(
                                'Delete "${habit.name}"? All history will be lost.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text(
                                    'Delete',
                                    style: TextStyle(color: Colors.red),
                                  ),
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
                  // Habit header
                  _buildHabitHeader(context, habit, color),
                  const SizedBox(height: 20),

                  // Streak summary
                  _buildStreakSummary(
                    context,
                    habit,
                    streak,
                    longestStreak,
                    totalCompletions,
                    color,
                  ),
                  const SizedBox(height: 20),

                  // Saved money for negative habits
                  if (habit.kind == HabitKind.negative && habit.hasCost)
                    _buildSavedMoney(context, habit, moneySaved, cleanDays),
                  if (habit.kind == HabitKind.negative && habit.hasCost)
                    const SizedBox(height: 20),

                  // Quantitative progress
                  if (habit.kind == HabitKind.quantitative)
                    _buildQuantProgress(context, habit, color),
                  if (habit.kind == HabitKind.quantitative)
                    const SizedBox(height: 20),

                  // Focus-only info
                  if (habit.focusOnly) _buildFocusInfo(context, habit, color),
                  if (habit.focusOnly) const SizedBox(height: 20),

                  // Substeps
                  if (habit.hasSubsteps)
                    _buildSubstepChecklist(context, habit, color),
                  if (habit.hasSubsteps) const SizedBox(height: 20),

                  // Reminders
                  if (habit.reminders.isNotEmpty)
                    _buildReminders(context, habit, color),
                  if (habit.reminders.isNotEmpty) const SizedBox(height: 20),

                  // Vacation info
                  if (habit.vacations.isNotEmpty)
                    _buildVacationInfo(context, habit, color),
                  if (habit.vacations.isNotEmpty) const SizedBox(height: 20),

                  // Add vacation button
                  _buildAddVacationButton(context, habit, color),
                  const SizedBox(height: 20),

                  // Calendar heatmap
                  _buildCalendar(context, habit, color),
                  const SizedBox(height: 20),

                  // History chart
                  _buildHistoryChart(context, habit, color),
                  const SizedBox(height: 20),

                  // Notes/journey
                  _buildNotesSection(context, habit, color),
                  const SizedBox(height: 20),

                  // Quick actions
                  _buildQuickActions(context, habit),
                  const SizedBox(height: 80),
                ],
              ),
              floatingActionButton: _buildFab(context, habit, color),
            ),
            Positioned.fill(
              child: CelebrationOverlay(trigger: _celebrationTrigger),
            ),
          ],
        );
      },
      loading: () => const Scaffold(body: LoadingWidget()),
      error: (e, _) => Scaffold(
        body: EmptyState(
          icon: Icons.error,
          title: 'Error',
          subtitle: e.toString(),
        ),
      ),
    );
  }

  Widget _buildHabitHeader(BuildContext context, Habit habit, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color,
                  child: Icon(
                    habit.kind == HabitKind.negative
                        ? Icons.warning_amber
                        : habit.kind == HabitKind.quantitative
                        ? Icons.track_changes
                        : Icons.check_circle,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (habit.description != null &&
                          habit.description!.isNotEmpty)
                        Text(
                          habit.description!,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant
                                    .withValues(alpha: 0.7),
                              ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (habit.category.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Chip(
                  label: Text(habit.category),
                  backgroundColor: color.withValues(alpha: 0.1),
                ),
              ),
            if (habit.isArchived)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Chip(
                  label: const Text('Archived'),
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakSummary(
    BuildContext context,
    Habit habit,
    int streak,
    int longestStreak,
    int totalCompletions,
    Color color,
  ) {
    final isNegative = habit.kind == HabitKind.negative;

    String formatStreak(int value) {
      switch (habit.interval) {
        case HabitInterval.weekly:
          return '$value ${value == 1 ? 'week' : 'weeks'}';
        case HabitInterval.monthly:
          return '$value ${value == 1 ? 'month' : 'months'}';
        default:
          return '$value ${value == 1 ? 'day' : 'days'}';
      }
    }

    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: 'Current',
            value: formatStreak(streak),
            icon: Icons.local_fire_department,
            color: color,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: 'Best',
            value: formatStreak(longestStreak),
            icon: Icons.emoji_events,
            color: Colors.amber,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: isNegative ? 'Relapses' : 'Total',
            value: '$totalCompletions',
            icon: isNegative ? Icons.warning_amber : Icons.check_circle,
            color: isNegative ? Colors.red : Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildSavedMoney(
    BuildContext context,
    Habit habit,
    double moneySaved,
    int cleanDays,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.savings, size: 24, color: Colors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Money Saved',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$cleanDays clean days · \$${habit.dailyCost.toStringAsFixed(2)}/day',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '\$${moneySaved.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantProgress(BuildContext context, Habit habit, Color color) {
    final today = DateTime.now();
    final dayKey = today.dayKey;
    final count = habit.completions[dayKey]?.count ?? 0;
    final target = habit.perDayTarget;
    final ratio = target <= 0 ? 0.0 : (count / target).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's Progress",
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: ratio,
              backgroundColor: color.withValues(alpha: 0.2),
              color: color,
              minHeight: 12,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 8),
            Text(
              '${habit.amountText(count)} / ${habit.amountText(target)} ${habit.unitLabel}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (habit.quantKind == QuantKind.water)
              _buildWaterCups(context, count, target.toInt(), color),
            if (habit.quantKind == QuantKind.reading)
              _buildReadingProgress(context, count, target, color),
          ],
        ),
      ),
    );
  }

  Widget _buildWaterCups(
    BuildContext context,
    double count,
    int target,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          for (int i = 0; i < target; i++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(
                i < count ? Icons.water_drop : Icons.water_drop_outlined,
                color: i < count
                    ? color
                    : Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReadingProgress(
    BuildContext context,
    double count,
    double target,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${count.toInt()} / ${target.toInt()} pages',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            '${((count / target) * 100).clamp(0, 100).toInt()}% complete',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFocusInfo(BuildContext context, Habit habit, Color color) {
    final focusSessionsAsync = ref.watch(
      focusSessionsByHabitProvider(habit.id),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Mode',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'This habit requires a ${habit.focusMinutes}-minute focus session to complete.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (habit.focusBreakMinutes > 0)
              Text(
                'Break: ${habit.focusBreakMinutes} minutes',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push('/focus?habitId=${habit.id}'),
              icon: const Icon(Icons.timer),
              label: const Text('Start Focus Session'),
            ),
            const SizedBox(height: 12),
            focusSessionsAsync.when(
              data: (sessions) {
                if (sessions.isEmpty) {
                  return Text(
                    'No focus sessions yet',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Sessions',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...sessions
                        .take(5)
                        .map(
                          (session) => ListTile(
                            leading: const Icon(Icons.timer, size: 20),
                            title: Text('${session.targetMinutes} min session'),
                            subtitle: Text(
                              '${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            trailing: Text(
                              formatDuration(session.seconds),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubstepChecklist(
    BuildContext context,
    Habit habit,
    Color color,
  ) {
    final today = DateTime.now();
    final dayKey = today.dayKey;
    final entry = habit.completions[dayKey];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's Steps",
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...habit.substeps.map((substep) {
              final isChecked = entry?.steps.contains(substep.id) ?? false;
              return CheckboxListTile(
                value: isChecked,
                onChanged: (value) async {
                  final wasCompleted = habit.isCompletedOn(today);
                  final repo = ref.read(habitRepositoryProvider);
                  await repo.setStep(
                    habit.id,
                    today,
                    substep.id,
                    value ?? false,
                  );
                  ref.invalidate(habitDetailProvider(widget.habitId));
                  if ((value ?? false) && !wasCompleted) {
                    final newSteps = {...?entry?.steps, substep.id};
                    if (habit.substeps.every((s) => newSteps.contains(s.id))) {
                      _celebrate();
                    }
                  }
                },
                title: Text(substep.title),
                activeColor: color,
                visualDensity: VisualDensity.compact,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildReminders(BuildContext context, Habit habit, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reminders',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...habit.reminders.map(
              (reminder) => ListTile(
                leading: Icon(Icons.notifications, color: color),
                title: Text(reminder.timeLabel),
                subtitle: Text(reminder.message),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVacationInfo(BuildContext context, Habit habit, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vacation Mode',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...habit.vacations.map(
              (vacation) => ListTile(
                leading: Icon(Icons.beach_access, color: color),
                title: Text('${vacation.start} to ${vacation.end}'),
                subtitle: vacation.isOngoing
                    ? const Text('Active')
                    : const Text('Scheduled'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final updated = habit.copyWith(
                      vacations: habit.vacations
                          .where((v) => v != vacation)
                          .toList(),
                    );
                    final repo = ref.read(habitRepositoryProvider);
                    await repo.update(updated);
                    ref.invalidate(habitDetailProvider(widget.habitId));
                  },
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddVacationButton(
    BuildContext context,
    Habit habit,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vacation',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Add vacation periods to pause habit tracking',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => VacationSheet(habit: habit),
                );
              },
              icon: const Icon(Icons.beach_access),
              label: const Text('Add Vacation'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar(BuildContext context, Habit habit, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activity',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TableCalendar(
              firstDay: habit.createdAt,
              lastDay: DateTime.now().add(const Duration(days: 30)),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              onFormatChanged: (format) =>
                  setState(() => _calendarFormat = format),
              onPageChanged: (focusedDay) => _focusedDay = focusedDay,
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: color.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                weekendTextStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, focusedDay) {
                  final dayKey = day.dayKey;
                  final entry = habit.completions[dayKey];
                  final isCompleted = habit.isCompletedOn(day);
                  final isNeutral = habit.isNeutralOn(day);

                  if (isNeutral) {
                    return Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }

                  if (isCompleted) {
                    return Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${entry?.count.toInt() ?? 1}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  return Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryChart(BuildContext context, Habit habit, Color color) {
    final today = DateTime.now();
    final startDate = today.subtract(const Duration(days: 29));

    final dailyData = <double>[];
    for (var i = 0; i < 30; i++) {
      final day = startDate.add(Duration(days: i));
      final count = habit.completions[day.dayKey]?.count ?? 0;
      dailyData.add(count);
    }

    final target = habit.effectiveTarget > 0 ? habit.effectiveTarget : 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last 30 Days',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(30, (index) {
                  final value = dailyData[index];
                  final barHeight = value <= 0
                      ? 0.0
                      : (value / target).clamp(0.0, 1.0) * 100;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: value > 0
                                    ? color.withValues(
                                        alpha: 0.4 + (0.6 * barHeight / 100),
                                      )
                                    : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Text(
                            '${startDate.add(Duration(days: index)).day}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                      .withValues(alpha: 0.5),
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

  Widget _buildNotesSection(BuildContext context, Habit habit, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notes',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              habit.description != null && habit.description!.isNotEmpty
                  ? habit.description!
                  : 'No notes yet. Add notes when editing this habit.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => context.push('/habits/${habit.id}/notes'),
              icon: const Icon(Icons.note),
              label: const Text('View all notes'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, Habit habit) {
    final color = AppColors.getCategoryColor(habit.colorIndex);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ActionButton(
                  icon: Icons.edit,
                  label: 'Edit',
                  color: color,
                  onTap: () => context.push('/habits/${habit.id}/edit'),
                ),
                _ActionButton(
                  icon: Icons.insights,
                  label: 'Stats',
                  color: AppColors.secondaryLight,
                  onTap: () => context.push('/statistics'),
                ),
                if (habit.kind == HabitKind.negative)
                  _ActionButton(
                    icon: Icons.history,
                    label: 'Journey',
                    color: Colors.orange,
                    onTap: () => context.push('/habits/${habit.id}/notes'),
                  ),
                if (habit.focusOnly)
                  _ActionButton(
                    icon: Icons.timer,
                    label: 'Focus',
                    color: Colors.blue,
                    onTap: () => context.push('/focus?habitId=${habit.id}'),
                  ),
                if (habit.kind == HabitKind.quantitative)
                  _ActionButton(
                    icon: Icons.insights,
                    label: 'Quant Stats',
                    color: Colors.purple,
                    onTap: () =>
                        context.push('/habits/${habit.id}/quant-stats'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget? _buildFab(BuildContext context, Habit habit, Color color) {
    if (habit.isArchived) return null;

    final today = DateTime.now();
    final isToday = habit.isCompletedOn(today);

    if (habit.kind == HabitKind.negative) {
      return FloatingActionButton.extended(
        onPressed: () async {
          final repo = ref.read(habitRepositoryProvider);
          await repo.toggleCompletion(habit.id, today);
          ref.invalidate(habitDetailProvider(widget.habitId));
          ref.invalidate(habitStreakProvider(widget.habitId));
          ref.invalidate(habitLongestStreakProvider(widget.habitId));
          ref.invalidate(habitTotalCompletionsProvider(widget.habitId));
          ref.invalidate(habitCleanDaysProvider(widget.habitId));
          ref.invalidate(habitMoneySavedProvider(widget.habitId));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isToday ? 'Relapse recorded' : 'Stayed clean today!',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        backgroundColor: isToday ? Colors.red : Colors.green,
        icon: Icon(isToday ? Icons.warning_amber : Icons.check_circle),
        label: Text(isToday ? 'Relapse' : 'Clean'),
      );
    }

    if (habit.kind == HabitKind.quantitative) {
      return FloatingActionButton.extended(
        onPressed: () async {
          final result = await showDialog<double>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Add ${habit.unitLabel}'),
              content: _QuantInputDialog(habit: habit),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
          if (result != null && result > 0) {
            final before = habit.completions[today.dayKey]?.count ?? 0;
            final repo = ref.read(habitRepositoryProvider);
            await repo.addProgress(habit.id, today, result);
            ref.invalidate(habitDetailProvider(widget.habitId));
            final target = habit.perDayTarget;
            if (target > 0 && before < target && before + result >= target) {
              _celebrate();
            }
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Added ${habit.amountText(result)} ${habit.unitLabel}',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        },
        backgroundColor: color,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      );
    }

    // Positive habit with substeps
    if (habit.hasSubsteps) {
      return null; // Substep checkboxes handle completion
    }

    return FloatingActionButton(
      onPressed: () async {
        final repo = ref.read(habitRepositoryProvider);
        await repo.toggleCompletion(habit.id, today);
        ref.invalidate(habitDetailProvider(widget.habitId));
        ref.invalidate(habitStreakProvider(widget.habitId));
        ref.invalidate(habitLongestStreakProvider(widget.habitId));
        ref.invalidate(habitTotalCompletionsProvider(widget.habitId));
        if (!isToday) _celebrate();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isToday ? 'Marked incomplete' : 'Completed!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      backgroundColor: isToday ? color.withValues(alpha: 0.3) : color,
      child: Icon(
        isToday ? Icons.check_circle : Icons.circle_outlined,
        color: isToday ? color : Colors.white,
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(icon, color: color, size: 20),
              onPressed: onTap,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QuantInputDialog extends StatefulWidget {
  final Habit habit;

  const _QuantInputDialog({required this.habit});

  @override
  State<_QuantInputDialog> createState() => _QuantInputDialogState();
}

class _QuantInputDialogState extends State<_QuantInputDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: 'Enter amount',
            suffixText: widget.habit.unitLabel,
          ),
          autofocus: true,
          onSubmitted: (value) {
            final parsed = double.tryParse(value.replaceAll(',', '.'));
            if (parsed != null && parsed > 0) {
              Navigator.pop(context, parsed);
            }
          },
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final preset in [0.5, 1, 2, 5, 10])
              ActionChip(
                label: Text('${preset.toInt()}'),
                onPressed: () {
                  _controller.text = preset.toString();
                },
              ),
          ],
        ),
      ],
    );
  }
}

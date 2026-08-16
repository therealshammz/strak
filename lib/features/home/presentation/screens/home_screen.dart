import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import '../../../activities/providers/activity_providers.dart';
import '../../../activities/domain/entities/activity.dart';
import '../../../activities/domain/entities/completion.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../../shared/utils/activity_helpers.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_colors.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(todayActivitiesProvider);
    final completions = ref.watch(todayCompletionCountProvider);
    final todayCompletions = ref.watch(todayCompletionsMapProvider);
    final timerState = ref.watch(activeTimerProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),
            SliverToBoxAdapter(
              child: _buildProgressSection(context, ref, activities, completions),
            ),
            if (timerState != null) SliverToBoxAdapter(child: _buildTimerBanner(context, ref, timerState)),
            SliverToBoxAdapter(child: const SizedBox(height: 4)),
            activities.when(
              data: (list) {
                if (list.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.task_alt,
                      title: 'No activities for today',
                      subtitle: 'Create your first activity to start tracking your day',
                      action: FilledButton.icon(
                        onPressed: () => context.push('/activities/new'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Activity'),
                      ),
                    ),
                  );
                }

                final overdue = list.where((a) =>
                  a.deadline != null && a.deadline!.isBefore(DateTime.now())).toList();
                final overdueIds = overdue.map((a) => a.id).toSet();
                final pending = list.where((a) =>
                  !overdueIds.contains(a.id) &&
                  (a.completionType == CompletionType.binary ||
                   a.completionType == CompletionType.partial)).toList();
                final completionsMap = todayCompletions.valueOrNull ?? {};

                return SliverList(
                  delegate: SliverChildListDelegate([
                    if (overdue.isNotEmpty) ...[
                      SectionHeader(
                        title: 'Overdue (${overdue.length})',
                        trailing: Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 16),
                      ),
                      ...overdue.map((a) => _buildActivityTile(context, ref, a, completionsMap: completionsMap, isOverdue: true)),
                    ],
                    if (pending.isNotEmpty) ...[
                      SectionHeader(
                        title: 'Today (${pending.length})',
                        trailing: TextButton(
                          onPressed: () => context.push('/activities'),
                          child: const Text('See all'),
                        ),
                      ),
                      ...pending.map((a) => _buildActivityTile(context, ref, a, completionsMap: completionsMap)),
                    ],
                    const SizedBox(height: 100),
                  ]),
                );
              },
              loading: () => const SliverToBoxAdapter(child: LoadingWidget()),
              error: (e, _) => SliverToBoxAdapter(child: EmptyState(
                icon: Icons.error_outline,
                title: 'Something went wrong',
                subtitle: e.toString(),
              )),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/activities/new'),
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final dateFormat = DateFormat('EEEE, MMMM d');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateFormat.format(now),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Today\'s Focus',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Activity>> activities,
    AsyncValue<int> completions,
  ) {
    final theme = Theme.of(context);
    final todayCount = completions.valueOrNull ?? 0;
    final totalToday = activities.valueOrNull?.length ?? 1;
    final remaining = (totalToday - todayCount).clamp(0, totalToday);
    final progress = totalToday > 0 ? todayCount / totalToday : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircularPercentIndicator(
                radius: 42,
                lineWidth: 8,
                percent: progress.clamp(0.0, 1.0),
                animation: true,
                animationDuration: 800,
                circularStrokeCap: CircularStrokeCap.round,
                progressColor: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                center: Text(
                  '${(progress * 100).toInt()}%',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatRow(context, Icons.check_circle_outline, 'Completed', '$todayCount', AppColors.success),
                    const SizedBox(height: 8),
                    _buildStatRow(context, Icons.pending_outlined, 'Remaining', '$remaining', AppColors.warning),
                    const SizedBox(height: 8),
                    _buildStatRow(context, Icons.calendar_today, 'Total Today', '$totalToday', theme.colorScheme.primary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(BuildContext context, IconData icon, String label, String value, Color color) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const Spacer(),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildTimerBanner(BuildContext context, WidgetRef ref, TimerState timer) {
    final theme = Theme.of(context);
    final minutes = timer.remaining.inMinutes;
    final seconds = timer.remaining.inSeconds % 60;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Card(
        color: timer.isBreak
            ? AppColors.success.withValues(alpha: 0.08)
            : theme.colorScheme.error.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: timer.isBreak
                      ? AppColors.success.withValues(alpha: 0.15)
                      : theme.colorScheme.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  timer.isBreak ? Icons.coffee_rounded : Icons.timer_rounded,
                  size: 18,
                  color: timer.isBreak ? AppColors.success : theme.colorScheme.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timer.isBreak ? 'Break Time' : timer.activityTitle,
                      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: timer.isBreak ? AppColors.success : theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  ref.read(activeTimerProvider.notifier).togglePause();
                },
                icon: Icon(timer.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityTile(BuildContext context, WidgetRef ref, Activity activity, {Map<String, Completion> completionsMap = const {}, bool isOverdue = false}) {
    final theme = Theme.of(context);
    final isPartial = activity.completionType == CompletionType.partial;
    final existingCompletion = completionsMap[activity.id];
    final currentProgress = existingCompletion?.partialProgress;

    return Card(
      child: ListTile(
        leading: isPartial
            ? GestureDetector(
                onTap: () => _showPartialCompletionDialog(context, ref, activity, currentProgress: currentProgress),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: currentProgress != null
                        ? theme.colorScheme.primary.withValues(alpha: 0.15)
                        : Colors.transparent,
                    border: Border.all(
                      color: isOverdue ? AppColors.warning : theme.colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      currentProgress != null ? '${(currentProgress * 100).toInt()}%' : '—',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isOverdue ? AppColors.warning : theme.colorScheme.primary,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
              )
            : GestureDetector(
                onTap: () => _toggleActivity(context, ref, activity),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isOverdue ? AppColors.warning : theme.colorScheme.primary,
                      width: 2,
                    ),
                  ),
                ),
              ),
        title: Text(
          activity.title,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          _getSubtitle(activity),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activity.completionType == CompletionType.timer)
              IconButton(
                onPressed: () => _startTimer(context, ref, activity),
                icon: Icon(Icons.play_circle_outline, color: theme.colorScheme.primary),
              ),
            Icon(Icons.chevron_right, color: theme.colorScheme.outline, size: 20),
          ],
        ),
        onTap: () => context.push('/activities/${activity.id}'),
      ),
    );
  }

  String _getSubtitle(Activity activity) {
    final parts = <String>[];
    if (activity.plannedStartTime != null) {
      parts.add(DateFormat('h:mm a').format(activity.plannedStartTime!));
    }
    parts.add(priorityLabel(activity.priority));
    if (activity.deadline != null) {
      parts.add('Due ${DateFormat('MMM d').format(activity.deadline!)}');
    }
    return parts.join(' · ');
  }

  void _showPartialCompletionDialog(BuildContext context, WidgetRef ref, Activity activity, {double? currentProgress}) {
    final existingProgress = currentProgress ?? 0.0;
    double sliderValue = existingProgress;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (innerContext, setDialogState) {
            final theme = Theme.of(dialogContext);
            return AlertDialog(
              title: Text(activity.title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(sliderValue * 100).toInt()}%',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Slider(
                    value: sliderValue,
                    min: 0.0,
                    max: 1.0,
                    divisions: 100,
                    label: '${(sliderValue * 100).toInt()}%',
                    onChanged: (value) {
                      setDialogState(() {
                        sliderValue = value;
                      });
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('0%', style: theme.textTheme.bodySmall),
                      Text('100%', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
              actions: [
                if (currentProgress != null)
                  TextButton(
                    onPressed: () async {
                      final repo = ref.read(completionRepositoryProvider);
                      final existing = await repo.getTodayCompletionForActivity(activity.id);
                      if (existing != null) {
                        await repo.delete(existing.id);
                      }
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                      ref.invalidate(todayActivitiesProvider);
                      ref.invalidate(todayCompletionCountProvider);
                      ref.invalidate(completionListProvider);
                      ref.invalidate(todayCompletionsMapProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${activity.title} progress cleared'),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      }
                    },
                    child: const Text('Clear'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await _recordPartialCompletion(context, ref, activity, sliderValue);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _recordPartialCompletion(BuildContext context, WidgetRef ref, Activity activity, double progress) async {
    final repo = ref.read(completionRepositoryProvider);

    // Delete existing completion for today if any, then record new one
    final existing = await repo.getTodayCompletionForActivity(activity.id);
    if (existing != null) {
      await repo.delete(existing.id);
    }

    final engine = ref.read(procrastinationEngineProvider);
    final procrastinationScore = engine.calculateScore(
      plannedStartTime: activity.plannedStartTime,
      actualStartTime: DateTime.now(),
      deadline: activity.deadline,
    );

    await repo.recordCompletion(
      activityId: activity.id,
      completionType: CompletionType.partial,
      partialProgress: progress,
      plannedDuration: activity.plannedDuration,
      plannedStartTime: activity.plannedStartTime,
      deadline: activity.deadline,
      procrastinationScore: procrastinationScore,
    );

    ref.invalidate(todayActivitiesProvider);
    ref.invalidate(todayCompletionCountProvider);
    ref.invalidate(completionListProvider);
    ref.invalidate(todayCompletionsMapProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${activity.title} — ${(progress * 100).toInt()}% complete'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _toggleActivity(BuildContext context, WidgetRef ref, Activity activity) async {
    try {
      final repo = ref.read(completionRepositoryProvider);

      final existing = await repo.getTodayCompletionForActivity(activity.id);

      if (existing != null) {
        // Already completed today — toggle off
        await repo.delete(existing.id);

        ref.invalidate(todayActivitiesProvider);
        ref.invalidate(todayCompletionCountProvider);
        ref.invalidate(completionListProvider);
        ref.invalidate(todayCompletionsMapProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${activity.title} marked incomplete'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
        return;
      }

      // Not yet completed today — record completion
      final engine = ref.read(procrastinationEngineProvider);

      final procrastinationScore = engine.calculateScore(
        plannedStartTime: activity.plannedStartTime,
        actualStartTime: DateTime.now(),
        deadline: activity.deadline,
      );

      await repo.recordCompletion(
        activityId: activity.id,
        completionType: activity.completionType,
        plannedDuration: activity.plannedDuration,
        plannedStartTime: activity.plannedStartTime,
        deadline: activity.deadline,
        procrastinationScore: procrastinationScore,
      );

      ref.invalidate(todayActivitiesProvider);
      ref.invalidate(todayCompletionCountProvider);
      ref.invalidate(completionListProvider);
      ref.invalidate(todayCompletionsMapProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${activity.title} completed!'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _startTimer(BuildContext context, WidgetRef ref, Activity activity) {
    ref.read(activeTimerProvider.notifier).start(
      activityId: activity.id,
      activityTitle: activity.title,
      plannedDuration: activity.plannedDuration,
    );
  }
}

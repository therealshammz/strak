import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/completion.dart';
import '../../domain/entities/subtask.dart';
import '../../../../core/providers.dart';
import '../../../../core/database/notification_service.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../../shared/utils/activity_helpers.dart';
import '../../../../core/theme/app_colors.dart';

class ActivityDetailScreen extends ConsumerStatefulWidget {
  final String activityId;

  const ActivityDetailScreen({super.key, required this.activityId});

  @override
  ConsumerState<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends ConsumerState<ActivityDetailScreen> {
  Activity? _activity;
  List<Subtask> _subtasks = [];
  Completion? _todayCompletion;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final repo = ref.read(activityRepositoryProvider);
    final activity = await repo.getById(widget.activityId);
    if (activity != null && mounted) {
      final subtaskRepo = ref.read(subtaskRepositoryProvider);
      final subtasks = await subtaskRepo.getByActivity(activity.id);
      final completionRepo = ref.read(completionRepositoryProvider);
      final todayCompletion = await completionRepo.getTodayCompletionForActivity(activity.id);
      setState(() {
        _activity = activity;
        _subtasks = subtasks;
        _todayCompletion = todayCompletion;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: LoadingWidget());
    if (_activity == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Activity')),
        body: const EmptyState(icon: Icons.error_outline, title: 'Activity not found', subtitle: ''),
      );
    }

    final activity = _activity!;
    final timerState = ref.watch(activeTimerProvider);
    final isThisActivityTimer = timerState != null && timerState.activityId == activity.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(activity.title),
        actions: [
          IconButton(
            onPressed: () => context.push('/activities/${activity.id}/edit'),
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Text('Duplicate'),
                onTap: () async {
                  final repo = ref.read(activityRepositoryProvider);
                  await repo.duplicate(activity);
                  ref.invalidate(activityListProvider);
                },
              ),
              PopupMenuItem(
                child: Text(activity.isArchived ? 'Unarchive' : 'Archive'),
                onTap: () async {
                  final repo = ref.read(activityRepositoryProvider);
                  if (activity.isArchived) {
                    await repo.unarchive(activity.id);
                    try {
                      await NotificationService.syncActivityReminder(
                        activityId: activity.id,
                        title: activity.title,
                        hasReminder: activity.hasReminder,
                        plannedStartTime: activity.plannedStartTime,
                        reminderMinutesBefore: activity.reminderMinutesBefore,
                      );
                    } catch (e) {
                      debugPrint('Reminder reschedule failed: $e');
                    }
                  } else {
                    await repo.archive(activity.id);
                    try {
                      await NotificationService.cancelReminder(
                        NotificationService.activityReminderId(activity.id),
                      );
                    } catch (e) {
                      debugPrint('Reminder cancel failed: $e');
                    }
                  }
                  ref.invalidate(activityListProvider);
                  if (context.mounted) context.pop();
                },
              ),
              PopupMenuItem(
                child: Text('Delete', style: TextStyle(color: AppColors.error)),
                onTap: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Activity'),
                      content: Text('Delete "${activity.title}"? This cannot be undone.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text('Delete', style: TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    final repo = ref.read(activityRepositoryProvider);
                    await repo.delete(activity.id);
                    try {
                      await NotificationService.cancelReminder(
                        NotificationService.activityReminderId(activity.id),
                      );
                    } catch (e) {
                      debugPrint('Reminder cancel failed: $e');
                    }
                    ref.invalidate(activityListProvider);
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
          _buildStatusChips(context, activity),
          const SizedBox(height: 16),

          _buildInfoSection(context, activity),
          const SizedBox(height: 16),

          if (activity.completionType == CompletionType.timer)
            _buildTimerSection(context, activity, isThisActivityTimer ? timerState : null),
          if (activity.completionType == CompletionType.timer)
            const SizedBox(height: 16),

          if (_subtasks.isNotEmpty) ...[
            _buildSubtaskSection(context),
            const SizedBox(height: 16),
          ],

          if (activity.notes != null && activity.notes!.isNotEmpty) ...[
            _buildNotesSection(context, activity),
            const SizedBox(height: 16),
          ],

          if (!activity.isArchived) ...[
            if (activity.completionType == CompletionType.partial)
              _buildPartialCompletionSection(context, activity)
            else
              FilledButton.icon(
                onPressed: () => _completeActivity(context, activity),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Mark as Complete'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildStatusChips(BuildContext context, Activity activity) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Chip(
          avatar: Icon(Icons.category_outlined, size: 16, color: AppColors.getCategoryColor(0)),
          label: Text(activity.categoryId.replaceAll('cat_', '').toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5),
          ),
        ),
        Chip(
          avatar: Icon(Icons.flag_outlined, size: 16, color: priorityColor(activity.priority)),
          label: Text(priorityLabel(activity.priority)),
        ),
        Chip(
          avatar: const Icon(Icons.timer_outlined, size: 16),
          label: Text(completionTypeLabel(activity.completionType)),
        ),
        if (activity.isArchived)
          Chip(
            avatar: const Icon(Icons.archive_outlined, size: 16),
            label: const Text('Archived'),
          ),
      ],
    );
  }

  Widget _buildInfoSection(BuildContext context, Activity activity) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (activity.description.isNotEmpty)
              _infoRow(context, Icons.description_outlined, 'Description', activity.description),
            _infoRow(context, Icons.timer_outlined, 'Duration', durationText(activity.plannedDuration)),
            if (activity.plannedStartTime != null)
              _infoRow(context, Icons.access_time, 'Starts', DateFormat('MMM d, h:mm a').format(activity.plannedStartTime!)),
            if (activity.deadline != null)
              _infoRow(context, Icons.event_outlined, 'Deadline', DateFormat('MMM d, h:mm a').format(activity.deadline!)),
            _infoRow(context, Icons.repeat, 'Recurrence', recurrenceLabel(activity.recurrenceType)),
            if (activity.hasReminder)
              _infoRow(context, Icons.notifications_outlined, 'Reminder', '${activity.reminderMinutesBefore} min before'),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const Spacer(),
          Flexible(child: Text(value, style: theme.textTheme.bodyMedium, textAlign: TextAlign.end)),
        ],
      ),
    );
  }

  Widget _buildTimerSection(BuildContext context, Activity activity, TimerState? timerState) {
    final theme = Theme.of(context);
    final isActive = timerState != null;
    final isRunning = isActive && timerState.isRunning;
    final remaining = isActive ? timerState.remaining : activity.plannedDuration;
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    final totalSeconds = activity.plannedDuration.inSeconds;
    final progress = totalSeconds > 0 ? 1 - (remaining.inSeconds / totalSeconds) : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Text('Pomodoro Timer', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                if (isActive && timerState.isBreak) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('Break', style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 8,
                    backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isRunning ? theme.colorScheme.primary : theme.colorScheme.outline,
                    ),
                  ),
                ),
                Text(
                  '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filled(
                  onPressed: isActive
                      ? () => ref.read(activeTimerProvider.notifier).togglePause()
                      : _startTimer,
                  icon: Icon(isRunning ? Icons.pause : Icons.play_arrow, size: 28),
                ),
                const SizedBox(width: 16),
                IconButton.filledTonal(
                  onPressed: () => ref.read(activeTimerProvider.notifier).reset(),
                  icon: const Icon(Icons.stop, size: 24),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _startTimer() {
    ref.read(activeTimerProvider.notifier).start(
      activityId: _activity!.id,
      activityTitle: _activity!.title,
      plannedDuration: _activity!.plannedDuration,
    );
  }

  Widget _buildSubtaskSection(BuildContext context) {
    final theme = Theme.of(context);
    final completed = _subtasks.where((s) => s.isCompleted).length;
    final total = _subtasks.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Subtasks', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('$completed/$total', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: total > 0 ? completed / total : 0,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            ..._subtasks.map((subtask) => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: subtask.isCompleted,
              onChanged: (value) async {
                final repo = ref.read(subtaskRepositoryProvider);
                await repo.toggleComplete(subtask.id, value ?? false);
                _loadData();
              },
              title: Text(
                subtask.title,
                style: TextStyle(
                  decoration: subtask.isCompleted ? TextDecoration.lineThrough : null,
                  color: subtask.isCompleted ? theme.colorScheme.outline : null,
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesSection(BuildContext context, Activity activity) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notes', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(activity.notes!, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _buildPartialCompletionSection(BuildContext context, Activity activity) {
    final currentProgress = _todayCompletion?.partialProgress ?? 0.0;

    return _PartialCompletionCard(
      activityTitle: activity.title,
      initialProgress: currentProgress,
      hasExistingCompletion: _todayCompletion != null,
      onSave: (progress) async {
        final repo = ref.read(completionRepositoryProvider);
        final engine = ref.read(procrastinationEngineProvider);

        // Delete existing completion for today if any
        if (_todayCompletion != null) {
          await repo.delete(_todayCompletion!.id);
        }

        final score = engine.calculateScore(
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
          procrastinationScore: score,
        );

        ref.invalidate(activityListProvider);
        ref.invalidate(todayActivitiesProvider);
        ref.invalidate(todayCompletionCountProvider);
        ref.invalidate(completionListProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${activity.title} — ${(progress * 100).toInt()}% complete'),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      },
      onClear: () async {
        if (_todayCompletion != null) {
          final repo = ref.read(completionRepositoryProvider);
          await repo.delete(_todayCompletion!.id);

          ref.invalidate(activityListProvider);
          ref.invalidate(todayActivitiesProvider);
          ref.invalidate(todayCompletionCountProvider);
          ref.invalidate(completionListProvider);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${activity.title} progress cleared'),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        }
      },
    );
  }

  Future<void> _completeActivity(BuildContext context, Activity activity) async {
    final repo = ref.read(completionRepositoryProvider);
    final engine = ref.read(procrastinationEngineProvider);
    final timerState = ref.read(activeTimerProvider);
    final isThisActivityTimer = timerState != null && timerState.activityId == activity.id;

    final score = engine.calculateScore(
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
      procrastinationScore: score,
      actualDuration: activity.completionType == CompletionType.timer
          ? Duration(seconds: activity.plannedDuration.inSeconds - (isThisActivityTimer ? timerState.remaining.inSeconds : 0))
          : Duration.zero,
    );

    if (isThisActivityTimer) {
      ref.read(activeTimerProvider.notifier).stop();
    }

    ref.invalidate(activityListProvider);
    ref.invalidate(todayActivitiesProvider);
    ref.invalidate(todayCompletionCountProvider);
    ref.invalidate(completionListProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${activity.title} completed!'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      context.pop();
    }
  }
}

class _PartialCompletionCard extends StatefulWidget {
  final String activityTitle;
  final double initialProgress;
  final bool hasExistingCompletion;
  final Future<void> Function(double progress) onSave;
  final Future<void> Function() onClear;

  const _PartialCompletionCard({
    required this.activityTitle,
    required this.initialProgress,
    required this.hasExistingCompletion,
    required this.onSave,
    required this.onClear,
  });

  @override
  State<_PartialCompletionCard> createState() => _PartialCompletionCardState();
}

class _PartialCompletionCardState extends State<_PartialCompletionCard> {
  late double _sliderValue;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _sliderValue = widget.initialProgress;
  }

  @override
  void didUpdateWidget(covariant _PartialCompletionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProgress != widget.initialProgress) {
      _sliderValue = widget.initialProgress;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.linear_scale_rounded, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Progress',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  '${(_sliderValue * 100).toInt()}%',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Slider(
              value: _sliderValue,
              min: 0.0,
              max: 1.0,
              divisions: 100,
              label: '${(_sliderValue * 100).toInt()}%',
              onChanged: (value) {
                setState(() {
                  _sliderValue = value;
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
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.hasExistingCompletion)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () async {
                              setState(() => _isSaving = true);
                              await widget.onClear();
                              if (mounted) setState(() => _isSaving = false);
                            },
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text('Clear'),
                    ),
                  ),
                if (widget.hasExistingCompletion) const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isSaving
                        ? null
                        : () async {
                            setState(() => _isSaving = true);
                            await widget.onSave(_sliderValue);
                            if (mounted) setState(() => _isSaving = false);
                          },
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

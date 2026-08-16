import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../../shared/utils/activity_helpers.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_colors.dart';

class ActivityListScreen extends ConsumerWidget {
  const ActivityListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(activityListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activities'),
        actions: [
          IconButton(
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.search, size: 22),
          ),
        ],
      ),
      body: activities.when(
        data: (list) {
          final active = list.where((a) => !a.isArchived).toList();
          final archived = list.where((a) => a.isArchived).toList();

          if (active.isEmpty) {
            return EmptyState(
              icon: Icons.task_alt,
              title: 'No activities yet',
              subtitle: 'Create your first activity to start tracking your progress',
              action: FilledButton.icon(
                onPressed: () => context.push('/activities/new'),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Activity'),
              ),
            );
          }

          return CustomScrollView(
            slivers: [
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final activity = active[index];
                    return _ActivityTile(activity: activity);
                  },
                  childCount: active.length,
                ),
              ),
              if (archived.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: SectionHeader(title: 'Archived'),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final activity = archived[index];
                      return _ActivityTile(activity: activity, isArchived: true);
                    },
                    childCount: archived.length,
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Error',
          subtitle: e.toString(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/activities/new'),
        child: const Icon(Icons.add, size: 24),
      ),
    );
  }
}

class _ActivityTile extends ConsumerWidget {
  final Activity activity;
  final bool isArchived;

  const _ActivityTile({required this.activity, this.isArchived = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        leading: Container(
          width: 4,
          height: 36,
          decoration: BoxDecoration(
            color: priorityColor(activity.priority),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        title: Text(
          activity.title,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            decoration: isArchived ? TextDecoration.lineThrough : null,
            color: isArchived ? theme.colorScheme.outline : null,
          ),
        ),
        subtitle: Text(
          _getSubtitleText(activity),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (activity.completionType == CompletionType.timer)
              Icon(Icons.timer, size: 14, color: theme.colorScheme.outline),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: theme.colorScheme.outline, size: 20),
          ],
        ),
        onTap: () => context.push('/activities/${activity.id}'),
        onLongPress: () => _showContextMenu(context, ref),
      ),
    );
  }

  String _getSubtitleText(Activity activity) {
    final parts = <String>[];
    if (activity.plannedStartTime != null) {
      parts.add(DateFormat('MMM d, h:mm a').format(activity.plannedStartTime!));
    }
    parts.add(durationText(activity.plannedDuration));
    if (activity.deadline != null) {
      parts.add('Due ${DateFormat('MMM d').format(activity.deadline!)}');
    }
    return parts.join(' · ');
  }

  void _showContextMenu(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                context.push('/activities/${activity.id}/edit');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: const Text('Duplicate'),
              onTap: () async {
                Navigator.pop(context);
                final repo = ref.read(activityRepositoryProvider);
                await repo.duplicate(activity);
                ref.invalidate(activityListProvider);
              },
            ),
            if (!isArchived)
              ListTile(
                leading: const Icon(Icons.archive_outlined),
                title: const Text('Archive'),
                onTap: () async {
                  Navigator.pop(context);
                  final repo = ref.read(activityRepositoryProvider);
                  await repo.archive(activity.id);
                  ref.invalidate(activityListProvider);
                },
              ),
            if (isArchived)
              ListTile(
                leading: const Icon(Icons.unarchive_outlined),
                title: const Text('Unarchive'),
                onTap: () async {
                  Navigator.pop(context);
                  final repo = ref.read(activityRepositoryProvider);
                  await repo.unarchive(activity.id);
                  ref.invalidate(activityListProvider);
                },
              ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: AppColors.error),
              title: Text('Delete', style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(context);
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
                  ref.invalidate(activityListProvider);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

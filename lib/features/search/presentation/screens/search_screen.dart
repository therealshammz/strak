import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../activities/providers/activity_providers.dart';
import '../../../activities/domain/entities/activity.dart';
import '../../../../shared/utils/activity_helpers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  ActivityPriority? _priorityFilter;
  bool _showArchived = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(activityListProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search activities...',
            border: InputBorder.none,
          ),
          onChanged: (v) => ref.read(searchQueryProvider.notifier).state = v,
        ),
        actions: [
          IconButton(
            onPressed: () => _showFilterSheet(context),
            icon: const Icon(Icons.filter_list, size: 22),
          ),
        ],
      ),
      body: activities.when(
        data: (allActivities) {
          var results = allActivities;

          if (searchQuery.isNotEmpty) {
            results = results.where((a) =>
              a.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
              a.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
              (a.notes?.toLowerCase().contains(searchQuery.toLowerCase()) ?? false)
            ).toList();
          }

          if (_priorityFilter != null) {
            results = results.where((a) => a.priority == _priorityFilter).toList();
          }

          if (!_showArchived) {
            results = results.where((a) => !a.isArchived).toList();
          }

          if (results.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.search_off,
                      size: 36,
                      color: theme.colorScheme.primary.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    searchQuery.isEmpty ? 'Type to search' : 'No results found',
                    style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            itemCount: results.length,
            itemBuilder: (context, index) {
              final activity = results[index];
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
                  title: Text(activity.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    _getSubtitle(activity),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  trailing: Icon(Icons.chevron_right, color: theme.colorScheme.outline, size: 20),
                  onTap: () => context.push('/activities/${activity.id}'),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filters', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Text('Priority', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _priorityFilter == null,
                      onSelected: (_) => setSheetState(() => _priorityFilter = null),
                    ),
                    FilterChip(
                      label: const Text('Low'),
                      selected: _priorityFilter == ActivityPriority.low,
                      onSelected: (_) => setSheetState(() => _priorityFilter = ActivityPriority.low),
                    ),
                    FilterChip(
                      label: const Text('Medium'),
                      selected: _priorityFilter == ActivityPriority.medium,
                      onSelected: (_) => setSheetState(() => _priorityFilter = ActivityPriority.medium),
                    ),
                    FilterChip(
                      label: const Text('High'),
                      selected: _priorityFilter == ActivityPriority.high,
                      onSelected: (_) => setSheetState(() => _priorityFilter = ActivityPriority.high),
                    ),
                    FilterChip(
                      label: const Text('Urgent'),
                      selected: _priorityFilter == ActivityPriority.urgent,
                      onSelected: (_) => setSheetState(() => _priorityFilter = ActivityPriority.urgent),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show archived'),
                  value: _showArchived,
                  onChanged: (v) => setSheetState(() => _showArchived = v),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    setState(() {});
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
                  child: const Text('Apply Filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getSubtitle(Activity activity) {
    final parts = <String>[];
    if (activity.plannedStartTime != null) {
      parts.add(DateFormat('MMM d, h:mm a').format(activity.plannedStartTime!));
    }
    parts.add(priorityLabel(activity.priority));
    return parts.join(' · ');
  }
}

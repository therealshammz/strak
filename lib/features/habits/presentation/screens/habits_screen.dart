import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/habit_providers.dart';
import '../../domain/entities/habit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights),
            onPressed: () => context.push('/statistics'),
          ),
        ],
      ),
      body: habits.when(
        data: (list) {
          final activeHabits = list.where((h) => !h.isArchived).toList();
          final archivedHabits = list.where((h) => h.isArchived).toList();

          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.self_improvement,
              title: 'No habits tracked',
              subtitle: 'Start tracking a habit you want to build or quit',
              action: FilledButton.icon(
                onPressed: () => context.push('/habits/new'),
                icon: const Icon(Icons.add),
                label: const Text('Add Habit'),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (activeHabits.isNotEmpty) ...[
                const Text(
                  'Active',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...activeHabits.map((habit) => _HabitCard(habit: habit)),
              ],
              if (archivedHabits.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Archived',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...archivedHabits.map((habit) => _HabitCard(habit: habit)),
              ],
            ],
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(icon: Icons.error_outline, title: 'Error', subtitle: e.toString()),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/habits/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  final Habit habit;

  const _HabitCard({required this.habit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final streak = ref.watch(habitStreakProvider(habit.id));
    final longestStreak = ref.watch(habitLongestStreakProvider(habit.id));
    final totalCompletions = ref.watch(habitTotalCompletionsProvider(habit.id));
    final habitColor = AppColors.getCategoryColor(habit.colorIndex);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/habits/${habit.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: habitColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  habit.kind == HabitKind.negative
                      ? Icons.warning_amber
                      : habit.kind == HabitKind.quantitative
                          ? Icons.track_changes
                          : Icons.check_circle,
                  color: habitColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.local_fire_department, size: 14, color: Colors.orange),
                        const SizedBox(width: 2),
                        Text(
                          '$streak',
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange),
                        ),
                        const SizedBox(width: 12),
                        Icon(Icons.emoji_events, size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          '$longestStreak',
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.amber),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '$totalCompletions ${habit.kind == HabitKind.negative ? 'relapses' : 'done'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: habit.kind == HabitKind.negative ? Colors.red : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

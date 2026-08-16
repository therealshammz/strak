import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/habit_providers.dart';
import '../../domain/entities/habit.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Quit Habits')),
      body: habits.when(
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.self_improvement,
              title: 'No habits tracked',
              subtitle: 'Start tracking a habit you want to quit',
              action: FilledButton.icon(
                onPressed: () => context.push('/habits/new'),
                icon: const Icon(Icons.add),
                label: const Text('Add Habit'),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final habit = list[index];
              return _HabitCard(habit: habit);
            },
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
    final relapseCount = ref.watch(habitRelapseCountProvider(habit.id));

    final colors = [
      Colors.blue, Colors.purple, Colors.pink, Colors.red,
      Colors.orange, Colors.amber, Colors.green, Colors.teal,
    ];
    final habitColor = colors[habit.colorIndex % colors.length];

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
                  Icons.smoke_free,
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
                        streak.when(
                          data: (s) => Text(
                            '$s day streak',
                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.green),
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                        const SizedBox(width: 12),
                        relapseCount.when(
                          data: (r) => Text(
                            '$r relapses',
                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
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

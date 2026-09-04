import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:activity_tracker/features/focus/providers/focus_providers.dart';
import 'package:activity_tracker/features/focus/domain/entities/focus_session.dart';
import 'package:activity_tracker/features/focus/domain/entities/focus_stats.dart';
import 'package:activity_tracker/features/habits/providers/habit_providers.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';
import 'package:activity_tracker/shared/widgets/shared_widgets.dart';

class FocusSessionScreen extends ConsumerStatefulWidget {
  final String? habitId;

  const FocusSessionScreen({super.key, this.habitId});

  @override
  ConsumerState<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends ConsumerState<FocusSessionScreen> {
  static const _defaultMinutes = 25;
  static const _defaultBreakMinutes = 5;

  int _targetMinutes = _defaultMinutes;
  int _breakMinutes = _defaultBreakMinutes;
  bool _useBreak = true;
  String? _selectedHabitId;

  @override
  void initState() {
    super.initState();
    _selectedHabitId = widget.habitId;
  }

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(habitListProvider);
    final sessionsAsync = ref.watch(focusSessionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Session'),
        actions: [
          if (_selectedHabitId != null)
            IconButton(
              icon: const Icon(Icons.history),
              onPressed: () => _showHistory(context, sessionsAsync),
            ),
        ],
      ),
      body: habitsAsync.when(
        data: (habits) {
          final focusHabits = habits.where((h) => h.focusOnly || h.focusMinutes > 0).toList();
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Habit selector
                if (focusHabits.isNotEmpty)
                  _buildHabitSelector(context, focusHabits),
                if (focusHabits.isNotEmpty)
                  const SizedBox(height: 20),

                // Duration settings
                _buildDurationSettings(context),
                const SizedBox(height: 20),

                // Break settings
                if (_useBreak)
                  _buildBreakSettings(context),
                if (_useBreak)
                  const SizedBox(height: 20),

                // Start button
                _buildStartButton(context),
                const SizedBox(height: 20),

                // Stats
                sessionsAsync.when(
                  data: (sessions) {
                    final stats = FocusStats.compute(sessions);
                    return _buildStats(context, stats);
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString()),
      ),
    );
  }

  Widget _buildHabitSelector(BuildContext context, List habits) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedHabitId,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Select a habit (optional)',
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('None'),
                ),
                ...habits.map((h) => DropdownMenuItem(
                      value: h.id,
                      child: Text(h.name),
                    )),
              ],
              onChanged: (value) {
                setState(() => _selectedHabitId = value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationSettings(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Duration',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DurationChip(
                    label: '15 min',
                    value: 15,
                    selected: _targetMinutes == 15,
                    onSelect: () => setState(() => _targetMinutes = 15),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DurationChip(
                    label: '25 min',
                    value: 25,
                    selected: _targetMinutes == 25,
                    onSelect: () => setState(() => _targetMinutes = 25),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DurationChip(
                    label: '45 min',
                    value: 45,
                    selected: _targetMinutes == 45,
                    onSelect: () => setState(() => _targetMinutes = 45),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DurationChip(
                    label: '60 min',
                    value: 60,
                    selected: _targetMinutes == 60,
                    onSelect: () => setState(() => _targetMinutes = 60),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakSettings(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Break Duration',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _DurationChip(
                    label: '3 min',
                    value: 3,
                    selected: _breakMinutes == 3,
                    onSelect: () => setState(() => _breakMinutes = 3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DurationChip(
                    label: '5 min',
                    value: 5,
                    selected: _breakMinutes == 5,
                    onSelect: () => setState(() => _breakMinutes = 5),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DurationChip(
                    label: '10 min',
                    value: 10,
                    selected: _breakMinutes == 10,
                    onSelect: () => setState(() => _breakMinutes = 10),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Include break'),
              value: _useBreak,
              onChanged: (value) => setState(() => _useBreak = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton(BuildContext context) {
    return FilledButton.icon(
      onPressed: () {
        _startFocusSession(context);
      },
      icon: const Icon(Icons.play_arrow),
      label: const Text('Start Focus Session'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 56),
        backgroundColor: AppColors.primaryLight,
      ),
    );
  }

  void _startFocusSession(BuildContext context) async {
    final repo = ref.read(focusSessionRepositoryProvider);
    final session = await repo.create(
      habitId: _selectedHabitId ?? '',
      targetMinutes: _targetMinutes,
      startedAt: DateTime.now(),
    );

    // Navigate to the timer screen
    if (context.mounted) {
      context.push('/focus/timer/${session.id}');
    }
  }

  void _showHistory(BuildContext context, AsyncValue<List<FocusSession>> sessionsAsync) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: sessionsAsync.when(
          data: (sessions) {
            if (sessions.isEmpty) {
              return const Center(child: Text('No focus sessions yet'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final session = sessions[index];
                return ListTile(
                  leading: const Icon(Icons.timer),
                  title: Text('${session.targetMinutes} min session'),
                  subtitle: Text(
                    '${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year}',
                  ),
                  trailing: Text(
                    formatDuration(session.seconds),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ),
    );
  }

  Widget _buildStats(BuildContext context, FocusStats stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Statistics',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Total Sessions',
                    value: '${stats.totalSessions}',
                    icon: Icons.timer,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Total Minutes',
                    value: '${stats.totalMinutes}',
                    icon: Icons.access_time,
                    color: AppColors.secondaryLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Completion',
                    value: '${(stats.completionRate * 100).toInt()}%',
                    icon: Icons.check_circle,
                    color: Colors.green,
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

class _DurationChip extends StatelessWidget {
  final String label;
  final int value;
  final bool selected;
  final VoidCallback onSelect;

  const _DurationChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelect(),
    );
  }
}

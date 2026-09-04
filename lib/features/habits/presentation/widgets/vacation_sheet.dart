import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/habit.dart';
import '../../providers/habit_providers.dart';
import 'package:activity_tracker/core/providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';

class VacationSheet extends ConsumerStatefulWidget {
  final Habit habit;

  const VacationSheet({super.key, required this.habit});

  @override
  ConsumerState<VacationSheet> createState() => _VacationSheetState();
}

class _VacationSheetState extends ConsumerState<VacationSheet> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getCategoryColor(widget.habit.colorIndex);

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add Vacation',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            'Start Date',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          _buildDatePicker(
            context,
            initialDate: _startDate ?? DateTime.now(),
            onDateSelected: (date) => setState(() => _startDate = date),
            label: 'Select start date',
          ),
          const SizedBox(height: 16),
          Text(
            'End Date',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          _buildDatePicker(
            context,
            initialDate: _endDate ?? DateTime.now().add(const Duration(days: 7)),
            onDateSelected: (date) => setState(() => _endDate = date),
            label: 'Select end date',
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: _startDate != null && _endDate != null
                      ? () => _saveVacation()
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                  ),
                  child: const Text('Add'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDatePicker(
    BuildContext context, {
    required DateTime initialDate,
    required void Function(DateTime) onDateSelected,
    required String label,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: initialDate,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
          );
          if (picked != null) {
            onDateSelected(picked);
          }
        },
        icon: const Icon(Icons.calendar_today),
        label: Text(label),
      ),
    );
  }

  void _saveVacation() async {
    if (_startDate == null || _endDate == null) return;
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be after start date')),
      );
      return;
    }

    final vacation = VacationPeriod(
      id: const Uuid().v4(),
      start: _startDate!,
      end: _endDate,
    );

    final repo = ref.read(habitRepositoryProvider);
    final updated = widget.habit.copyWith(
      vacations: [...widget.habit.vacations, vacation],
    );
    await repo.update(updated);
    ref.invalidate(habitDetailProvider(widget.habit.id));
    ref.invalidate(habitListProvider);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vacation added')),
      );
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../providers/activity_providers.dart';
import '../../domain/entities/activity.dart';
import '../../domain/entities/subtask.dart';
import '../../../../core/providers.dart';
import '../../../../core/database/notification_service.dart';

class ActivityFormScreen extends ConsumerStatefulWidget {
  final String? activityId;

  const ActivityFormScreen({super.key, this.activityId});

  @override
  ConsumerState<ActivityFormScreen> createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends ConsumerState<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _notesController;
  String? _selectedCategoryId;
  ActivityPriority _priority = ActivityPriority.medium;
  Duration _plannedDuration = const Duration(hours: 1);
  DateTime? _plannedStartTime;
  DateTime? _deadline;
  RecurrenceType _recurrenceType = RecurrenceType.none;
  List<int> _recurrenceDays = [];
  CompletionType _completionType = CompletionType.binary;
  bool _hasReminder = false;
  int _reminderMinutes = 15;
  List<Subtask> _subtasks = [];
  final _subtaskController = TextEditingController();
  bool _isEditing = false;
  Activity? _originalActivity;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _notesController = TextEditingController();

    if (widget.activityId != null) {
      _isEditing = true;
      _loadActivity();
    }
  }

  Future<void> _loadActivity() async {
    final repo = ref.read(activityRepositoryProvider);
    final activity = await repo.getById(widget.activityId!);
    if (activity != null && mounted) {
      setState(() {
        _originalActivity = activity;
        _titleController.text = activity.title;
        _descriptionController.text = activity.description;
        _notesController.text = activity.notes ?? '';
        _selectedCategoryId = activity.categoryId;
        _priority = activity.priority;
        _plannedDuration = activity.plannedDuration;
        _plannedStartTime = activity.plannedStartTime;
        _deadline = activity.deadline;
        _recurrenceType = activity.recurrenceType;
        _recurrenceDays = activity.recurrenceDays;
        _completionType = activity.completionType;
        _hasReminder = activity.hasReminder;
        _reminderMinutes = activity.reminderMinutesBefore;
      });

      final subtaskRepo = ref.read(subtaskRepositoryProvider);
      final subtasks = await subtaskRepo.getByActivity(activity.id);
      if (mounted) setState(() => _subtasks = subtasks);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoryListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Activity' : 'New Activity'),
        actions: [
          TextButton(
            onPressed: _saveActivity,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title', hintText: 'What do you need to do?'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description', hintText: 'Optional details'),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),

            Text('Category', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            categories.when(
              data: (cats) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cats.map((cat) {
                  final selected = _selectedCategoryId == cat.id;
                  return FilterChip(
                    label: Text(cat.name),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategoryId = cat.id),
                  );
                }).toList(),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),

            Text('Priority', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<ActivityPriority>(
              segments: const [
                ButtonSegment(value: ActivityPriority.low, label: Text('Low')),
                ButtonSegment(value: ActivityPriority.medium, label: Text('Med')),
                ButtonSegment(value: ActivityPriority.high, label: Text('High')),
                ButtonSegment(value: ActivityPriority.urgent, label: Text('Urgent')),
              ],
              selected: {_priority},
              onSelectionChanged: (v) => setState(() => _priority = v.first),
            ),
            const SizedBox(height: 24),

            Text('Planned Duration', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _buildDurationPicker(context),
            const SizedBox(height: 24),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Planned Start Time'),
              subtitle: Text(_plannedStartTime != null
                  ? DateFormat('MMM d, h:mm a').format(_plannedStartTime!)
                  : 'Not set'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_plannedStartTime != null)
                    IconButton(
                      onPressed: () => setState(() => _plannedStartTime = null),
                      icon: const Icon(Icons.clear, size: 18),
                    ),
                  IconButton(
                    onPressed: _pickStartTime,
                    icon: const Icon(Icons.access_time, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(),

            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Deadline'),
              subtitle: Text(_deadline != null
                  ? DateFormat('MMM d, h:mm a').format(_deadline!)
                  : 'Not set'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_deadline != null)
                    IconButton(
                      onPressed: () => setState(() => _deadline = null),
                      icon: const Icon(Icons.clear, size: 18),
                    ),
                  IconButton(
                    onPressed: _pickDeadline,
                    icon: const Icon(Icons.event_outlined, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: 16),

            Text('Completion Type', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<CompletionType>(
              segments: const [
                ButtonSegment(value: CompletionType.binary, label: Text('Checkbox')),
                ButtonSegment(value: CompletionType.partial, label: Text('Slider')),
                ButtonSegment(value: CompletionType.timer, label: Text('Timer')),
              ],
              selected: {_completionType},
              onSelectionChanged: (v) => setState(() => _completionType = v.first),
            ),
            const SizedBox(height: 24),

            Text('Recurrence', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<RecurrenceType>(
              initialValue: _recurrenceType,
              items: const [
                DropdownMenuItem(value: RecurrenceType.none, child: Text('One time')),
                DropdownMenuItem(value: RecurrenceType.daily, child: Text('Daily')),
                DropdownMenuItem(value: RecurrenceType.weekly, child: Text('Weekly')),
                DropdownMenuItem(value: RecurrenceType.specificDays, child: Text('Specific days')),
              ],
              onChanged: (v) => setState(() => _recurrenceType = v!),
            ),
            if (_recurrenceType == RecurrenceType.specificDays) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < 7; i++)
                    FilterChip(
                      label: Text(['S', 'M', 'T', 'W', 'T', 'F', 'S'][i]),
                      selected: _recurrenceDays.contains(i),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _recurrenceDays.add(i);
                          } else {
                            _recurrenceDays.remove(i);
                          }
                        });
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reminder'),
              subtitle: _hasReminder ? Text('$_reminderMinutes minutes before') : null,
              value: _hasReminder,
              onChanged: (v) => setState(() => _hasReminder = v),
            ),
            if (_hasReminder)
              Slider(
                value: _reminderMinutes.toDouble(),
                min: 5,
                max: 60,
                divisions: 11,
                label: '$_reminderMinutes min',
                onChanged: (v) => setState(() => _reminderMinutes = v.toInt()),
              ),
            const SizedBox(height: 24),

            Text('Subtasks', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ..._subtasks.asMap().entries.map((entry) {
              final i = entry.key;
              final s = entry.value;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.drag_handle, color: theme.colorScheme.outline, size: 20),
                title: Text(s.title),
                trailing: IconButton(
                  onPressed: () => setState(() => _subtasks.removeAt(i)),
                  icon: Icon(Icons.close, size: 16, color: theme.colorScheme.outline),
                ),
              );
            }),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtaskController,
                    decoration: const InputDecoration(
                      hintText: 'Add a subtask',
                      isDense: true,
                    ),
                    onSubmitted: _addSubtask,
                  ),
                ),
                IconButton(
                  onPressed: () => _addSubtask(_subtaskController.text),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 24),

            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes', hintText: 'Optional notes'),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationPicker(BuildContext context) {
    final hours = _plannedDuration.inHours;
    final minutes = _plannedDuration.inMinutes % 60;
    return Row(
      children: [
        const Icon(Icons.timer_outlined, size: 20),
        const SizedBox(width: 10),
        Text(
          hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const Spacer(),
        TextButton(
          onPressed: () => _showDurationPicker(context),
          child: const Text('Change'),
        ),
      ],
    );
  }

  Future<void> _showDurationPicker(BuildContext context) async {
    final result = await showDialog<Duration>(
      context: context,
      builder: (context) {
        int hours = _plannedDuration.inHours;
        int minutes = _plannedDuration.inMinutes % 60;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Duration'),
              content: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => setDialogState(() => hours = (hours + 1) % 24),
                        icon: const Icon(Icons.keyboard_arrow_up),
                      ),
                      Text('$hours', style: const TextStyle(fontSize: 24)),
                      const Text('hours'),
                      IconButton(
                        onPressed: () => setDialogState(() => hours = (hours - 1 + 24) % 24),
                        icon: const Icon(Icons.keyboard_arrow_down),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => setDialogState(() => minutes = (minutes + 5) % 60),
                        icon: const Icon(Icons.keyboard_arrow_up),
                      ),
                      Text('$minutes', style: const TextStyle(fontSize: 24)),
                      const Text('minutes'),
                      IconButton(
                        onPressed: () => setDialogState(() => minutes = (minutes - 5 + 60) % 60),
                        icon: const Icon(Icons.keyboard_arrow_down),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, Duration(hours: hours, minutes: minutes)),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result != null) {
      setState(() => _plannedDuration = result);
    }
  }

  void _addSubtask(String title) {
    if (title.trim().isEmpty) return;
    setState(() {
      _subtasks.add(Subtask(
        id: const Uuid().v4(),
        activityId: '',
        title: title.trim(),
        createdAt: DateTime.now(),
      ));
      _subtaskController.clear();
    });
  }

  Future<void> _pickStartTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _plannedStartTime ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_plannedStartTime ?? DateTime.now()),
      );
      if (time != null && mounted) {
        setState(() {
          _plannedStartTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        });
      }
    }
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_deadline ?? DateTime.now()),
      );
      if (time != null && mounted) {
        setState(() {
          _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        });
      }
    }
  }

  Future<void> _syncReminder(Activity activity) async {
    try {
      await NotificationService.syncActivityReminder(
        activityId: activity.id,
        title: activity.title,
        hasReminder: activity.hasReminder,
        plannedStartTime: activity.plannedStartTime,
        reminderMinutesBefore: activity.reminderMinutesBefore,
      );
    } catch (e) {
      debugPrint('Reminder sync failed: $e');
    }
  }

  Future<void> _saveActivity() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final repo = ref.read(activityRepositoryProvider);
    final now = DateTime.now();

    if (_isEditing && _originalActivity != null) {
      final updated = _originalActivity!.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        categoryId: _selectedCategoryId!,
        priority: _priority,
        plannedDuration: _plannedDuration,
        plannedStartTime: _plannedStartTime,
        deadline: _deadline,
        recurrenceType: _recurrenceType,
        recurrenceDays: _recurrenceDays,
        completionType: _completionType,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        hasReminder: _hasReminder,
        reminderMinutesBefore: _reminderMinutes,
        updatedAt: now,
      );
      await repo.update(updated);
      await _syncReminder(updated);

      final subtaskRepo = ref.read(subtaskRepositoryProvider);
      await subtaskRepo.deleteByActivity(updated.id);
      for (var i = 0; i < _subtasks.length; i++) {
        final st = _subtasks[i].copyWith(sortOrder: i);
        await subtaskRepo.create(updated.id, st.title);
      }
    } else {
      final activity = Activity(
        id: const Uuid().v4(),
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        categoryId: _selectedCategoryId!,
        priority: _priority,
        plannedDuration: _plannedDuration,
        plannedStartTime: _plannedStartTime,
        deadline: _deadline,
        recurrenceType: _recurrenceType,
        recurrenceDays: _recurrenceDays,
        completionType: _completionType,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        hasReminder: _hasReminder,
        reminderMinutesBefore: _reminderMinutes,
        createdAt: now,
        updatedAt: now,
      );
      final created = await repo.create(activity);
      await _syncReminder(created);

      final subtaskRepo = ref.read(subtaskRepositoryProvider);
      for (var i = 0; i < _subtasks.length; i++) {
        await subtaskRepo.create(created.id, _subtasks[i].title);
      }
    }

    ref.invalidate(activityListProvider);
    ref.invalidate(todayActivitiesProvider);

    if (mounted) context.pop();
  }
}

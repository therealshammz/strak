import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/providers.dart';
import '../../providers/habit_providers.dart';
import '../../domain/entities/habit.dart';

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.habitId});

  final String? habitId;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _unitLabelController = TextEditingController();
  final _dailyCostController = TextEditingController();

  late HabitKind _kind;
  late HabitInterval _interval;
  late int _targetFrequency;
  late List<int> _scheduleWeekdays;
  late int _scheduleEvery;
  late double _perDayTarget;
  late double _incrementAmount;
  late QuantKind _quantKind;
  late bool _focusOnly;
  late bool _tracking;
  late int _focusMinutes;
  late bool _pomodoro;
  late int _breakMinutes;
  late int _startMinute;
  late int _durationMinutes;
  late List<Substep> _substeps;
  late List<Reminder> _reminders;
  String _category = '';
  String _coverPath = '';
  String _bookCoverPath = '';
  int _selectedColor = 0;

  bool get _isEditing => widget.habitId != null;
  bool get _isQuantitative => _kind == HabitKind.quantitative;
  bool get _isNegative => _kind == HabitKind.negative;
  bool get _isPositive => _kind == HabitKind.positive;
  bool get _offersTracking => _tracking || _focusOnly;

  @override
  void initState() {
    super.initState();
    _kind = HabitKind.positive;
    _interval = HabitInterval.daily;
    _targetFrequency = 1;
    _scheduleWeekdays = [1, 3, 5];
    _scheduleEvery = 2;
    _perDayTarget = 1;
    _incrementAmount = 1;
    _quantKind = QuantKind.generic;
    _focusOnly = false;
    _tracking = false;
    _focusMinutes = 25;
    _pomodoro = false;
    _breakMinutes = 5;
    _startMinute = -1;
    _durationMinutes = 0;
    _substeps = [];
    _reminders = [];

    if (_isEditing) {
      _loadHabit();
    }
  }

  Future<void> _loadHabit() async {
    final repo = ref.read(habitRepositoryProvider);
    final habit = await repo.getById(widget.habitId!);
    if (habit == null) return;

    setState(() {
      _nameController.text = habit.name;
      _descriptionController.text = habit.description ?? '';
      _unitLabelController.text = habit.unitLabel;
      _selectedColor = habit.colorIndex;
      _category = habit.category;
      _coverPath = habit.coverPath ?? '';
      _kind = habit.kind;
      _interval = habit.interval;
      _targetFrequency = habit.targetFrequency;
      _scheduleWeekdays = List<int>.from(habit.scheduleWeekdays);
      _scheduleEvery = habit.scheduleEvery;
      _perDayTarget = habit.perDayTarget;
      _incrementAmount = habit.incrementAmount;
      _quantKind = habit.quantKind;
      _bookCoverPath = habit.bookCoverPath ?? '';
      _focusOnly = habit.focusOnly;
      _tracking = habit.tracking;
      _focusMinutes = habit.focusMinutes;
      _pomodoro = habit.focusBreakMinutes > 0;
      _breakMinutes = habit.focusBreakMinutes > 0 ? habit.focusBreakMinutes : 5;
      _startMinute = habit.startMinute;
      _durationMinutes = habit.durationMinutes;
      _substeps = List<Substep>.from(habit.substeps);
      _reminders = List<Reminder>.from(habit.reminders);
      if (habit.dailyCost > 0) {
        _dailyCostController.text = habit.dailyCost.toStringAsFixed(2);
      }
    });
  }

  void _applyQuantPreset(QuantKind preset) {
    setState(() {
      _quantKind = preset;
      switch (preset) {
        case QuantKind.water:
          _unitLabelController.text = 'ml';
          _perDayTarget = 2000;
          _incrementAmount = 250;
          break;
        case QuantKind.reading:
          _unitLabelController.text = 'pages';
          _perDayTarget = 20;
          _incrementAmount = 1;
          break;
        case QuantKind.time:
          _unitLabelController.text = 'min';
          _perDayTarget = 30;
          _incrementAmount = 5;
          break;
        case QuantKind.generic:
          break;
      }
    });
  }

  String get _quantUnit => _quantKind == QuantKind.time
      ? 'min'
      : _unitLabelController.text.trim();

  double get _quantStep => switch (_quantKind) {
        QuantKind.water => 50,
        QuantKind.time => 5,
        QuantKind.reading || QuantKind.generic => 1,
      };

  bool get _canSave {
    if (_nameController.text.trim().isEmpty) return false;
    if (_isQuantitative &&
        _quantKind != QuantKind.time &&
        _unitLabelController.text.trim().isEmpty) {
      return false;
    }
    if (!_isNegative &&
        _interval == HabitInterval.weekdays &&
        _scheduleWeekdays.isEmpty) {
      return false;
    }
    return true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_canSave) return;

    final repo = ref.read(habitRepositoryProvider);
    final now = DateTime.now();
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim().isEmpty
        ? null
        : _descriptionController.text.trim();
    final quantitative = _isQuantitative;
    final negative = _isNegative;
    final dailyCost = negative
        ? double.tryParse(_dailyCostController.text.trim().replaceAll(',', '.')) ?? 0
        : 0.0;
    final interval = negative ? HabitInterval.daily : _interval;
    final frequency = negative ? 1 : _targetFrequency;
    final focusOnly = _isPositive && _focusOnly;
    final substeps = _isPositive && !focusOnly
        ? _substeps.where((s) => s.title.trim().isNotEmpty).toList()
        : <Substep>[];

    if (_isEditing) {
      final existing = await repo.getById(widget.habitId!);
      if (existing == null) return;
      await repo.update(existing.copyWith(
        name: name,
        description: description,
        colorIndex: _selectedColor,
        category: _category,
        coverPath: _coverPath,
        kind: _kind,
        interval: interval,
        targetFrequency: frequency,
        scheduleWeekdays: negative ? const [] : _scheduleWeekdays,
        scheduleEvery: negative ? 2 : _scheduleEvery,
        reminders: _reminders,
        perDayTarget: quantitative ? _perDayTarget : existing.perDayTarget,
        unitLabel: quantitative ? _unitLabelController.text.trim() : existing.unitLabel,
        incrementAmount: quantitative ? _incrementAmount : existing.incrementAmount,
        quantKind: quantitative ? _quantKind : existing.quantKind,
        bookCoverPath: quantitative ? _bookCoverPath : existing.bookCoverPath,
        dailyCost: dailyCost,
        focusOnly: focusOnly,
        tracking: _tracking,
        focusMinutes: _focusMinutes,
        focusBreakMinutes: _pomodoro ? _breakMinutes : 0,
        startMinute: negative ? -1 : _startMinute,
        durationMinutes: negative ? 0 : _durationMinutes,
        substeps: substeps,
      ));
    } else {
      final habit = Habit(
        id: const Uuid().v4(),
        name: name,
        description: description,
        colorIndex: _selectedColor,
        category: _category,
        coverPath: _coverPath,
        createdAt: now,
        updatedAt: now,
        kind: _kind,
        interval: interval,
        targetFrequency: frequency,
        scheduleWeekdays: negative ? const [] : _scheduleWeekdays,
        scheduleEvery: negative ? 2 : _scheduleEvery,
        reminders: _reminders,
        perDayTarget: quantitative ? _perDayTarget : 1,
        unitLabel: quantitative ? _unitLabelController.text.trim() : '',
        incrementAmount: quantitative ? _incrementAmount : 1,
        quantKind: quantitative ? _quantKind : QuantKind.generic,
        bookCoverPath: quantitative ? _bookCoverPath : '',
        dailyCost: dailyCost,
        focusOnly: focusOnly,
        tracking: _tracking,
        focusMinutes: _focusMinutes,
        focusBreakMinutes: _pomodoro ? _breakMinutes : 0,
        startMinute: negative ? -1 : _startMinute,
        durationMinutes: negative ? 0 : _durationMinutes,
        substeps: substeps,
      );
      await repo.update(habit);
    }

    ref.invalidate(habitListProvider);
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _unitLabelController.dispose();
    _dailyCostController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Habit' : 'New Habit'),
        actions: [
          TextButton(
            onPressed: _canSave ? _save : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Habit Name',
                hintText: 'e.g., Drink Water, Quit Smoking',
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Why do you want to track this habit?',
              ),
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),

            // Habit Kind Selector
            _buildKindSelector(),
            const SizedBox(height: 24),

            // Quantitative fields
            if (_isQuantitative) ...[
              _buildQuantitativeFields(),
              const SizedBox(height: 24),
            ],

            // Negative habit cost
            if (_isNegative) ...[
              _buildCostField(),
              const SizedBox(height: 24),
            ],

            // Positive habit options
            if (_isPositive) ...[
              _buildFocusOnlyToggle(),
              if (_focusOnly) ...[
                _buildFocusDuration(),
                const SizedBox(height: 16),
                _buildPomodoroToggle(),
              ] else ...[
                _buildSubstepsEditor(),
              ],
              const SizedBox(height: 24),
            ],

            // Tracking toggle
            if (_offersTracking) ...[
              _buildTrackingToggle(),
              const SizedBox(height: 24),
            ],

            // Schedule
            if (!_isNegative) ...[
              _buildScheduleSelector(),
              const SizedBox(height: 24),
            ],

            // Time fields
            if (!_isNegative) ...[
              _buildTimeFields(),
              const SizedBox(height: 24),
            ],

            // Reminders
            _buildRemindersSection(),
            const SizedBox(height: 24),

            // Color picker
            _buildColorPicker(),
            const SizedBox(height: 24),

            // Category
            _buildCategoryField(),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _canSave ? _save : null,
              icon: const Icon(Icons.add),
              label: Text(_isEditing ? 'Update Habit' : 'Create Habit'),
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKindSelector() {
    final options = [
      (HabitKind.positive, 'Positive', Icons.check_circle),
      (HabitKind.negative, 'Negative', Icons.cancel),
      (HabitKind.quantitative, 'Quantitative', Icons.trending_up),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Habit Type',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _KindOption(
                  active: options[i].$1 == _kind,
                  label: options[i].$2,
                  icon: options[i].$3,
                  onTap: _isEditing ? null : () => setState(() => _kind = options[i].$1),
                ),
              ),
            ],
          ],
        ),
        if (_isEditing) ...[
          const SizedBox(height: 8),
          Text(
            'Kind cannot be changed after creation',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuantitativeFields() {
    final isTime = _quantKind == QuantKind.time;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quantitative Settings',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            // Preset chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PresetChip(
                  icon: Icons.water_drop,
                  label: 'Water',
                  selected: _quantKind == QuantKind.water,
                  onTap: () => _applyQuantPreset(QuantKind.water),
                ),
                _PresetChip(
                  icon: Icons.book,
                  label: 'Reading',
                  selected: _quantKind == QuantKind.reading,
                  onTap: () => _applyQuantPreset(QuantKind.reading),
                ),
                _PresetChip(
                  icon: Icons.timer,
                  label: 'Time',
                  selected: _quantKind == QuantKind.time,
                  onTap: () => _applyQuantPreset(QuantKind.time),
                ),
                _PresetChip(
                  icon: Icons.tune,
                  label: 'Custom',
                  selected: _quantKind == QuantKind.generic,
                  onTap: () => _applyQuantPreset(QuantKind.generic),
                ),
              ],
            ),
            if (!isTime) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _unitLabelController,
                decoration: const InputDecoration(
                  labelText: 'Unit',
                  hintText: 'e.g., cups, pages, reps',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: 16),
            _QuantityStepperRow(
              label: 'Daily Goal',
              value: _perDayTarget,
              unit: _quantUnit,
              step: _quantStep,
              min: _quantStep,
              onChanged: (v) => setState(() => _perDayTarget = v),
            ),
            const SizedBox(height: 8),
            _QuantityStepperRow(
              label: 'Tap Amount',
              value: _incrementAmount,
              unit: _quantUnit,
              step: _quantStep,
              min: _quantStep,
              onChanged: (v) => setState(() => _incrementAmount = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostField() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cost Per Day',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _dailyCostController,
              decoration: const InputDecoration(
                labelText: 'Daily Cost',
                hintText: '0.00',
                prefixText: '\$',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) {
                final parsed = double.tryParse(v.replaceAll(',', '.'));
                if (parsed != null) {
                  // Cost is read from controller when saving
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Track how much money you save by not spending on this habit.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocusOnlyToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.timer, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Focus Only',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Only mark as complete during focus sessions',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _focusOnly,
              onChanged: (v) => setState(() => _focusOnly = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocusDuration() {
    final focusOptions = [15, 25, 45, 60];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Focus Duration',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in focusOptions)
                  _PresetChip(
                    icon: Icons.timer,
                    label: '${minutes}m',
                    selected: _focusMinutes == minutes,
                    onTap: () => setState(() => _focusMinutes = minutes),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPomodoroToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Switch(
                  value: _pomodoro,
                  onChanged: (v) => setState(() {
                    _pomodoro = v;
                    if (v) _breakMinutes = 5;
                  }),
                ),
                const SizedBox(width: 10),
                Text(
                  'Use Pomodoro Breaks',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (_pomodoro) ...[
              const SizedBox(height: 12),
              _QuantityStepperRow(
                label: 'Break Duration',
                value: _breakMinutes.toDouble(),
                unit: 'min',
                step: 1,
                min: 1,
                onChanged: (v) => setState(() => _breakMinutes = v.round()),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubstepsEditor() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Checklist',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Add sub-steps for this habit',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < _substeps.length; i++)
              Padding(
                key: ValueKey(_substeps[i].id),
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: _substeps[i].title,
                        decoration: InputDecoration(
                          hintText: 'Step ${i + 1}',
                          isDense: true,
                        ),
                        onChanged: (v) {
                          setState(() {
                            _substeps[i] = _substeps[i].copyWith(title: v);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => setState(() => _substeps.removeAt(i)),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: () => setState(() {
                _substeps.add(Substep(
                  id: const Uuid().v4(),
                  title: '',
                  createdAt: DateTime.now(),
                ));
              }),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Step'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.analytics, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Track Progress',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Show progress bar on habit card',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _tracking,
              onChanged: (v) => setState(() => _tracking = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Frequency',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in HabitInterval.values)
                  _PresetChip(
                    icon: Icons.calendar_today,
                    label: option.label,
                    selected: option == _interval,
                    onTap: () => setState(() {
                      _interval = option;
                      _targetFrequency = switch (option) {
                        HabitInterval.weekly => 3,
                        HabitInterval.monthly => 10,
                        _ => 1,
                      };
                    }),
                  ),
              ],
            ),
            if (_interval == HabitInterval.weekly || _interval == HabitInterval.monthly) ...[
              const SizedBox(height: 16),
              _QuantityStepperRow(
                label: _interval == HabitInterval.weekly
                    ? 'Times per week'
                    : 'Times per month',
                value: _targetFrequency.toDouble(),
                unit: '',
                step: 1,
                min: 1,
                onChanged: (v) => setState(() => _targetFrequency = v.round()),
              ),
            ] else if (_interval == HabitInterval.everyXDays) ...[
              const SizedBox(height: 16),
              _QuantityStepperRow(
                label: 'Every N days',
                value: _scheduleEvery.toDouble(),
                unit: '',
                step: 1,
                min: 2,
                onChanged: (v) => setState(() => _scheduleEvery = v.round()),
              ),
            ] else if (_interval == HabitInterval.weekdays) ...[
              const SizedBox(height: 16),
              _buildWeekdaySelector(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWeekdaySelector() {
    final dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < 7; i++)
          GestureDetector(
            onTap: () {
              final day = i + 1;
              setState(() {
                if (_scheduleWeekdays.contains(day)) {
                  _scheduleWeekdays.remove(day);
                } else {
                  _scheduleWeekdays.add(day);
                  _scheduleWeekdays.sort();
                }
              });
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _scheduleWeekdays.contains(i + 1)
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  dayLabels[i],
                  style: TextStyle(
                    color: _scheduleWeekdays.contains(i + 1)
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTimeFields() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Schedule',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _TimeFieldRow(
              icon: Icons.access_time,
              label: 'Start Time',
              value: _startMinute >= 0
                  ? _formatMinute(_startMinute)
                  : 'Not set',
              onTap: () async {
                final initial = _startMinute >= 0
                    ? TimeOfDay(hour: _startMinute ~/ 60, minute: _startMinute % 60)
                    : const TimeOfDay(hour: 9, minute: 0);
                final picked = await showTimePicker(context: context, initialTime: initial);
                if (picked != null) {
                  setState(() => _startMinute = picked.hour * 60 + picked.minute);
                }
              },
              onClear: _startMinute >= 0
                  ? () => setState(() => _startMinute = -1)
                  : null,
            ),
            if (_startMinute >= 0) ...[
              const SizedBox(height: 8),
              _TimeFieldRow(
                icon: Icons.hourglass_empty,
                label: 'Duration',
                value: _durationMinutes == 0
                    ? 'Not set'
                    : _formatDuration(_durationMinutes),
                onTap: () async {
                  final result = await showDurationPicker(context, _durationMinutes);
                  if (result != null) {
                    setState(() => _durationMinutes = result);
                  }
                },
                onClear: _durationMinutes > 0
                    ? () => setState(() => _durationMinutes = 0)
                    : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [15, 30, 60].map((preset) {
                  return _PresetChip(
                    icon: Icons.timer,
                    label: '${preset}m',
                    selected: _durationMinutes == preset,
                    onTap: () => setState(() => _durationMinutes = preset),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRemindersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reminders',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (_reminders.isEmpty)
              Text(
                'No reminders set',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
              )
            else
              for (final reminder in _reminders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.notifications, size: 18, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          reminder.timeLabel,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _reminders.remove(reminder)),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
            TextButton.icon(
              onPressed: () => _addReminder(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Reminder'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addReminder() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return;
    setState(() {
      _reminders.add(Reminder(
        id: const Uuid().v4(),
        hour: time.hour,
        minute: time.minute,
        days: [],
      ));
    });
  }

  Widget _buildColorPicker() {
    final colors = [
      Colors.blue, Colors.purple, Colors.pink, Colors.red,
      Colors.orange, Colors.amber, Colors.green, Colors.teal,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Color',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(colors.length, (index) {
            return GestureDetector(
              onTap: () => setState(() => _selectedColor = index),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors[index],
                  shape: BoxShape.circle,
                  border: _selectedColor == index
                      ? Border.all(color: Colors.white, width: 3)
                      : null,
                  boxShadow: _selectedColor == index
                      ? [BoxShadow(color: colors[index].withValues(alpha: 0.5), blurRadius: 8)]
                      : null,
                ),
                child: _selectedColor == index
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : null,
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCategoryField() {
    return TextFormField(
      initialValue: _category.isEmpty ? null : _category,
      decoration: const InputDecoration(
        labelText: 'Category',
        hintText: 'e.g., Health, Fitness, Work',
      ),
      onChanged: (v) => _category = v.trim(),
      textCapitalization: TextCapitalization.words,
    );
  }

  String _formatMinute(int minute) {
    final hour = minute ~/ 60;
    final min = minute % 60;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:${min.toString().padLeft(2, '0')} $period';
  }

  String _formatDuration(int minutes) {
    if (minutes == 0) return 'Not set';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours > 0 && mins > 0) return '${hours}h ${mins}m';
    if (hours > 0) return '${hours}h';
    return '${mins}m';
  }
}

// Helper widgets

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.active,
    required this.label,
    required this.icon,
    this.onTap,
  });

  final bool active;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: active ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: active ? scheme.onPrimary : scheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? scheme.onPrimary : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.icon,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.16)
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: selected ? Border.all(color: scheme.primary, width: 1.4) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? scheme.primary : scheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityStepperRow extends StatelessWidget {
  const _QuantityStepperRow({
    required this.label,
    required this.value,
    required this.unit,
    required this.step,
    required this.min,
    required this.onChanged,
  });

  final String label;
  final double value;
  final String unit;
  final double step;
  final double min;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove, size: 18),
            onPressed: value > min ? () => onChanged(value - step) : null,
          ),
          SizedBox(
            width: 60,
            child: Text(
              unit.isEmpty ? value.toStringAsFixed(value % 1 == 0 ? 0 : 1) : '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)} $unit',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 18),
            onPressed: () => onChanged(value + step),
          ),
        ],
      ),
    );
  }
}

class _TimeFieldRow extends StatelessWidget {
  const _TimeFieldRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
            ),
            if (onClear != null)
              IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: onClear,
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

Future<int?> showDurationPicker(BuildContext context, int initialMinutes) {
  final controller = TextEditingController(text: initialMinutes.toString());
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Duration (minutes)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Minutes',
                  hintText: 'e.g., 30',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  final value = int.tryParse(controller.text);
                  if (value != null && value > 0) {
                    Navigator.of(context).pop(value);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
import 'dart:convert';

// Habit types
enum HabitKind { positive, negative, quantitative }

enum QuantKind { generic, water, reading, time }

enum HabitInterval { daily, weekly, monthly, weekdays, everyXDays }

// Extension for interval labels
extension HabitIntervalLabel on HabitInterval {
  String get label => switch (this) {
    HabitInterval.daily => 'Daily',
    HabitInterval.weekly => 'Weekly',
    HabitInterval.monthly => 'Monthly',
    HabitInterval.weekdays => 'Days',
    HabitInterval.everyXDays => 'Interval',
  };
}

// Date extensions for convenience
extension DateTimeExtensions on DateTime {
  DateTime get atMidnight => DateTime(year, month, day);
  String get dayKey =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

// Main Habit entity
class Habit {
  final String id;
  final String name;
  final String? description;
  final String? iconName;
  final String category;
  final String? coverPath;
  final int colorIndex;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Core habit properties
  final HabitKind kind;
  final HabitInterval interval;
  final int targetFrequency;
  final List<int> scheduleWeekdays;
  final int scheduleEvery;

  // Quantitative habits
  final double perDayTarget;
  final String unitLabel;
  final double incrementAmount;
  final QuantKind quantKind;
  final String? bookCoverPath;

  // Negative habits (quit habits)
  final double dailyCost;

  // Focus/Pomodoro integration
  final bool focusOnly;
  final int focusMinutes;
  final int focusBreakMinutes;
  final bool tracking;

  // Scheduling
  final int startMinute;
  final int durationMinutes;

  // Substeps/checklist
  final List<Substep> substeps;

  // Vacation/rest
  final List<VacationPeriod> vacations;
  final List<int> restDays;

  // Reminders
  final List<Reminder> reminders;

  // Completion tracking
  final Map<String, Completion> completions;

  // Archive
  final DateTime? archivedAt;

  const Habit({
    required this.id,
    required this.name,
    this.description,
    this.iconName,
    this.category = '',
    this.coverPath = '',
    this.colorIndex = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.kind = HabitKind.positive,
    this.interval = HabitInterval.daily,
    this.targetFrequency = 1,
    this.scheduleWeekdays = const [1, 3, 5],
    this.scheduleEvery = 2,
    this.perDayTarget = 1,
    this.unitLabel = '',
    this.incrementAmount = 1,
    this.quantKind = QuantKind.generic,
    this.bookCoverPath = '',
    this.dailyCost = 0,
    this.focusOnly = false,
    this.focusMinutes = 25,
    this.focusBreakMinutes = 0,
    this.tracking = false,
    this.startMinute = -1,
    this.durationMinutes = 0,
    this.substeps = const [],
    this.vacations = const [],
    this.restDays = const [],
    this.reminders = const [],
    this.completions = const {},
    this.archivedAt,
  });

  // Convenience getters
  bool get isArchived => archivedAt != null;
  bool get hasSubsteps => substeps.isNotEmpty;
  bool get isPlanned => startMinute >= 0;

  int get endMinute =>
      (startMinute + durationMinutes).clamp(startMinute, 24 * 60);

  bool get isTimeAmount =>
      kind == HabitKind.quantitative && quantKind == QuantKind.time;

  String amountText(double value) => isTimeAmount
      ? '${value.toInt()}m'
      : '$value ${unitLabel.isEmpty ? '' : unitLabel}';

  bool get needsFocusSession =>
      focusOnly && kind == HabitKind.positive && substeps.isEmpty;

  bool blocksManualCheck(DateTime date, {bool fromFocus = false}) =>
      needsFocusSession && !fromFocus && !isCompletedOn(date);

  bool isScheduledOn(DateTime date) {
    switch (interval) {
      case HabitInterval.weekdays:
        return scheduleWeekdays.contains(date.weekday);
      case HabitInterval.everyXDays:
        if (scheduleEvery <= 0) return false;
        final diff = date.atMidnight.difference(createdAt.atMidnight).inDays;
        return diff >= 0 && diff % scheduleEvery == 0;
      case HabitInterval.daily:
      case HabitInterval.weekly:
      case HabitInterval.monthly:
        return true;
    }
  }

  bool isPausedOn(DateTime date) =>
      isRestDay(date) || vacations.any((v) => v.contains(date));

  bool isRestDay(DateTime date) => restDays.contains(date.weekday);

  bool isOffDay(DateTime date) => !isScheduledOn(date) || isPausedOn(date);

  bool get isOnVacation => vacations.any((v) => v.isOngoing);

  bool isNeutralOn(DateTime date) =>
      isPausedOn(date) && !completions.containsKey(date.dayKey);

  bool isSatisfiedOn(DateTime date) =>
      isCompletedOn(date) || _doneAheadOf(date);

  bool _doneAheadOf(DateTime date) {
    if (interval != HabitInterval.everyXDays || scheduleEvery <= 1) {
      return false;
    }
    final floor = createdAt.atMidnight;
    var cursor = date.atMidnight;
    for (var step = 1; step < scheduleEvery; step++) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (cursor.isBefore(floor)) return false;
      if (isCompletedOn(cursor)) return true;
    }
    return false;
  }

  bool isCoveredOn(DateTime date) {
    if (interval != HabitInterval.everyXDays || scheduleEvery <= 1) {
      return false;
    }
    var cursor = date.atMidnight;
    if (isScheduledOn(cursor) || cursor.isAfter(DateTime.now().atMidnight)) {
      return false;
    }
    final floor = createdAt.atMidnight;
    for (var step = 1; step < scheduleEvery; step++) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (cursor.isBefore(floor)) return false;
      if (isCompletedOn(cursor)) return true;
      if (isScheduledOn(cursor)) return false;
    }
    return false;
  }

  bool isCompletedOn(DateTime date) {
    final day = date.atMidnight;
    if (day.isAfter(DateTime.now().atMidnight)) return false;
    final entry = completions[date.dayKey];
    if (kind == HabitKind.negative) {
      return day.isBefore(createdAt.atMidnight) ? false : entry == null;
    }
    if (entry == null) return false;
    if (hasSubsteps) {
      return substeps.every((s) => entry.steps.contains(s.id));
    }
    return entry.count >= perDayTarget;
  }

  bool get hasCost => kind == HabitKind.negative && dailyCost > 0;

  double get effectiveTarget =>
      hasSubsteps ? substeps.length.toDouble() : perDayTarget;

  bool get isDoneForNow {
    if (kind == HabitKind.negative) return false;
    final now = DateTime.now();
    return isOffDay(now) || isCompletedOn(now);
  }

  double _dayValue(DateTime date) {
    final day = date.atMidnight;
    if (day.isBefore(createdAt.atMidnight) ||
        day.isAfter(DateTime.now().atMidnight)) {
      return 0;
    }
    if (kind == HabitKind.negative) {
      return completions.containsKey(date.dayKey) ? 0.0 : 1.0;
    }
    final count = completions[date.dayKey]?.count ?? 0;
    final target = effectiveTarget;
    if (target <= 0) return count > 0 ? 1 : 0;
    return (count / target).clamp(0.0, 1.0);
  }

  double get strength {
    if (completions.isEmpty && kind != HabitKind.negative) return 0;
    final now = DateTime.now().atMidnight;
    final floor = createdAt.atMidnight;
    const halfLife = 12.0;
    const window = 90;
    var score = 0.0;
    var norm = 0.0;
    for (var i = 0; i < window; i++) {
      final day = now.subtract(Duration(days: i));
      if (day.isBefore(floor) || !isScheduledOn(day) || isNeutralOn(day)) {
        continue;
      }
      final weight = _pow(0.5, i / halfLife);
      norm += weight;
      score += weight * _dayValue(day);
    }
    return norm == 0 ? 0 : (score / norm).clamp(0.0, 1.0);
  }

  int get consistency => (strength * 100).round();

  int get currentStreak => _currentStreak();

  int _currentStreak() {
    final floor = createdAt.atMidnight;

    if (kind == HabitKind.negative) {
      var cursor = DateTime.now().atMidnight;
      var streak = 0;
      while (!cursor.isBefore(floor)) {
        if (isNeutralOn(cursor)) {
        } else if (isCompletedOn(cursor)) {
          streak++;
        } else {
          break;
        }
        cursor = cursor.subtract(const Duration(days: 1));
      }
      return streak;
    }

    if (completions.isEmpty) return 0;
    final now = DateTime.now();

    switch (interval) {
      case HabitInterval.daily:
        var cursor = now.atMidnight;
        if (!isCompletedOn(cursor) && !isNeutralOn(cursor)) {
          cursor = cursor.subtract(const Duration(days: 1));
          if (!isCompletedOn(cursor) && !isNeutralOn(cursor)) return 0;
        }
        var streak = 0;
        while (!cursor.isBefore(floor)) {
          if (isNeutralOn(cursor)) {
          } else if (isCompletedOn(cursor)) {
            streak++;
          } else {
            break;
          }
          cursor = cursor.subtract(const Duration(days: 1));
        }
        return streak;

      case HabitInterval.weekly:
        var weekStart = now.subtract(Duration(days: now.weekday - 1));
        var streak = 0;
        if (_countInRange(weekStart, weekStart.add(const Duration(days: 6))) >=
            targetFrequency) {
          streak++;
        }
        weekStart = weekStart.subtract(const Duration(days: 7));
        while (_countInRange(
              weekStart,
              weekStart.add(const Duration(days: 6)),
            ) >=
            targetFrequency) {
          streak++;
          weekStart = weekStart.subtract(const Duration(days: 7));
        }
        return streak;

      case HabitInterval.monthly:
        var monthStart = DateTime(now.year, now.month, 1);
        final monthEnd = DateTime(
          now.year,
          now.month + 1,
          1,
        ).subtract(const Duration(days: 1));
        var streak = 0;
        if (_countInRange(monthStart, monthEnd) >= targetFrequency) streak++;
        monthStart = DateTime(monthStart.year, monthStart.month - 1, 1);
        while (true) {
          final end = DateTime(
            monthStart.year,
            monthStart.month + 1,
            1,
          ).subtract(const Duration(days: 1));
          if (_countInRange(monthStart, end) < targetFrequency) break;
          streak++;
          monthStart = DateTime(monthStart.year, monthStart.month - 1, 1);
        }
        return streak;

      case HabitInterval.weekdays:
      case HabitInterval.everyXDays:
        return _daySpecificCurrentStreak();
    }
  }

  int _daySpecificCurrentStreak() {
    final floor = createdAt.atMidnight;
    final today = DateTime.now().atMidnight;
    var cursor = today;
    var streak = 0;
    while (!cursor.isBefore(floor)) {
      if (isNeutralOn(cursor) || !isScheduledOn(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (isSatisfiedOn(cursor)) {
        streak++;
      } else if (cursor.isAtSameMomentAs(today)) {
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int _countInRange(DateTime start, DateTime end) {
    var count = 0;
    for (var i = 0; i <= end.difference(start).inDays; i++) {
      if (isCompletedOn(start.add(Duration(days: i)))) count++;
    }
    return count;
  }

  int get longestStreak => _longestStreak();

  int _longestStreak() {
    if (kind == HabitKind.negative) {
      var cursor = createdAt.atMidnight;
      final end = DateTime.now().atMidnight;
      var best = 0;
      var run = 0;
      while (!cursor.isAfter(end)) {
        if (isNeutralOn(cursor)) {
        } else if (isCompletedOn(cursor)) {
          run++;
          if (run > best) best = run;
        } else {
          run = 0;
        }
        cursor = cursor.add(const Duration(days: 1));
      }
      return best;
    }

    if (completions.isEmpty) return 0;
    final dates =
        completions.keys.map(_parseDayKey).whereType<DateTime>().toList()
          ..sort((a, b) => a.compareTo(b));

    switch (interval) {
      case HabitInterval.daily:
        var cursor = createdAt.atMidnight;
        final end = DateTime.now().atMidnight;
        var best = 0;
        var run = 0;
        while (!cursor.isAfter(end)) {
          if (isNeutralOn(cursor)) {
          } else if (isCompletedOn(cursor)) {
            run++;
            if (run > best) best = run;
          } else {
            run = 0;
          }
          cursor = cursor.add(const Duration(days: 1));
        }
        return best;

      case HabitInterval.weekly:
        var start = dates.first.subtract(
          Duration(days: dates.first.weekday - 1),
        );
        final end = dates.last.add(Duration(days: 7 - dates.last.weekday));
        var best = 0;
        var run = 0;
        while (!start.isAfter(end)) {
          if (_countInRange(start, start.add(const Duration(days: 6))) >=
              targetFrequency) {
            run++;
          } else {
            run = 0;
          }
          if (run > best) best = run;
          start = start.add(const Duration(days: 7));
        }
        return best;

      case HabitInterval.monthly:
        var start = DateTime(dates.first.year, dates.first.month, 1);
        final end = DateTime(
          dates.last.year,
          dates.last.month + 1,
          1,
        ).subtract(const Duration(days: 1));
        var best = 0;
        var run = 0;
        while (!start.isAfter(end)) {
          final mEnd = DateTime(
            start.year,
            start.month + 1,
            1,
          ).subtract(const Duration(days: 1));
          if (_countInRange(start, mEnd) >= targetFrequency) {
            run++;
          } else {
            run = 0;
          }
          if (run > best) best = run;
          start = DateTime(start.year, start.month + 1, 1);
        }
        return best;

      case HabitInterval.weekdays:
      case HabitInterval.everyXDays:
        return _daySpecificLongestStreak();
    }
  }

  int _daySpecificLongestStreak() {
    var cursor = createdAt.atMidnight;
    final end = DateTime.now().atMidnight;
    var best = 0;
    var run = 0;
    while (!cursor.isAfter(end)) {
      if (isNeutralOn(cursor) || !isScheduledOn(cursor)) {
        cursor = cursor.add(const Duration(days: 1));
        continue;
      }
      if (isSatisfiedOn(cursor)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return best;
  }

  double get moneySaved => hasCost ? cleanDays * dailyCost : 0;

  int get cleanDays {
    if (kind != HabitKind.negative) return 0;
    final floor = createdAt.atMidnight;
    final span = DateTime.now().atMidnight.difference(floor).inDays + 1;
    if (span <= 0) return 0;
    return span - _relapsesSince(floor);
  }

  int _relapsesSince(DateTime floor) {
    final today = DateTime.now().atMidnight;
    var relapses = 0;
    for (final entry in completions.values) {
      final day = _parseDayKey(entry.date);
      if (day == null) continue;
      if (!day.isBefore(floor) && !day.isAfter(today)) relapses++;
    }
    return relapses;
  }

  int get totalCompletions {
    if (hasSubsteps) {
      final ids = substeps.map((s) => s.id).toSet();
      return completions.values
          .where((c) => ids.every(c.steps.contains))
          .length;
    }
    return completions.values.where((c) => c.count >= perDayTarget).length;
  }

  static double _pow(double base, double exponent) {
    var result = 1.0;
    for (var i = 0; i < exponent; i++) {
      result *= base;
    }
    return result;
  }

  static DateTime? _parseDayKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  Habit copyWith({
    String? name,
    String? description,
    String? iconName,
    String? category,
    String? coverPath,
    int? colorIndex,
    bool? isActive,
    HabitKind? kind,
    HabitInterval? interval,
    int? targetFrequency,
    List<int>? scheduleWeekdays,
    int? scheduleEvery,
    double? perDayTarget,
    String? unitLabel,
    double? incrementAmount,
    QuantKind? quantKind,
    String? bookCoverPath,
    double? dailyCost,
    bool? focusOnly,
    int? focusMinutes,
    int? focusBreakMinutes,
    bool? tracking,
    int? startMinute,
    int? durationMinutes,
    List<Substep>? substeps,
    List<VacationPeriod>? vacations,
    List<int>? restDays,
    List<Reminder>? reminders,
    Map<String, Completion>? completions,
    DateTime? archivedAt,
    bool clearArchived = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
      category: category ?? this.category,
      coverPath: coverPath ?? this.coverPath,
      colorIndex: colorIndex ?? this.colorIndex,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      kind: kind ?? this.kind,
      interval: interval ?? this.interval,
      targetFrequency: targetFrequency ?? this.targetFrequency,
      scheduleWeekdays: scheduleWeekdays ?? this.scheduleWeekdays,
      scheduleEvery: scheduleEvery ?? this.scheduleEvery,
      perDayTarget: perDayTarget ?? this.perDayTarget,
      unitLabel: unitLabel ?? this.unitLabel,
      incrementAmount: incrementAmount ?? this.incrementAmount,
      quantKind: quantKind ?? this.quantKind,
      bookCoverPath: bookCoverPath ?? this.bookCoverPath,
      dailyCost: dailyCost ?? this.dailyCost,
      focusOnly: focusOnly ?? this.focusOnly,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      focusBreakMinutes: focusBreakMinutes ?? this.focusBreakMinutes,
      tracking: tracking ?? this.tracking,
      startMinute: startMinute ?? this.startMinute,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      substeps: substeps ?? this.substeps,
      vacations: vacations ?? this.vacations,
      restDays: restDays ?? this.restDays,
      reminders: reminders ?? this.reminders,
      completions: completions ?? this.completions,
      archivedAt: clearArchived ? null : (archivedAt ?? this.archivedAt),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'iconName': iconName,
      'category': category,
      'coverPath': coverPath,
      'colorIndex': colorIndex,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'kind': kind.index,
      'interval': interval.index,
      'targetFrequency': targetFrequency,
      'scheduleWeekdays': json.encode(scheduleWeekdays),
      'scheduleEvery': scheduleEvery,
      'perDayTarget': perDayTarget,
      'unitLabel': unitLabel,
      'incrementAmount': incrementAmount,
      'quantKind': quantKind.index,
      'bookCoverPath': bookCoverPath,
      'dailyCost': dailyCost,
      'focusOnly': focusOnly ? 1 : 0,
      'focusMinutes': focusMinutes,
      'focusBreakMinutes': focusBreakMinutes,
      'tracking': tracking ? 1 : 0,
      'startMinute': startMinute,
      'durationMinutes': durationMinutes,
      'substeps': json.encode(substeps.map((s) => s.toMap()).toList()),
      'vacations': json.encode(vacations.map((v) => v.toMap()).toList()),
      'restDays': json.encode(restDays),
      'reminders': json.encode(reminders.map((r) => r.toMap()).toList()),
      'completions': json.encode(
        completions.map((key, value) => MapEntry(key, value.toMap())),
      ),
      if (archivedAt != null) 'archivedAt': archivedAt!.toIso8601String(),
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      iconName: map['iconName'] as String?,
      category: (map['category'] as String?) ?? '',
      coverPath: (map['coverPath'] as String?) ?? '',
      colorIndex: ((map['colorIndex'] as num?) ?? 0).toInt(),
      isActive: map['isActive'] == true || map['isActive'] == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      kind:
          HabitKind.values[((map['kind'] as num?) ?? 0).toInt().clamp(
            0,
            HabitKind.values.length - 1,
          )],
      interval:
          HabitInterval.values[((map['interval'] as num?) ?? 0).toInt().clamp(
            0,
            HabitInterval.values.length - 1,
          )],
      targetFrequency: ((map['targetFrequency'] as num?) ?? 1).toInt(),
      scheduleWeekdays: map['scheduleWeekdays'] == null
          ? [1, 3, 5]
          : _decodeJsonList(
              map['scheduleWeekdays'],
            ).map((e) => (e as num).toInt()).toList(),
      scheduleEvery: ((map['scheduleEvery'] as num?) ?? 2).toInt(),
      perDayTarget: ((map['perDayTarget'] ?? 1) as num).toDouble(),
      unitLabel: (map['unitLabel'] as String?) ?? '',
      incrementAmount: ((map['incrementAmount'] ?? 1) as num).toDouble(),
      quantKind:
          QuantKind.values[((map['quantKind'] as num?) ?? 0).toInt().clamp(
            0,
            QuantKind.values.length - 1,
          )],
      bookCoverPath: (map['bookCoverPath'] as String?) ?? '',
      dailyCost: ((map['dailyCost'] ?? 0) as num).toDouble(),
      focusOnly: map['focusOnly'] == true || map['focusOnly'] == 1,
      focusMinutes: ((map['focusMinutes'] ?? 25) as num).toInt(),
      focusBreakMinutes: ((map['focusBreakMinutes'] ?? 0) as num).toInt(),
      tracking: map['tracking'] == true || map['tracking'] == 1,
      startMinute: ((map['startMinute'] ?? -1) as num).toInt(),
      durationMinutes: ((map['durationMinutes'] ?? 0) as num).toInt(),
      substeps: _decodeJsonList(map['substeps'])
          .map((s) => Substep.fromMap(Map<String, dynamic>.from(s as Map)))
          .toList(),
      vacations: _decodeJsonList(map['vacations'])
          .map(
            (v) => VacationPeriod.fromMap(Map<String, dynamic>.from(v as Map)),
          )
          .toList(),
      restDays: _decodeJsonList(
        map['restDays'],
      ).map((e) => (e as num).toInt()).toList(),
      reminders: _decodeJsonList(map['reminders'])
          .map((r) => Reminder.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList(),
      completions: _decodeJsonMap(map['completions']).map(
        (key, value) => MapEntry(
          key,
          Completion.fromMap(Map<String, dynamic>.from(value as Map)),
        ),
      ),
      archivedAt: map['archivedAt'] == null
          ? null
          : DateTime.parse(map['archivedAt'] as String),
    );
  }

  String toJson() => json.encode(toMap());

  factory Habit.fromJson(String source) =>
      Habit.fromMap(json.decode(source) as Map<String, dynamic>);
}

// Completion types
enum CheckinType { clean, relapse }

class Completion {
  const Completion({
    required this.date,
    this.count = 1,
    this.hour,
    this.minute,
    this.marks = const [],
    this.steps = const {},
  });

  final String date;
  final double count;
  final int? hour;
  final int? minute;
  final List<int> marks;
  final Set<String> steps;

  Completion copyWith({
    double? count,
    int? hour,
    int? minute,
    List<int>? marks,
    Set<String>? steps,
  }) => Completion(
    date: date,
    count: count ?? this.count,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    marks: marks ?? this.marks,
    steps: steps ?? this.steps,
  );

  List<int> get times {
    if (marks.isNotEmpty) return marks;
    if (hour == null) return const [];
    return [hour! * 60 + (minute ?? 0)];
  }

  List<int> plus(int minuteOfDay) => [...marks, minuteOfDay];

  DateTime? get day => date.length == 10 ? _parseDayKey(date) : null;

  DateTime? get stamp {
    final at = day;
    if (hour == null || at == null) return null;
    return DateTime(at.year, at.month, at.day, hour!, minute ?? 0);
  }

  Map<String, dynamic> toMap() => {
    'date': date,
    'numberOfCompletions': count,
    if (hour != null) 'hour': hour,
    if (minute != null) 'minute': minute,
    if (marks.isNotEmpty) 'marks': marks,
    if (steps.isNotEmpty) 'steps': steps.toList(),
  };

  factory Completion.fromMap(Map<String, dynamic> map) => Completion(
    date: map['date'] as String,
    count: ((map['numberOfCompletions'] ?? map['count'] ?? 1) as num)
        .toDouble(),
    hour: map['hour'] as int?,
    minute: map['minute'] as int?,
    marks: map['marks'] == null
        ? const []
        : [...(map['marks'] as List).map((e) => (e as num).toInt())],
    steps: map['steps'] == null
        ? const {}
        : {...(map['steps'] as List).map((e) => e as String)},
  );
}

DateTime? _parseDayKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

// Substeps for habit checklists
class Substep {
  final String id;
  final String title;
  final bool isCompleted;
  final int sortOrder;
  final DateTime createdAt;

  const Substep({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.sortOrder = 0,
    required this.createdAt,
  });

  Substep copyWith({
    String? id,
    String? title,
    bool? isCompleted,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return Substep(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted ? 1 : 0,
      'sortOrder': sortOrder,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Substep.fromMap(Map<String, dynamic> map) {
    return Substep(
      id: map['id'] as String,
      title: map['title'] as String,
      isCompleted: (map['isCompleted'] as int) == 1,
      sortOrder: (map['sortOrder'] as int?) ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

// Vacation periods
class VacationPeriod {
  final String id;
  final DateTime start;
  final DateTime? end;

  const VacationPeriod({required this.id, required this.start, this.end});

  bool get isOngoing => end == null || end!.isAfter(DateTime.now());

  bool contains(DateTime date) {
    final d = date.atMidnight;
    final s = start.atMidnight;
    final e = end?.atMidnight ?? DateTime.now().atMidnight;
    return !d.isBefore(s) && !d.isAfter(e);
  }

  VacationPeriod copyWith({String? id, DateTime? start, DateTime? end}) {
    return VacationPeriod(
      id: id ?? this.id,
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'start': start.toIso8601String(),
      if (end != null) 'end': end!.toIso8601String(),
    };
  }

  factory VacationPeriod.fromMap(Map<String, dynamic> map) {
    return VacationPeriod(
      id: map['id'] as String,
      start: DateTime.parse(map['start'] as String),
      end: map['end'] == null ? null : DateTime.parse(map['end'] as String),
    );
  }
}

// Reminders
class Reminder {
  const Reminder({
    required this.id,
    required this.hour,
    required this.minute,
    required this.days,
    this.message = '',
    this.everyDays = 1,
    this.everyHours = 0,
    this.anchorEpochDay,
    this.snoozeMinutes = defaultSnoozeMinutes,
  });

  static const defaultSnoozeMinutes = 15;
  static const snoozeChoices = [5, 10, 15];
  static const maxSnoozeMinutes = 720;

  final String id;
  final int hour;
  final int minute;
  final List<int> days;

  final String message;

  final int everyDays;

  final int everyHours;

  final int? anchorEpochDay;

  final int snoozeMinutes;

  bool get isInterval => everyDays >= 2;

  bool get isHourly => everyHours >= 1;

  String get timeLabel {
    final period = hour >= 12 ? 'PM' : 'AM';
    final display = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$display:${minute.toString().padLeft(2, '0')} $period';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hour': hour,
      'minute': minute,
      'selectedDays': days,
      'message': message,
      'everyDays': everyDays,
      'everyHours': everyHours,
      'anchorEpochDay': anchorEpochDay,
      'snoozeMinutes': snoozeMinutes,
    };
  }

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as String,
      hour: (map['hour'] as int),
      minute: (map['minute'] as int),
      days: List<int>.from((map['selectedDays'] ?? map['days']) as List),
      message: (map['message'] ?? '') as String,
      everyDays: (map['everyDays'] ?? 1) as int,
      everyHours: (map['everyHours'] ?? 0) as int,
      anchorEpochDay: map['anchorEpochDay'] as int?,
      snoozeMinutes: (map['snoozeMinutes'] ?? defaultSnoozeMinutes) as int,
    );
  }
}

// HabitCheckin - kept for backward compatibility with existing code
class HabitCheckin {
  final String id;
  final String habitId;
  final CheckinType type;
  final DateTime checkedAt;
  final String? notes;

  const HabitCheckin({
    required this.id,
    required this.habitId,
    required this.type,
    required this.checkedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'habitId': habitId,
      'type': type.index,
      'checkedAt': checkedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory HabitCheckin.fromMap(Map<String, dynamic> map) {
    return HabitCheckin(
      id: map['id'] as String,
      habitId: map['habitId'] as String,
      type: CheckinType.values[map['type'] as int],
      checkedAt: DateTime.parse(map['checkedAt'] as String),
      notes: map['notes'] as String?,
    );
  }
}

List<dynamic> _decodeJsonList(dynamic raw) {
  if (raw == null) return const [];
  if (raw is List) return raw;
  if (raw is String) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = json.decode(raw);
      return decoded is List ? decoded : const [];
    } catch (_) {
      return const [];
    }
  }
  return const [];
}

Map<String, dynamic> _decodeJsonMap(dynamic raw) {
  if (raw == null) return const {};
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = json.decode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      return const {};
    }
  }
  return const {};
}

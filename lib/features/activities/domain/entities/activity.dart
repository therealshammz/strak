import 'dart:convert';

enum RecurrenceType { none, daily, weekly, specificDays }

enum CompletionType { binary, partial, timer }

enum ActivityPriority { low, medium, high, urgent }

class Activity {
  final String id;
  final String title;
  final String description;
  final String categoryId;
  final ActivityPriority priority;
  final Duration plannedDuration;
  final DateTime? plannedStartTime;
  final DateTime? deadline;
  final RecurrenceType recurrenceType;
  final List<int> recurrenceDays;
  final CompletionType completionType;
  final bool isArchived;
  final bool isPreset;
  final String? notes;
  final int reminderMinutesBefore;
  final bool hasReminder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Activity({
    required this.id,
    required this.title,
    this.description = '',
    required this.categoryId,
    this.priority = ActivityPriority.medium,
    this.plannedDuration = const Duration(hours: 1),
    this.plannedStartTime,
    this.deadline,
    this.recurrenceType = RecurrenceType.none,
    this.recurrenceDays = const [],
    this.completionType = CompletionType.binary,
    this.isArchived = false,
    this.isPreset = false,
    this.notes,
    this.reminderMinutesBefore = 15,
    this.hasReminder = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Activity copyWith({
    String? title,
    String? description,
    String? categoryId,
    ActivityPriority? priority,
    Duration? plannedDuration,
    DateTime? plannedStartTime,
    DateTime? deadline,
    RecurrenceType? recurrenceType,
    List<int>? recurrenceDays,
    CompletionType? completionType,
    bool? isArchived,
    String? notes,
    int? reminderMinutesBefore,
    bool? hasReminder,
    DateTime? updatedAt,
  }) {
    return Activity(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      priority: priority ?? this.priority,
      plannedDuration: plannedDuration ?? this.plannedDuration,
      plannedStartTime: plannedStartTime ?? this.plannedStartTime,
      deadline: deadline ?? this.deadline,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceDays: recurrenceDays ?? this.recurrenceDays,
      completionType: completionType ?? this.completionType,
      isArchived: isArchived ?? this.isArchived,
      isPreset: isPreset,
      notes: notes ?? this.notes,
      reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
      hasReminder: hasReminder ?? this.hasReminder,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'categoryId': categoryId,
      'priority': priority.index,
      'plannedDurationMinutes': plannedDuration.inMinutes,
      'plannedStartTime': plannedStartTime?.toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'recurrenceType': recurrenceType.index,
      'recurrenceDays': jsonEncode(recurrenceDays),
      'completionType': completionType.index,
      'isArchived': isArchived ? 1 : 0,
      'isPreset': isPreset ? 1 : 0,
      'notes': notes,
      'reminderMinutesBefore': reminderMinutesBefore,
      'hasReminder': hasReminder ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Activity.fromMap(Map<String, dynamic> map) {
    return Activity(
      id: map['id'] as String,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      categoryId: map['categoryId'] as String,
      priority: ActivityPriority.values[map['priority'] as int],
      plannedDuration: Duration(minutes: map['plannedDurationMinutes'] as int),
      plannedStartTime: map['plannedStartTime'] != null
          ? DateTime.parse(map['plannedStartTime'] as String)
          : null,
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'] as String)
          : null,
      recurrenceType: RecurrenceType.values[map['recurrenceType'] as int],
      recurrenceDays: (jsonDecode(map['recurrenceDays'] as String? ?? '[]') as List)
          .map((e) => e as int)
          .toList(),
      completionType: CompletionType.values[map['completionType'] as int],
      isArchived: (map['isArchived'] as int) == 1,
      isPreset: (map['isPreset'] as int) == 1,
      notes: map['notes'] as String?,
      reminderMinutesBefore: (map['reminderMinutesBefore'] as int?) ?? 15,
      hasReminder: (map['hasReminder'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

/// Student-oriented activity presets shipped as seed data.
///
/// Each preset is a Map matching the `activities` table schema.
/// All presets use deterministic IDs prefixed with `preset_` so the
/// seed method can detect them and avoid duplicate inserts.
///
/// Enum indices (must stay in sync with the Dart enums):
///   ActivityPriority  — low:0, medium:1, high:2, urgent:3
///   CompletionType    — binary:0, partial:1, timer:2
///   RecurrenceType    — none:0, daily:1, weekly:2, specificDays:3
library;

/// Category ID mapping used by presets.
/// Academic → cat_study, Health → cat_health, Personal/Chores → cat_personal.
class _PresetCategory {
  static const study = 'cat_study';
  static const health = 'cat_health';
  static const personal = 'cat_personal';
}

/// Priority indices matching [ActivityPriority].
class _PresetPriority {
  static const medium = 1; // Normal
  static const high = 2;
}

/// Completion-type indices matching [CompletionType].
class _PresetCompletion {
  static const binary = 0;
  static const timer = 2;
}

/// Recurrence-type indices matching [RecurrenceType].
class _PresetRecurrence {
  static const none = 0;
  static const specificDays = 3;
}

/// Weekday indices matching the recurrenceDays encoding used across the app:
/// 0 = Sunday ... 6 = Saturday (same as DateTime.weekday % 7).
class _PresetWeekdays {
  static const mondayThroughFriday = '[1,2,3,4,5]';
}

/// Returns the list of student preset rows ready for database insertion.
List<Map<String, dynamic>> buildStudentPresets(DateTime now) {
  final timestamp = now.toIso8601String();
  return [
    // 1. Lecture/Class
    {
      'id': 'preset_lecture',
      'title': 'Lecture/Class',
      'description': 'Attend a scheduled lecture or class session',
      'categoryId': _PresetCategory.study,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 60,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.specificDays,
      'recurrenceDays': _PresetWeekdays.mondayThroughFriday,
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 2. Study Session
    {
      'id': 'preset_study_session',
      'title': 'Study Session',
      'description': 'Focused study block using Pomodoro technique',
      'categoryId': _PresetCategory.study,
      'priority': _PresetPriority.high,
      'plannedDurationMinutes': 50,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.timer,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 3. Assignment Block
    {
      'id': 'preset_assignment',
      'title': 'Assignment Block',
      'description': 'Dedicated time to work on an assignment',
      'categoryId': _PresetCategory.study,
      'priority': _PresetPriority.high,
      'plannedDurationMinutes': 90,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.timer,
      'isArchived': 0,
      'isPreset': 1,
      'notes': 'Set a deadline after adding this activity',
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 4. Exam Revision
    {
      'id': 'preset_exam_revision',
      'title': 'Exam Revision',
      'description': 'Timed revision session for upcoming exams',
      'categoryId': _PresetCategory.study,
      'priority': _PresetPriority.high,
      'plannedDurationMinutes': 60,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.timer,
      'isArchived': 0,
      'isPreset': 1,
      'notes': 'Set a deadline after adding this activity',
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 5. Reading
    {
      'id': 'preset_reading',
      'title': 'Reading',
      'description': 'Personal or academic reading session',
      'categoryId': _PresetCategory.personal,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 30,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 6. Gym/Exercise
    {
      'id': 'preset_gym',
      'title': 'Gym/Exercise',
      'description': 'Physical exercise or gym session',
      'categoryId': _PresetCategory.health,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 45,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 7. Sleep by [time]
    {
      'id': 'preset_sleep',
      'title': 'Sleep by [time]',
      'description': 'Wind down and be in bed by your target time',
      'categoryId': _PresetCategory.health,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 60,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 30,
      'hasReminder': 1,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 8. Meal Prep
    {
      'id': 'preset_meal_prep',
      'title': 'Meal Prep',
      'description': 'Prepare meals for the day or week ahead',
      'categoryId': _PresetCategory.personal,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 20,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 9. Errand/Chore
    {
      'id': 'preset_errand',
      'title': 'Errand/Chore',
      'description': 'Quick errand or household chore',
      'categoryId': _PresetCategory.personal,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 20,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
    // 10. Social/Downtime
    {
      'id': 'preset_social',
      'title': 'Social/Downtime',
      'description': 'Relaxation and social time — you earned it',
      'categoryId': _PresetCategory.personal,
      'priority': _PresetPriority.medium,
      'plannedDurationMinutes': 60,
      'plannedStartTime': null,
      'deadline': null,
      'recurrenceType': _PresetRecurrence.none,
      'recurrenceDays': '[]',
      'completionType': _PresetCompletion.binary,
      'isArchived': 0,
      'isPreset': 1,
      'notes': null,
      'reminderMinutesBefore': 15,
      'hasReminder': 0,
      'createdAt': timestamp,
      'updatedAt': timestamp,
    },
  ];
}

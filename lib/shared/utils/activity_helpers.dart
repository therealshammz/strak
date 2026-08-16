import 'package:flutter/material.dart';
import '../../features/activities/domain/entities/activity.dart';
import '../../core/theme/app_colors.dart';

String priorityLabel(ActivityPriority priority) {
  switch (priority) {
    case ActivityPriority.urgent:
      return 'Urgent';
    case ActivityPriority.high:
      return 'High';
    case ActivityPriority.medium:
      return 'Medium';
    case ActivityPriority.low:
      return 'Low';
  }
}

Color priorityColor(ActivityPriority priority) {
  return AppColors.getPriorityColor(priority.index);
}

String durationText(Duration d) {
  if (d.inHours > 0) {
    return '${d.inHours}h ${d.inMinutes % 60}m';
  }
  return '${d.inMinutes}m';
}

String completionTypeLabel(CompletionType t) {
  switch (t) {
    case CompletionType.binary:
      return 'Checkbox';
    case CompletionType.partial:
      return 'Slider';
    case CompletionType.timer:
      return 'Timer';
  }
}

String recurrenceLabel(RecurrenceType t) {
  switch (t) {
    case RecurrenceType.none:
      return 'One time';
    case RecurrenceType.daily:
      return 'Daily';
    case RecurrenceType.weekly:
      return 'Weekly';
    case RecurrenceType.specificDays:
      return 'Specific days';
  }
}

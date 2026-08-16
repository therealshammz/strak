import '../entities/activity.dart';

class Completion {
  final String id;
  final String activityId;
  final DateTime completedAt;
  final CompletionType completionType;
  final double partialProgress;
  final Duration actualDuration;
  final Duration plannedDuration;
  final DateTime? plannedStartTime;
  final DateTime? actualStartTime;
  final DateTime? deadline;
  final double procrastinationScore;
  final String? notes;

  const Completion({
    required this.id,
    required this.activityId,
    required this.completedAt,
    required this.completionType,
    this.partialProgress = 1.0,
    this.actualDuration = Duration.zero,
    this.plannedDuration = Duration.zero,
    this.plannedStartTime,
    this.actualStartTime,
    this.deadline,
    this.procrastinationScore = 0.0,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'activityId': activityId,
      'completedAt': completedAt.toIso8601String(),
      'completionType': completionType.index,
      'partialProgress': partialProgress,
      'actualDurationMinutes': actualDuration.inMinutes,
      'plannedDurationMinutes': plannedDuration.inMinutes,
      'plannedStartTime': plannedStartTime?.toIso8601String(),
      'actualStartTime': actualStartTime?.toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'procrastinationScore': procrastinationScore,
      'notes': notes,
    };
  }

  factory Completion.fromMap(Map<String, dynamic> map) {
    return Completion(
      id: map['id'] as String,
      activityId: map['activityId'] as String,
      completedAt: DateTime.parse(map['completedAt'] as String),
      completionType: CompletionType.values[map['completionType'] as int],
      partialProgress: (map['partialProgress'] as num?)?.toDouble() ?? 1.0,
      actualDuration: Duration(minutes: (map['actualDurationMinutes'] as num?)?.toInt() ?? 0),
      plannedDuration: Duration(minutes: (map['plannedDurationMinutes'] as num?)?.toInt() ?? 0),
      plannedStartTime: map['plannedStartTime'] != null
          ? DateTime.parse(map['plannedStartTime'] as String)
          : null,
      actualStartTime: map['actualStartTime'] != null
          ? DateTime.parse(map['actualStartTime'] as String)
          : null,
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'] as String)
          : null,
      procrastinationScore: (map['procrastinationScore'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] as String?,
    );
  }
}

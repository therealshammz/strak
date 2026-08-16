class TimerSession {
  final String id;
  final String activityId;
  final DateTime actualStartTime;
  final DateTime? actualEndTime;
  final Duration plannedDuration;
  final Duration actualDuration;
  final bool isCompleted;
  final int sessionNumber;

  const TimerSession({
    required this.id,
    required this.activityId,
    required this.actualStartTime,
    this.actualEndTime,
    required this.plannedDuration,
    required this.actualDuration,
    this.isCompleted = false,
    this.sessionNumber = 1,
  });

  TimerSession copyWith({
    DateTime? actualEndTime,
    Duration? actualDuration,
    bool? isCompleted,
  }) {
    return TimerSession(
      id: id,
      activityId: activityId,
      actualStartTime: actualStartTime,
      actualEndTime: actualEndTime ?? this.actualEndTime,
      plannedDuration: plannedDuration,
      actualDuration: actualDuration ?? this.actualDuration,
      isCompleted: isCompleted ?? this.isCompleted,
      sessionNumber: sessionNumber,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'activityId': activityId,
      'actualStartTime': actualStartTime.toIso8601String(),
      'actualEndTime': actualEndTime?.toIso8601String(),
      'plannedDurationMinutes': plannedDuration.inMinutes,
      'actualDurationMinutes': actualDuration.inMinutes,
      'isCompleted': isCompleted ? 1 : 0,
      'sessionNumber': sessionNumber,
    };
  }

  factory TimerSession.fromMap(Map<String, dynamic> map) {
    return TimerSession(
      id: map['id'] as String,
      activityId: map['activityId'] as String,
      actualStartTime: DateTime.parse(map['actualStartTime'] as String),
      actualEndTime: map['actualEndTime'] != null
          ? DateTime.parse(map['actualEndTime'] as String)
          : null,
      plannedDuration: Duration(minutes: map['plannedDurationMinutes'] as int),
      actualDuration: Duration(minutes: map['actualDurationMinutes'] as int),
      isCompleted: (map['isCompleted'] as int) == 1,
      sessionNumber: (map['sessionNumber'] as int?) ?? 1,
    );
  }
}

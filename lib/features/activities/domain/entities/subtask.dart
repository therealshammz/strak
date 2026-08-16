class Subtask {
  final String id;
  final String activityId;
  final String title;
  final bool isCompleted;
  final int sortOrder;
  final DateTime createdAt;

  const Subtask({
    required this.id,
    required this.activityId,
    required this.title,
    this.isCompleted = false,
    this.sortOrder = 0,
    required this.createdAt,
  });

  Subtask copyWith({
    String? title,
    bool? isCompleted,
    int? sortOrder,
  }) {
    return Subtask(
      id: id,
      activityId: activityId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'activityId': activityId,
      'title': title,
      'isCompleted': isCompleted ? 1 : 0,
      'sortOrder': sortOrder,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      id: map['id'] as String,
      activityId: map['activityId'] as String,
      title: map['title'] as String,
      isCompleted: (map['isCompleted'] as int) == 1,
      sortOrder: (map['sortOrder'] as int?) ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

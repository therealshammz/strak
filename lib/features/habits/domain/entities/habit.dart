class Habit {
  final String id;
  final String name;
  final String? description;
  final String? iconName;
  final int colorIndex;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Habit({
    required this.id,
    required this.name,
    this.description,
    this.iconName,
    this.colorIndex = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Habit copyWith({
    String? name,
    String? description,
    String? iconName,
    int? colorIndex,
    bool? isActive,
  }) {
    return Habit(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
      colorIndex: colorIndex ?? this.colorIndex,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'iconName': iconName,
      'colorIndex': colorIndex,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      iconName: map['iconName'] as String?,
      colorIndex: (map['colorIndex'] as int?) ?? 0,
      isActive: (map['isActive'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }
}

enum CheckinType { clean, relapse }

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

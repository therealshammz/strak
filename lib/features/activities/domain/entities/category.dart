class Category {
  final String id;
  final String name;
  final int colorIndex;
  final int sortOrder;
  final bool isDefault;
  final DateTime createdAt;

  const Category({
    required this.id,
    required this.name,
    this.colorIndex = 0,
    this.sortOrder = 0,
    this.isDefault = false,
    required this.createdAt,
  });

  Category copyWith({
    String? name,
    int? colorIndex,
    int? sortOrder,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      colorIndex: colorIndex ?? this.colorIndex,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'colorIndex': colorIndex,
      'sortOrder': sortOrder,
      'isDefault': isDefault ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] as String,
      name: map['name'] as String,
      colorIndex: (map['colorIndex'] as int?) ?? 0,
      sortOrder: (map['sortOrder'] as int?) ?? 0,
      isDefault: (map['isDefault'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';

enum NoteType { note, planned, completed }

class HabitNote {
  const HabitNote({
    required this.id,
    required this.habitId,
    required this.date,
    required this.type,
    required this.text,
    this.minutes,
    this.photos = const [],
    required this.createdAt,
  });

  final String id;
  final String habitId;
  final String date;
  final NoteType type;
  final String text;
  final int? minutes;
  final List<String> photos;
  final DateTime createdAt;

  String get title => text.trim().split('\n').first;

  String get body {
    final lines = text.trim().split('\n');
    return lines.length > 1 ? lines.sublist(1).join('\n').trim() : '';
  }

  TimeOfDay? get time => minutes == null
      ? null
      : TimeOfDay(hour: minutes! ~/ 60, minute: minutes! % 60);

  HabitNote copyWith({
    NoteType? type,
    String? text,
    int? minutes,
    List<String>? photos,
    bool clearMinutes = false,
  }) => HabitNote(
    id: id,
    habitId: habitId,
    date: date,
    type: type ?? this.type,
    text: text ?? this.text,
    minutes: clearMinutes ? null : (minutes ?? this.minutes),
    photos: photos ?? this.photos,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'habitId': habitId,
    'date': date,
    'type': type.index,
    'text': text,
    'minutes': minutes,
    'photos': jsonEncode(photos),
    'createdAt': createdAt.toIso8601String(),
  };

  factory HabitNote.fromMap(Map<String, dynamic> map) => HabitNote(
    id: map['id'] as String,
    habitId: (map['habitId'] ?? '') as String,
    date: (map['date'] ?? '') as String,
    type: NoteType.values[((map['type'] ?? 0) as num).toInt().clamp(0, 2)],
    text: (map['text'] ?? '') as String,
    minutes: (map['minutes'] as num?)?.toInt(),
    photos: _decodePhotos(map['photos']),
    createdAt:
        DateTime.tryParse((map['createdAt'] ?? '') as String) ?? DateTime.now(),
  );
}

Color noteTypeColor(BuildContext context, NoteType type) => switch (type) {
  NoteType.note => Theme.of(context).colorScheme.primary,
  NoteType.planned => Colors.orange,
  NoteType.completed => Colors.green,
};

List<String> _decodePhotos(dynamic raw) {
  if (raw == null) return const [];
  if (raw is List) return raw.map((p) => p as String).toList();
  if (raw is String) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((p) => p.toString()).toList();
    } catch (_) {
      return const [];
    }
  }
  return const [];
}

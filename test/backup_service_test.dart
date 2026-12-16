import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/export/providers/backup_service.dart';
import 'package:activity_tracker/features/habits/domain/entities/habit.dart';
import 'package:activity_tracker/features/import/import_service.dart';

Map<String, dynamic> _strakHabit({
  String id = 'h1',
  String name = 'Read',
  int colorIndex = 2,
  double perDayTarget = 1,
  String createdAt = '2026-08-01T08:00:00.000',
  Map<String, dynamic> completions = const {},
}) => {
  'id': id,
  'name': name,
  'colorIndex': colorIndex,
  'perDayTarget': perDayTarget,
  'unitLabel': '',
  'kind': 0,
  'createdAt': createdAt,
  'updatedAt': createdAt,
  'completions': completions,
};

void main() {
  group('BackupService.parse', () {
    test('round trips a strak backup with all tables', () {
      final backup = <String, dynamic>{
        'activities': [
          {
            'id': 'a1',
            'title': 'Study',
            'categoryId': 'c1',
            'createdAt': '2026-08-01T08:00:00.000',
            'updatedAt': '2026-08-01T08:00:00.000',
            'priority': 1,
            'plannedDurationMinutes': 60,
          },
        ],
        'categories': [
          {
            'id': 'c1',
            'name': 'Work',
            'colorIndex': 0,
            'sortOrder': 0,
            'isDefault': 1,
            'createdAt': '2026-08-01T08:00:00.000',
          },
        ],
        'subtasks': <dynamic>[],
        'completions': <dynamic>[],
        'timerSessions': <dynamic>[],
        'habits': [
          _strakHabit(
            completions: {
              '2026-08-01': {
                'date': '2026-08-01',
                'numberOfCompletions': 1.0,
                'hour': 9,
                'minute': 30,
              },
            },
          ),
        ],
        'habitCheckins': <dynamic>[],
        'habitNotes': [
          {
            'id': 'n1',
            'habitId': 'h1',
            'date': '2026-08-01',
            'type': 0,
            'text': 'nice',
            'minutes': null,
            'photos': <String>[],
            'createdAt': '2026-08-01T10:00:00.000',
          },
        ],
        'focusSessions': [
          {
            'id': 'f1',
            'habitId': 'h1',
            'targetMinutes': 25,
            'seconds': 1500,
            'completed': 1,
            'startedAt': '2026-08-01T09:00:00.000',
          },
        ],
        'dailySummaries': <dynamic>[],
      };

      final encoded = BackupService.encode(backup);
      final parsed = BackupService.parse(encoded);

      expect(parsed.app, 'strak');
      expect(parsed.version, kBackupVersion);
      expect(parsed.exportedAt, isNotNull);
      expect(parsed.skipped, 0);
      expect(parsed.habits, hasLength(1));
      expect(parsed.habits.single['name'], 'Read');
      expect(parsed.notes, hasLength(1));
      expect(parsed.focus, hasLength(1));
      expect(parsed.categories, hasLength(1));
      expect(parsed.tables['activities'], hasLength(1));
      expect(parsed.skipped, 0);
      expect(parsed.habits.single['completions']['2026-08-01']['hour'], 9);
    });

    test('converts a Streak backup into strak tables', () {
      final raw = json.encode({
        'app': 'streak',
        'version': 1,
        'exportedAt': '2026-08-01T10:00:00.000',
        'habits': [
          {
            'id': 'h1',
            'name': 'No sugar',
            'icon': 'coffee',
            'color': 0xFFE53935,
            'numberOfCompletionsPerDay': 1,
            'kind': 1,
            'createdAt': '2026-07-01T00:00:00.000',
            'completions': {
              '2026-07-02': {'date': '2026-07-02', 'numberOfCompletions': 1.0},
            },
          },
        ],
        'notes': [
          {
            'id': 'n1',
            'habitId': 'h1',
            'date': '2026-07-02',
            'type': 0,
            'text': 'kept it',
            'photos': <String>[],
            'createdAt': '2026-07-02T10:00:00.000',
          },
        ],
        'focus': [
          {
            'id': 'f1',
            'habitId': 'h1',
            'targetMinutes': 25,
            'seconds': 1200,
            'completed': true,
            'startedAt': '2026-07-02T09:00:00.000',
          },
        ],
        'categories': [
          {'id': 'c1', 'name': 'Health', 'color': 0xFF34D399, 'icon': 'heart'},
        ],
        'todos': [
          {'id': 't1', 'text': 'ignored'},
        ],
      });

      final data = BackupService.parse(raw);

      expect(data.app, 'streak');
      expect(data.skipped, 0);
      expect(data.habits, hasLength(1));
      expect(data.notes, hasLength(1));
      expect(data.focus, hasLength(1));
      expect(data.categories, hasLength(1));

      final habit = Habit.fromMap(
        Map<String, dynamic>.from(data.habits.single),
      );
      expect(habit.name, 'No sugar');
      expect(habit.kind, HabitKind.negative);
      expect(habit.colorIndex, ImportService.nearestColorIndex(0xFFE53935));
      expect(habit.completions['2026-07-02'], isNotNull);
      expect(habit.iconName, 'coffee');

      final category = data.categories.single;
      expect(category['name'], 'Health');
      expect(
        category['colorIndex'],
        ImportService.nearestColorIndex(0xFF34D399),
      );
    });

    test('accepts the old plain list of streak habits', () {
      final raw = json.encode([
        {
          'id': 'h1',
          'name': 'Read',
          'color': 0xFF2196F3,
          'numberOfCompletionsPerDay': 1,
          'createdAt': '2026-07-01T00:00:00.000',
        },
        {
          'id': 'h2',
          'name': 'Walk',
          'color': 0xFF34C759,
          'numberOfCompletionsPerDay': 1,
          'createdAt': '2026-07-01T00:00:00.000',
        },
      ]);

      final data = BackupService.parse(raw);
      expect(data.habits, hasLength(2));
      expect(data.notes, isEmpty);
    });

    test('skips one broken record but keeps the rest', () {
      final raw = json.encode({
        'habits': [
          _strakHabit(id: 'h1', name: 'Keep'),
          {'nope': true},
          _strakHabit(id: 'h2', name: 'Keep too'),
        ],
        'habitNotes': [
          {'garbage': 1},
        ],
      });

      final data = BackupService.parse(raw);
      expect(data.habits, hasLength(2));
      expect(data.notes, isEmpty);
      expect(data.skipped, 2);
    });

    test('junk and empty files are rejected', () {
      expect(() => BackupService.parse('not json'), throwsException);
      expect(() => BackupService.parse('{}'), throwsException);
      expect(() => BackupService.parse('[]'), throwsException);
      expect(
        () => BackupService.parse(json.encode({'habits': []})),
        throwsException,
      );
    });
  });

  group('BackupService metadata', () {
    test('payloadFor always stamps strak metadata', () {
      final payload = BackupService.payloadFor({
        'app': 'streak',
        'version': 99,
        'habits': <dynamic>[],
      });
      expect(payload['app'], 'strak');
      expect(payload['version'], kBackupVersion);
      expect(payload['exportedAt'], isA<String>());
      expect(payload['habits'], isEmpty);
    });
  });
}

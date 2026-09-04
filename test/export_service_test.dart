import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/export/providers/export_service.dart';

Map<String, Object?> _activity({
  String id = 'act_1',
  String title = 'Study math',
  String categoryId = 'cat_study',
  int priority = 1,
  int plannedDurationMinutes = 60,
  String createdAt = '2026-08-10T09:00:00.000',
}) {
  return {
    'id': id,
    'title': title,
    'categoryId': categoryId,
    'priority': priority,
    'plannedDurationMinutes': plannedDurationMinutes,
    'createdAt': createdAt,
  };
}

Map<String, Object?> _completion({
  String activityId = 'act_1',
  String completedAt = '2026-08-10T10:00:00.000',
  int completionType = 0,
  double partialProgress = 1.0,
  double procrastinationScore = 12.3,
}) {
  return {
    'activityId': activityId,
    'completedAt': completedAt,
    'completionType': completionType,
    'partialProgress': partialProgress,
    'procrastinationScore': procrastinationScore,
  };
}

Map<String, Object?> _habit({
  String id = 'h1',
  String name = 'No sugar',
  int isActive = 1,
  String createdAt = '2026-08-01T08:00:00.000',
  int kind = 0,
  String category = '',
  double perDayTarget = 1.0,
  String unitLabel = '',
}) {
  return {
    'id': id,
    'name': name,
    'isActive': isActive,
    'createdAt': createdAt,
    'kind': kind,
    'category': category,
    'perDayTarget': perDayTarget,
    'unitLabel': unitLabel,
  };
}

void main() {
  group('ExportService.buildCsvString', () {
    test('produces section headers and column headers', () {
      final csv = ExportService.buildCsvString(
        activities: [],
        completions: [],
        habits: [],
      );

      final lines = csv.split('\r\n');
      expect(lines[0], '=== ACTIVITIES ===');
      expect(lines[1], 'ID,Title,Category,Priority,Planned Duration (min),Created');
      expect(lines[2], '');
      expect(lines[3], '=== COMPLETIONS ===');
      expect(lines[4], 'Activity ID,Completed At,Type,Progress,Procrastination Score');
      expect(lines[5], '');
      expect(lines[6], '=== HABITS ===');
      expect(lines[7], 'ID,Name,Kind,Active,Created,Category,Daily Target,Unit');
    });

    test('escapes fields containing commas and quotes', () {
      final csv = ExportService.buildCsvString(
        activities: [
          _activity(title: 'Study, hard'),
          _activity(title: '5" TV'),
        ],
        completions: [],
        habits: [],
      );

      expect(csv, contains('"Study, hard"'));
      expect(csv, contains('"5"" TV"'));
    });

    test('passes ISO-8601 date strings through verbatim', () {
      final csv = ExportService.buildCsvString(
        activities: [_activity(createdAt: '2026-08-10T09:00:00.000')],
        completions: [_completion(completedAt: '2026-08-10T10:00:00.000')],
        habits: [_habit(createdAt: '2026-08-01T08:00:00.000')],
      );

      expect(csv, contains('2026-08-10T09:00:00.000'));
      expect(csv, contains('2026-08-10T10:00:00.000'));
      expect(csv, contains('2026-08-01T08:00:00.000'));
    });

    test('maps priority indices to names and clamps out-of-range values', () {
      final csv = ExportService.buildCsvString(
        activities: [
          _activity(id: 'a0', title: 'Low prio', priority: 0),
          _activity(id: 'a1', title: 'Medium prio', priority: 1),
          _activity(id: 'a2', title: 'High prio', priority: 2),
          _activity(id: 'a3', title: 'Urgent prio', priority: 3),
          _activity(id: 'a4', title: 'Clamped high', priority: 99),
          _activity(id: 'a5', title: 'Clamped low', priority: -5),
        ],
        completions: [],
        habits: [],
      );

      final lines = csv.split('\r\n');
      expect(lines[2], contains(',Low,'));
      expect(lines[3], contains(',Medium,'));
      expect(lines[4], contains(',High,'));
      expect(lines[5], contains(',Urgent,'));
      expect(lines[6], contains(',Urgent,'));
      expect(lines[7], contains(',Low,'));
    });

    test('formats progress and procrastination scores to fixed decimals', () {
      final csv = ExportService.buildCsvString(
        activities: [],
        completions: [
          _completion(partialProgress: 0.5, procrastinationScore: 12.34),
          _completion(partialProgress: 1.0, procrastinationScore: 0.0),
        ],
        habits: [],
      );

      final lines = csv.split('\r\n');
      expect(lines[5], contains('0.50'));
      expect(lines[5], contains('12.3'));
      expect(lines[6], contains('1.00'));
      expect(lines[6], contains('0.0'));
    });

    test('renders habit active state as Yes/No', () {
      final csv = ExportService.buildCsvString(
        activities: [],
        completions: [],
        habits: [
          _habit(id: 'h1', name: 'Active habit', isActive: 1),
          _habit(id: 'h2', name: 'Inactive habit', isActive: 0),
        ],
      );

      final lines = csv.split('\r\n');
      expect(lines[8], contains(',Yes,'));
      expect(lines[9], contains(',No,'));
    });

    test('prefixes formula-like free-text fields to prevent CSV injection', () {
      final csv = ExportService.buildCsvString(
        activities: [
          _activity(id: 'a1', title: '=HYPERLINK("https://evil.example","x")'),
          _activity(id: 'a2', title: '+cmd /c calc'),
          _activity(id: 'a3', title: '-2+3+cmd'),
          _activity(id: 'a4', title: '@SUM(A1:A9)'),
        ],
        completions: [],
        habits: [],
      );

      expect(csv, contains("'=HYPERLINK"));
      expect(csv, contains("'+cmd /c calc"));
      expect(csv, contains("'-2+3+cmd"));
      expect(csv, contains("'@SUM(A1:A9)"));
    });

    test('builds a full export with all three sections populated', () {
      final csv = ExportService.buildCsvString(
        activities: [
          _activity(id: 'act_1', title: 'Study math', plannedDurationMinutes: 60),
        ],
        completions: [
          _completion(
            activityId: 'act_1',
            completionType: 2,
            partialProgress: 1.0,
            procrastinationScore: 0.0,
          ),
        ],
        habits: [
          _habit(id: 'h1', name: 'No sugar'),
        ],
      );

      final lines = csv.split('\r\n');
      expect(lines, hasLength(11));
      expect(lines[2], 'act_1,Study math,cat_study,Medium,60,2026-08-10T09:00:00.000');
      expect(lines[6], 'act_1,2026-08-10T10:00:00.000,2,1.00,0.0');
      expect(lines[10], 'h1,No sugar,Positive,Yes,2026-08-01T08:00:00.000,,1.0,');
    });
  });
}

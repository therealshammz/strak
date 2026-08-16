import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/activities/domain/entities/activity.dart';
import 'package:activity_tracker/features/activities/domain/entities/completion.dart';
import 'package:activity_tracker/features/procrastination/domain/entities/behaviour_engine.dart';

Completion _completion({
  required String id,
  DateTime? completedAt,
  Duration actualDuration = Duration.zero,
  Duration plannedDuration = Duration.zero,
  DateTime? deadline,
  double procrastinationScore = 0.0,
}) {
  return Completion(
    id: id,
    activityId: 'act_$id',
    completedAt: completedAt ?? DateTime(2026, 8, 10, 10, 0),
    completionType: CompletionType.binary,
    actualDuration: actualDuration,
    plannedDuration: plannedDuration,
    deadline: deadline,
    procrastinationScore: procrastinationScore,
  );
}

void main() {
  final engine = BehaviourEngine();

  group('BehaviourEngine.analyze', () {
    test('returns a general onboarding insight for empty stats', () {
      final insights = engine.analyze(
        completions: const [],
      );
      expect(insights, hasLength(1));
      expect(insights.single.category, 'general');
      expect(insights.single.confidence, 1.0);
      expect(insights.single.message, contains('Start tracking activities'));
    });

    test('flags consistent underestimation of task duration', () {
      final completions = [
        _completion(
          id: '1',
          actualDuration: const Duration(minutes: 90),
          plannedDuration: const Duration(minutes: 60),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'duration' && i.message.contains('underestimate')),
        isTrue,
      );
    });

    test('flags overestimation when tasks finish much faster', () {
      final completions = [
        _completion(
          id: '1',
          actualDuration: const Duration(minutes: 30),
          plannedDuration: const Duration(minutes: 60),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'duration' && i.message.contains('faster')),
        isTrue,
      );
    });

    test('reports well-calibrated estimates', () {
      final completions = [
        _completion(
          id: '1',
          actualDuration: const Duration(minutes: 60),
          plannedDuration: const Duration(minutes: 60),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'duration' && i.message.contains('well-calibrated')),
        isTrue,
      );
    });

    test('detects a morning peak and formats the hour', () {
      final completions = [
        _completion(id: '1', completedAt: DateTime(2026, 8, 10, 10, 0)),
        _completion(id: '2', completedAt: DateTime(2026, 8, 10, 10, 30)),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'timing' && i.message.contains('10am')),
        isTrue,
      );
    });

    test('flags a majority of deadline misses (all-missed case)', () {
      final completions = [
        _completion(
          id: '1',
          completedAt: DateTime(2026, 8, 10, 12, 0),
          deadline: DateTime(2026, 8, 10, 11, 0),
        ),
        _completion(
          id: '2',
          completedAt: DateTime(2026, 8, 10, 13, 0),
          deadline: DateTime(2026, 8, 10, 12, 0),
        ),
        _completion(
          id: '3',
          completedAt: DateTime(2026, 8, 10, 14, 0),
          deadline: DateTime(2026, 8, 10, 13, 0),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any(
          (i) => i.category == 'deadline' && i.message.contains('100% of tasks after deadline'),
        ),
        isTrue,
      );
    });

    test('emits no deadline insight when everything was on time (all-done case)', () {
      final completions = [
        _completion(
          id: '1',
          completedAt: DateTime(2026, 8, 10, 10, 0),
          deadline: DateTime(2026, 8, 10, 12, 0),
          actualDuration: const Duration(minutes: 60),
          plannedDuration: const Duration(minutes: 60),
        ),
        _completion(
          id: '2',
          completedAt: DateTime(2026, 8, 10, 11, 0),
          deadline: DateTime(2026, 8, 10, 13, 0),
          actualDuration: const Duration(minutes: 60),
          plannedDuration: const Duration(minutes: 60),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(insights.any((i) => i.category == 'deadline'), isFalse);
      expect(insights.any((i) => i.message.contains('well-calibrated')), isTrue);
    });

    test('praises consistent daily habits across multiple days', () {
      final completions = List.generate(
        7,
        (i) => _completion(
          id: '$i',
          completedAt: DateTime(2026, 8, 10 + i, 10),
        ),
      );
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'consistency' && i.message.contains('consistent')),
        isTrue,
      );
    });

    test('single-day burst does not produce the consistent praise', () {
      final completions = List.generate(
        7,
        (i) => _completion(
          id: '$i',
          completedAt: DateTime(2026, 8, 10, 10, i),
        ),
      );
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'consistency' && i.message.contains('consistent')),
        isFalse,
      );
      expect(
        insights.any((i) => i.category == 'consistency'),
        isTrue,
      );
    });

    test('flags highly variable daily activity', () {
      final completions = [
        ...List.generate(
          1,
          (i) => _completion(id: 'a$i', completedAt: DateTime(2026, 8, 10, 10, i)),
        ),
        ...List.generate(
          6,
          (i) => _completion(id: 'b$i', completedAt: DateTime(2026, 8, 11, 10, i)),
        ),
      ];
      final insights = engine.analyze(
        completions: completions,
      );
      expect(
        insights.any((i) => i.category == 'consistency' && i.message.contains('varies')),
        isTrue,
      );
    });

    test('flags a recent procrastination increase', () {
      final recent = List.generate(
        5,
        (i) => _completion(
          id: 'r$i',
          completedAt: DateTime(2026, 8, 12, 10, i),
          procrastinationScore: 60.0,
        ),
      );
      final older = List.generate(
        5,
        (i) => _completion(
          id: 'o$i',
          completedAt: DateTime(2026, 8, 11, 10, i),
          procrastinationScore: 20.0,
        ),
      );
      final insights = engine.analyze(
        completions: [...recent, ...older],
      );
      expect(
        insights.any((i) => i.category == 'procrastination' && i.message.contains('increased')),
        isTrue,
      );
    });

    test('flags a recent procrastination improvement', () {
      final recent = List.generate(
        5,
        (i) => _completion(
          id: 'r$i',
          completedAt: DateTime(2026, 8, 12, 10, i),
          procrastinationScore: 20.0,
        ),
      );
      final older = List.generate(
        5,
        (i) => _completion(
          id: 'o$i',
          completedAt: DateTime(2026, 8, 11, 10, i),
          procrastinationScore: 60.0,
        ),
      );
      final insights = engine.analyze(
        completions: [...recent, ...older],
      );
      expect(
        insights.any((i) => i.category == 'procrastination' && i.message.contains('dropped')),
        isTrue,
      );
    });

    test('computes week-over-week productivity deltas (improvement)', () {
      final now = DateTime.now();
      final thisWeek = List.generate(
        10,
        (i) => _completion(id: 't$i', completedAt: now.subtract(Duration(days: i % 3 + 1, minutes: i))),
      );
      final lastWeek = List.generate(
        5,
        (i) => _completion(id: 'l$i', completedAt: now.subtract(Duration(days: 10 + i % 2, minutes: i))),
      );
      final insights = engine.analyze(
        completions: [...thisWeek, ...lastWeek],
      );
      // 10 this week vs 5 last week -> +100%
      expect(
        insights.any(
          (i) => i.category == 'productivity' && i.message.contains('improved 100%'),
        ),
        isTrue,
      );
    });

    test('computes week-over-week productivity deltas (decline)', () {
      final now = DateTime.now();
      final thisWeek = List.generate(
        5,
        (i) => _completion(id: 't$i', completedAt: now.subtract(Duration(days: i % 3 + 1, minutes: i))),
      );
      final lastWeek = List.generate(
        10,
        (i) => _completion(id: 'l$i', completedAt: now.subtract(Duration(days: 10 + i % 2, minutes: i))),
      );
      final insights = engine.analyze(
        completions: [...thisWeek, ...lastWeek],
      );
      // 5 this week vs 10 last week -> -50%
      expect(
        insights.any(
          (i) => i.category == 'productivity' && i.message.contains('dropped 50%'),
        ),
        isTrue,
      );
    });
  });
}

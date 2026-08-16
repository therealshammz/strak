import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/activities/domain/entities/activity.dart';
import 'package:activity_tracker/features/activities/domain/entities/completion.dart';
import 'package:activity_tracker/features/procrastination/domain/entities/procrastination_engine.dart';

void main() {
  group('ProcrastinationEngine.calculateScore', () {
    final engine = ProcrastinationEngine();

    test('returns 0.0 when no inputs are provided', () {
      expect(engine.calculateScore(), 0.0);
    });

    test('returns 0.0 for an early start (negative delay)', () {
      final planned = DateTime(2026, 8, 10, 14, 0);
      final actual = DateTime(2026, 8, 10, 13, 0);
      expect(
        engine.calculateScore(plannedStartTime: planned, actualStartTime: actual),
        0.0,
      );
    });

    test('returns 0.0 for a start exactly on time', () {
      final planned = DateTime(2026, 8, 10, 14, 0);
      final actual = DateTime(2026, 8, 10, 14, 0);
      expect(
        engine.calculateScore(plannedStartTime: planned, actualStartTime: actual),
        0.0,
      );
    });

    test('normalizes delay against the 24h window', () {
      // 6h delay -> 0.25 normalized -> raw 25 -> weighted 20 + 5 * 0.8 = 24
      final planned = DateTime(2026, 8, 10, 10, 0);
      final actual = DateTime(2026, 8, 10, 16, 0);
      expect(
        engine.calculateScore(plannedStartTime: planned, actualStartTime: actual),
        closeTo(24.0, 0.0001),
      );
    });

    test('clamps delays beyond the 24h window to 100', () {
      final planned = DateTime(2026, 8, 10, 10, 0);
      final actual = planned.add(const Duration(hours: 30));
      expect(
        engine.calculateScore(plannedStartTime: planned, actualStartTime: actual),
        100.0,
      );
    });

    test('zero-window guard: sub-minute delay scores 0', () {
      final planned = DateTime(2026, 8, 10, 10, 0, 0, 0);
      final actual = DateTime(2026, 8, 10, 10, 0, 30);
      expect(
        engine.calculateScore(plannedStartTime: planned, actualStartTime: actual),
        0.0,
      );
    });

    test('returns 100.0 when starting after the deadline', () {
      final deadline = DateTime(2026, 8, 10, 10, 0);
      final actual = DateTime(2026, 8, 10, 11, 0);
      expect(
        engine.calculateScore(deadline: deadline, actualStartTime: actual),
        100.0,
      );
    });

    test('zero-window guard: starting exactly at the deadline scores 100', () {
      final deadline = DateTime(2026, 8, 10, 18, 0);
      final actual = DateTime(2026, 8, 10, 18, 0);
      expect(
        engine.calculateScore(deadline: deadline, actualStartTime: actual),
        100.0,
      );
    });

    test('computes deadline ratio from the 8h reference window', () {
      // 4h before deadline -> ratio 0.5 -> raw 50 -> weighted 44
      final deadline = DateTime(2026, 8, 10, 18, 0);
      final actual = DateTime(2026, 8, 10, 14, 0);
      expect(
        engine.calculateScore(deadline: deadline, actualStartTime: actual),
        closeTo(44.0, 0.0001),
      );
    });

    test('started far before deadline scores 0', () {
      final deadline = DateTime(2026, 8, 10, 18, 0);
      final actual = DateTime(2026, 8, 10, 9, 0);
      expect(
        engine.calculateScore(deadline: deadline, actualStartTime: actual),
        0.0,
      );
    });

    test('completedAt drives the deadline score when start time is absent', () {
      final deadline = DateTime(2026, 8, 10, 12, 0);
      final completed = DateTime(2026, 8, 10, 15, 0);
      expect(
        engine.calculateScore(deadline: deadline, completedAt: completed),
        100.0,
      );
    });
  });

  group('ProcrastinationEngine.aggregateScores', () {
    final engine = ProcrastinationEngine();

    test('returns 0 for an empty list', () {
      expect(engine.aggregateScores([]), 0.0);
    });

    test('averages non-empty scores', () {
      expect(engine.aggregateScores([2.0, 4.0, 6.0]), closeTo(4.0, 0.0001));
    });
  });

  group('ProcrastinationEngine.getCategoryScores', () {
    final engine = ProcrastinationEngine();

    test('groups completion scores by activityId and averages them', () {
      final completions = [
        Completion(
          id: 'c1',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10),
          completionType: CompletionType.binary,
          procrastinationScore: 10.0,
        ),
        Completion(
          id: 'c2',
          activityId: 'a1',
          completedAt: DateTime(2026, 8, 10),
          completionType: CompletionType.binary,
          procrastinationScore: 20.0,
        ),
        Completion(
          id: 'c3',
          activityId: 'a2',
          completedAt: DateTime(2026, 8, 10),
          completionType: CompletionType.binary,
          procrastinationScore: 60.0,
        ),
      ];

      final scores = engine.getCategoryScores(completions);
      expect(scores['a1'], closeTo(15.0, 0.0001));
      expect(scores['a2'], closeTo(60.0, 0.0001));
    });

    test('returns an empty map for no completions', () {
      expect(engine.getCategoryScores([]), isEmpty);
    });
  });

  group('ProcrastinationEngine.getScoreLabel', () {
    final engine = ProcrastinationEngine();

    test('maps scores to labels at every boundary', () {
      expect(engine.getScoreLabel(0), 'Excellent');
      expect(engine.getScoreLabel(15), 'Excellent');
      expect(engine.getScoreLabel(16), 'Good');
      expect(engine.getScoreLabel(30), 'Good');
      expect(engine.getScoreLabel(31), 'Moderate');
      expect(engine.getScoreLabel(50), 'Moderate');
      expect(engine.getScoreLabel(51), 'High');
      expect(engine.getScoreLabel(70), 'High');
      expect(engine.getScoreLabel(71), 'Critical');
      expect(engine.getScoreLabel(100), 'Critical');
    });
  });
}

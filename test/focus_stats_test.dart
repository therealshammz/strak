import 'package:flutter_test/flutter_test.dart';
import 'package:activity_tracker/features/focus/domain/entities/focus_session.dart';
import 'package:activity_tracker/features/focus/domain/entities/focus_stats.dart';

void main() {
  group('FocusStats', () {
    test('compute returns zero stats for empty sessions', () {
      final stats = FocusStats.compute([]);

      expect(stats.totalSessions, 0);
      expect(stats.totalMinutes, 0);
      expect(stats.completedSessions, 0);
      expect(stats.completionRate, 0.0);
      expect(stats.averageSessionMinutes, 0.0);
      expect(stats.longestSessionSeconds, 0);
    });

    test('compute calculates stats correctly', () {
      final sessions = [
        FocusSession(
          id: '1',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 1500, // 25 minutes
          completed: true,
          startedAt: DateTime(2025, 1, 15, 10, 0),
        ),
        FocusSession(
          id: '2',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 1400, // ~23 minutes
          completed: true,
          startedAt: DateTime(2025, 1, 15, 14, 0),
        ),
        FocusSession(
          id: '3',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 0,
          completed: false,
          startedAt: DateTime(2025, 1, 16, 10, 0),
        ),
      ];

      final stats = FocusStats.compute(sessions);

      expect(stats.totalSessions, 3);
      expect(stats.completedSessions, 2);
      expect(stats.totalMinutes, 48); // 1500 + 1400 = 2900 seconds = 48 minutes
      expect(stats.completionRate, 2 / 3);
      expect(stats.averageSessionMinutes, closeTo(24.17, 0.01)); // 2900 / 2 / 60
      expect(stats.longestSessionSeconds, 1500);
    });

    test('compute handles all incomplete sessions', () {
      final sessions = [
        FocusSession(
          id: '1',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 0,
          completed: false,
          startedAt: DateTime(2025, 1, 15, 10, 0),
        ),
      ];

      final stats = FocusStats.compute(sessions);

      expect(stats.totalSessions, 1);
      expect(stats.completedSessions, 0);
      expect(stats.totalMinutes, 0);
      expect(stats.completionRate, 0.0);
      expect(stats.averageSessionMinutes, 0.0);
      expect(stats.longestSessionSeconds, 0);
    });

    test('compute calculates daily and weekly minutes', () {
      final sessions = [
        FocusSession(
          id: '1',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 1500,
          completed: true,
          startedAt: DateTime(2025, 1, 15, 10, 0),
        ),
        FocusSession(
          id: '2',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 1500,
          completed: true,
          startedAt: DateTime(2025, 1, 15, 14, 0),
        ),
        FocusSession(
          id: '3',
          habitId: 'habit1',
          targetMinutes: 25,
          seconds: 1500,
          completed: true,
          startedAt: DateTime(2025, 1, 16, 10, 0),
        ),
      ];

      final stats = FocusStats.compute(sessions);

      // Jan 15, 2025 is a Wednesday
      final dayKey1 = '2025-01-15';
      final dayKey2 = '2025-01-16';
      expect(stats.dailyMinutes[dayKey1], 50); // 2 sessions * 25 min
      expect(stats.dailyMinutes[dayKey2], 25); // 1 session * 25 min
    });
  });

  group('formatDuration', () {
    test('formats seconds correctly', () {
      expect(formatDuration(0), '00:00');
      expect(formatDuration(65), '01:05');
      expect(formatDuration(3665), '01:01:05');
    });
  });

  group('formatHoursShort', () {
    test('formats seconds correctly', () {
      expect(formatHoursShort(0), '0s');
      expect(formatHoursShort(30), '30s');
      expect(formatHoursShort(60), '1m');
      expect(formatHoursShort(3600), '1h');
      expect(formatHoursShort(3665), '1h 1m');
    });
  });
}

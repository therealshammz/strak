import 'package:flutter/foundation.dart';
import 'focus_session.dart';

@immutable
class FocusStats {
  const FocusStats({
    required this.totalSessions,
    required this.totalMinutes,
    required this.completedSessions,
    required this.completionRate,
    required this.averageSessionMinutes,
    required this.longestSessionSeconds,
    required this.dailyMinutes,
    required this.weeklyMinutes,
  });

  final int totalSessions;
  final int totalMinutes;
  final int completedSessions;
  final double completionRate;
  final double averageSessionMinutes;
  final int longestSessionSeconds;
  final Map<String, int> dailyMinutes;
  final Map<String, int> weeklyMinutes;

  static FocusStats compute(List<FocusSession> sessions) {
    final totalSessions = sessions.length;
    final completed = sessions.where((s) => s.completed).toList();
    final completedSessions = completed.length;
    final totalSeconds = completed.fold<int>(0, (sum, s) => sum + s.seconds);
    final totalMinutes = totalSeconds ~/ 60;
    final completionRate = totalSessions == 0 ? 0.0 : completedSessions / totalSessions;
    final averageSessionMinutes = completedSessions == 0
        ? 0.0
        : totalSeconds / completedSessions / 60;
    final longestSessionSeconds = completed.isEmpty
        ? 0
        : completed.map((s) => s.seconds).reduce((a, b) => a > b ? a : b);

    final dailyMinutes = <String, int>{};
    final weeklyMinutes = <String, int>{};

    for (final session in completed) {
      final dayKey = '${session.startedAt.year}-${session.startedAt.month.toString().padLeft(2, '0')}-${session.startedAt.day.toString().padLeft(2, '0')}';
      dailyMinutes[dayKey] = (dailyMinutes[dayKey] ?? 0) + session.seconds ~/ 60;

      final weekKey = '${session.startedAt.year}-${_weekNumber(session.startedAt)}';
      weeklyMinutes[weekKey] = (weeklyMinutes[weekKey] ?? 0) + session.seconds ~/ 60;
    }

    return FocusStats(
      totalSessions: totalSessions,
      totalMinutes: totalMinutes,
      completedSessions: completedSessions,
      completionRate: completionRate,
      averageSessionMinutes: averageSessionMinutes,
      longestSessionSeconds: longestSessionSeconds,
      dailyMinutes: dailyMinutes,
      weeklyMinutes: weeklyMinutes,
    );
  }

  static int _weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final firstMonday = firstDayOfYear.weekday == 1
        ? firstDayOfYear
        : firstDayOfYear.add(Duration(days: (8 - firstDayOfYear.weekday) % 7));
    if (date.isBefore(firstMonday)) {
      return 52;
    }
    return ((date.difference(firstMonday).inDays) / 7).floor() + 1;
  }
}

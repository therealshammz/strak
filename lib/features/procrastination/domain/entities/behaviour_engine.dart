import 'dart:math';
import '../../../activities/domain/entities/completion.dart';

class BehaviourInsight {
  final String message;
  final String category;
  final double confidence;

  const BehaviourInsight({
    required this.message,
    required this.category,
    this.confidence = 0.8,
  });
}

class BehaviourEngine {
  List<BehaviourInsight> analyze({
    required List<Completion> completions,
  }) {
    final insights = <BehaviourInsight>[];

    if (completions.isEmpty) {
      return [const BehaviourInsight(
        message: 'Start tracking activities to receive personalized insights.',
        category: 'general',
        confidence: 1.0,
      )];
    }

    insights.addAll(_analyzeDurationAccuracy(completions));
    insights.addAll(_analyzeTimingPatterns(completions));
    insights.addAll(_analyzeConsistency(completions));
    insights.addAll(_analyzeProcrastinationTrends(completions));
    insights.addAll(_analyzeProductivityTrends(completions));

    return insights;
  }

  List<BehaviourInsight> _analyzeDurationAccuracy(List<Completion> completions) {
    final insights = <BehaviourInsight>[];
    final withDuration = completions.where(
      (c) => c.actualDuration.inMinutes > 0 && c.plannedDuration.inMinutes > 0,
    ).toList();

    if (withDuration.isEmpty) return insights;

    double totalRatio = 0;
    for (final c in withDuration) {
      totalRatio += c.actualDuration.inMinutes / c.plannedDuration.inMinutes;
    }
    final avgRatio = totalRatio / withDuration.length;

    if (avgRatio > 1.3) {
      insights.add(const BehaviourInsight(
        message: 'You consistently underestimate task duration. Consider adding 25% buffer time.',
        category: 'duration',
        confidence: 0.85,
      ));
    } else if (avgRatio < 0.7) {
      insights.add(const BehaviourInsight(
        message: 'Tasks finish faster than planned. Your estimates are generous — good for buffer, but consider tightening.',
        category: 'duration',
        confidence: 0.8,
      ));
    } else {
      insights.add(const BehaviourInsight(
        message: 'Your time estimates are well-calibrated. Keep it up!',
        category: 'duration',
        confidence: 0.75,
      ));
    }

    return insights;
  }

  List<BehaviourInsight> _analyzeTimingPatterns(List<Completion> completions) {
    final insights = <BehaviourInsight>[];

    final hourCounts = <int, int>{};
    for (final c in completions) {
      final hour = c.completedAt.hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }

    if (hourCounts.isEmpty) return insights;

    final peakHour = hourCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
    final timeLabel = _formatHour(peakHour.key);

    if (peakHour.key >= 9 && peakHour.key <= 12) {
      insights.add(BehaviourInsight(
        message: 'Your most productive hours are $timeLabel. Schedule demanding tasks then.',
        category: 'timing',
        confidence: 0.7,
      ));
    } else if (peakHour.key >= 13 && peakHour.key <= 17) {
      insights.add(BehaviourInsight(
        message: 'You peak in the afternoon ($timeLabel). Morning routines may need adjustment.',
        category: 'timing',
        confidence: 0.7,
      ));
    } else if (peakHour.key >= 20 || peakHour.key <= 2) {
      insights.add(BehaviourInsight(
        message: 'Late-night productivity detected ($timeLabel). Consider whether this affects sleep quality.',
        category: 'timing',
        confidence: 0.65,
      ));
    } else {
      insights.add(BehaviourInsight(
        message: 'You focus best around $timeLabel. Unusual hours can work well — just keep them consistent.',
        category: 'timing',
        confidence: 0.6,
      ));
    }

    final lateCompletions = completions.where((c) => c.deadline != null && c.completedAt.isAfter(c.deadline!)).length;
    final lateRatio = lateCompletions / completions.length;

    if (lateRatio > 0.3) {
      insights.add(BehaviourInsight(
        message: 'You complete ${(lateRatio * 100).toInt()}% of tasks after deadline. Break tasks into smaller milestones.',
        category: 'deadline',
        confidence: 0.85,
      ));
    }

    return insights;
  }

  List<BehaviourInsight> _analyzeConsistency(List<Completion> completions) {
    final insights = <BehaviourInsight>[];
    if (completions.length < 7) return insights;

    final sorted = List<Completion>.from(completions)
      ..sort((a, b) => a.completedAt.compareTo(b.completedAt));

    final first = sorted.first.completedAt;
    final last = sorted.last.completedAt;
    final firstDay = DateTime(first.year, first.month, first.day);
    final lastDay = DateTime(last.year, last.month, last.day);
    final spanDays = lastDay.difference(firstDay).inDays;

    if (spanDays == 0) {
      insights.add(const BehaviourInsight(
        message: 'Your activity level varies significantly day-to-day. Try setting minimum daily targets.',
        category: 'consistency',
        confidence: 0.7,
      ));
      return insights;
    }

    final grid = List<int>.filled(spanDays + 1, 0);
    for (final c in completions) {
      final date = DateTime(c.completedAt.year, c.completedAt.month, c.completedAt.day);
      grid[date.difference(firstDay).inDays]++;
    }

    final mean = grid.reduce((a, b) => a + b) / grid.length;
    final variance = grid.map((c) => (c - mean) * (c - mean)).reduce((a, b) => a + b) / grid.length;
    final stdDev = sqrt(variance);

    if (stdDev < mean * 0.3) {
      insights.add(const BehaviourInsight(
        message: 'You maintain consistent daily habits. This is a strong predictor of long-term success.',
        category: 'consistency',
        confidence: 0.8,
      ));
    } else {
      insights.add(const BehaviourInsight(
        message: 'Your activity level varies significantly day-to-day. Try setting minimum daily targets.',
        category: 'consistency',
        confidence: 0.7,
      ));
    }

    return insights;
  }

  List<BehaviourInsight> _analyzeProcrastinationTrends(List<Completion> completions) {
    final insights = <BehaviourInsight>[];
    if (completions.length < 5) return insights;

    final sorted = List<Completion>.from(completions)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));

    final recent = sorted.take(5).map((c) => c.procrastinationScore).toList();
    final older = sorted.skip(5).take(5).map((c) => c.procrastinationScore).toList();

    if (older.isEmpty) return insights;

    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final olderAvg = older.reduce((a, b) => a + b) / older.length;
    final change = ((recentAvg - olderAvg) / (olderAvg + 0.01)) * 100;

    if (change > 20) {
      insights.add(BehaviourInsight(
        message: 'Procrastination increased ${change.toInt()}% recently. Review what changed in your routine.',
        category: 'procrastination',
        confidence: 0.75,
      ));
    } else if (change < -15) {
      insights.add(BehaviourInsight(
        message: 'Great improvement! Procrastination dropped ${(-change).toInt()}% compared to earlier.',
        category: 'procrastination',
        confidence: 0.8,
      ));
    }

    return insights;
  }

  List<BehaviourInsight> _analyzeProductivityTrends(List<Completion> completions) {
    final insights = <BehaviourInsight>[];
    if (completions.length < 10) return insights;

    final thisWeek = completions.where((c) =>
      c.completedAt.isAfter(DateTime.now().subtract(const Duration(days: 7)))).length;
    final lastWeek = completions.where((c) {
      final weekAgo = DateTime.now().subtract(const Duration(days: 14));
      final nowMinus7 = DateTime.now().subtract(const Duration(days: 7));
      return c.completedAt.isAfter(weekAgo) && c.completedAt.isBefore(nowMinus7);
    }).length;

    if (lastWeek > 0) {
      final change = ((thisWeek - lastWeek) / lastWeek) * 100;
      if (change > 10) {
        insights.add(BehaviourInsight(
          message: 'Productivity improved ${change.toInt()}% over last week. Keep the momentum!',
          category: 'productivity',
          confidence: 0.8,
        ));
      } else if (change < -10) {
        insights.add(BehaviourInsight(
          message: 'Productivity dropped ${(-change).toInt()}% this week. Consider adjusting your schedule.',
          category: 'productivity',
          confidence: 0.75,
        ));
      }
    }

    return insights;
  }

  String _formatHour(int hour) {
    if (hour == 0 || hour == 24) return 'midnight';
    if (hour == 12) return 'noon';
    if (hour < 12) return '${hour}am';
    return '${hour - 12}pm';
  }
}

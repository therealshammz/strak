import '../../../activities/domain/entities/completion.dart';

class ProcrastinationEngine {
  double calculateScore({
    DateTime? plannedStartTime,
    DateTime? actualStartTime,
    DateTime? deadline,
    DateTime? completedAt,
  }) {
    if (plannedStartTime != null && actualStartTime != null) {
      return _calculateDelayScore(plannedStartTime, actualStartTime);
    }
    if (deadline != null && actualStartTime != null) {
      return _calculateDeadlineScore(deadline, actualStartTime);
    }
    if (deadline != null && completedAt != null) {
      return _calculateDeadlineScore(deadline, completedAt);
    }
    return 0.0;
  }

  double _calculateDelayScore(DateTime plannedStart, DateTime actualStart) {
    if (actualStart.isBefore(plannedStart) || actualStart.isAtSameMomentAs(plannedStart)) {
      return 0.0;
    }

    final delay = actualStart.difference(plannedStart);
    final maxReasonableDelay = const Duration(hours: 24);

    final normalizedDelay = delay.inMinutes / maxReasonableDelay.inMinutes;
    final score = (normalizedDelay * 100).clamp(0.0, 100.0);
    return _applyWeighting(score);
  }

  double _calculateDeadlineScore(DateTime deadline, DateTime startTime) {
    if (startTime.isAfter(deadline)) {
      return 100.0;
    }

    // Time remaining before deadline when user started
    final timeBeforeDeadline = deadline.difference(startTime).inMinutes;
    if (timeBeforeDeadline <= 0) return 100.0;

    // Reference window: assume 8 hours (480 min) as the typical available window
    // The closer startTime is to deadline, the higher the procrastination
    const referenceWindow = 480; // 8 hours in minutes
    final ratio = 1.0 - (timeBeforeDeadline / referenceWindow);
    final score = (ratio * 100).clamp(0.0, 100.0);
    return _applyWeighting(score);
  }

  double _applyWeighting(double rawScore) {
    if (rawScore <= 20) return rawScore * 0.6;
    if (rawScore <= 50) return 20 + (rawScore - 20) * 0.8;
    return 44 + (rawScore - 50) * 1.12;
  }

  double aggregateScores(List<double> scores) {
    if (scores.isEmpty) return 0;
    final sum = scores.reduce((a, b) => a + b);
    return sum / scores.length;
  }

  Map<String, double> getCategoryScores(List<Completion> completions) {
    final Map<String, List<double>> byCategory = {};
    for (final c in completions) {
      byCategory.putIfAbsent(c.activityId, () => []).add(c.procrastinationScore);
    }
    final result = <String, double>{};
    for (final entry in byCategory.entries) {
      result[entry.key] = aggregateScores(entry.value);
    }
    return result;
  }

  String getScoreLabel(double score) {
    if (score <= 15) return 'Excellent';
    if (score <= 30) return 'Good';
    if (score <= 50) return 'Moderate';
    if (score <= 70) return 'High';
    return 'Critical';
  }
}

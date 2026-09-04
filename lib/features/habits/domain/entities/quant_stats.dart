import 'package:flutter/foundation.dart';
import 'habit.dart';

enum QuantRange { week, month, year }

typedef QuantTotals = ({
  double total,
  double average,
  double best,
  int loggedDays,
  int goalDays,
});

@immutable
class QuantStats {
  const QuantStats({
    required this.totals,
    required this.today,
    required this.week,
    required this.month,
    required this.buckets,
    required this.series,
  });

  final QuantTotals totals;
  final double today;
  final double week;
  final double month;
  final List<DateTime> buckets;
  final List<double> series;

  double get rangeTotal =>
      _roundAmount(series.fold(0, (sum, value) => sum + value));

  static List<DateTime> _bucketsFor(
    QuantRange range,
    DateTime today,
    int weekStart,
  ) {
    switch (range) {
      case QuantRange.week:
        final first = _startOfWeek(today, weekStart);
        return [for (var i = 0; i < 7; i++) first.add(Duration(days: i))];
      case QuantRange.month:
        final days = DateTime(today.year, today.month + 1, 0).day;
        return [
          for (var i = 1; i <= days; i++) DateTime(today.year, today.month, i),
        ];
      case QuantRange.year:
        return [for (var m = 1; m <= 12; m++) DateTime(today.year, m)];
    }
  }

  static int _bucketOf(
    QuantRange range,
    List<DateTime> buckets,
    DateTime day,
  ) {
    if (range == QuantRange.year) {
      return day.year == buckets.first.year ? day.month - 1 : -1;
    }
    final index = _epochDay(day) - _epochDay(buckets.first);
    return index >= 0 && index < buckets.length ? index : -1;
  }

  static bool _counts(Completion entry, DateTime day, DateTime today) =>
      entry.count > 0 && !day.isAfter(today);

  static QuantTotals totalsOf(Habit habit, DateTime now) {
    final today = now.atMidnight;
    var total = 0.0;
    var best = 0.0;
    var loggedDays = 0;
    var goalDays = 0;

    for (final entry in habit.completions.values) {
      final day = _parseDayKey(entry.date);
      if (day == null || !_counts(entry, day, today)) continue;
      total += entry.count;
      loggedDays++;
      if (entry.count >= habit.perDayTarget) goalDays++;
      if (entry.count > best) best = entry.count;
    }

    return (
      total: _roundAmount(total),
      average: loggedDays == 0 ? 0 : _roundAmount(total / loggedDays),
      best: _roundAmount(best),
      loggedDays: loggedDays,
      goalDays: goalDays,
    );
  }

  static QuantStats compute({
    required Habit habit,
    required QuantRange range,
    required DateTime now,
    required int weekStart,
  }) {
    final today = now.atMidnight;
    final weekFrom = _startOfWeek(today, weekStart);
    final buckets = _bucketsFor(range, today, weekStart);
    final series = List<double>.filled(buckets.length, 0);

    var todayAmount = 0.0;
    var week = 0.0;
    var month = 0.0;

    for (final entry in habit.completions.values) {
      final day = _parseDayKey(entry.date);
      if (day == null || !_counts(entry, day, today)) continue;

      if (day.year == today.year &&
          day.month == today.month &&
          day.day == today.day) {
        todayAmount += entry.count;
      }

      final offset = _epochDay(day) - _epochDay(weekFrom);
      if (offset >= 0 && offset < 7) week += entry.count;
      if (day.year == today.year && day.month == today.month) {
        month += entry.count;
      }

      final index = _bucketOf(range, buckets, day);
      if (index >= 0) series[index] += entry.count;
    }

    return QuantStats(
      totals: totalsOf(habit, now),
      today: _roundAmount(todayAmount),
      week: _roundAmount(week),
      month: _roundAmount(month),
      buckets: buckets,
      series: series,
    );
  }

  static double _roundAmount(double value) {
    if (value < 10) return (value * 10).round() / 10;
    if (value < 100) return value.round().toDouble();
    return value.round().toDouble();
  }

  static DateTime _startOfWeek(DateTime date, int weekStart) {
    final diff = date.weekday - weekStart;
    return date.subtract(Duration(days: diff < 0 ? diff + 7 : diff)).atMidnight;
  }

  static int _epochDay(DateTime date) {
    return date.difference(DateTime(1970, 1, 1)).inDays;
  }

  static DateTime? _parseDayKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }
}

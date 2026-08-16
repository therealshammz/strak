import 'dart:async';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/activity_repository.dart';
import '../../pomodoro/data/datasources/timer_session_repository.dart';
import '../../../core/providers.dart';

final categoryListProvider = FutureProvider<List<Category>>((ref) async {
  final repo = ref.watch(categoryRepositoryProvider);
  return repo.getAll();
});

final activityListProvider = FutureProvider<List<Activity>>((ref) async {
  final repo = ref.watch(activityRepositoryProvider);
  return repo.getAll(includeArchived: true);
});

final todayActivitiesProvider = FutureProvider<List<Activity>>((ref) async {
  final repo = ref.watch(activityRepositoryProvider);
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
  final all = await repo.getAll();
  return all.where((a) {
    if (a.isArchived) return false;
    if (a.plannedStartTime != null &&
        a.plannedStartTime!.isAfter(todayStart) &&
        a.plannedStartTime!.isBefore(todayEnd)) {
      return true;
    }
    if (a.deadline != null &&
        a.deadline!.isAfter(todayStart) &&
        a.deadline!.isBefore(todayEnd)) {
      return true;
    }
    if (a.recurrenceType == RecurrenceType.daily) return true;
    if (a.recurrenceType == RecurrenceType.weekly) {
      final startTime = a.plannedStartTime;
      if (startTime == null) return false;
      return startTime.weekday == now.weekday;
    }
    if (a.recurrenceType == RecurrenceType.specificDays) {
      return a.recurrenceDays.contains(now.weekday % 7);
    }
    return false;
  }).toList();
});

final overdueActivitiesProvider = FutureProvider<List<Activity>>((ref) async {
  final repo = ref.watch(activityRepositoryProvider);
  return repo.getOverdue();
});

final completionListProvider = FutureProvider<List<Completion>>((ref) async {
  final repo = ref.watch(completionRepositoryProvider);
  return repo.getAll();
});

final todayCompletionCountProvider = FutureProvider<int>((ref) async {
  final repo = ref.watch(completionRepositoryProvider);
  final today = await repo.getToday();
  return today.length;
});

final todayCompletionsMapProvider = FutureProvider<Map<String, Completion>>((ref) async {
  final repo = ref.watch(completionRepositoryProvider);
  final completions = await repo.getToday();
  return {for (final c in completions) c.activityId: c};
});

class TimerState {
  final String activityId;
  final String activityTitle;
  final Duration plannedDuration;
  final Duration remaining;
  final bool isRunning;
  final bool isBreak;
  final int sessionNumber;
  final DateTime? startTime;

  TimerState({
    required this.activityId,
    required this.activityTitle,
    required this.plannedDuration,
    required this.remaining,
    this.isRunning = false,
    this.isBreak = false,
    this.sessionNumber = 1,
    this.startTime,
  });

  TimerState copyWith({
    Duration? remaining,
    bool? isRunning,
    bool? isBreak,
    int? sessionNumber,
    DateTime? startTime,
  }) {
    return TimerState(
      activityId: activityId,
      activityTitle: activityTitle,
      plannedDuration: plannedDuration,
      remaining: remaining ?? this.remaining,
      isRunning: isRunning ?? this.isRunning,
      isBreak: isBreak ?? this.isBreak,
      sessionNumber: sessionNumber ?? this.sessionNumber,
      startTime: startTime ?? this.startTime,
    );
  }

  double get progress {
    if (plannedDuration.inSeconds == 0) return 0.0;
    return 1.0 - (remaining.inSeconds / plannedDuration.inSeconds);
  }
}

class TimerNotifier extends StateNotifier<TimerState?> {
  TimerNotifier(this._timerSessionRepo) : super(null);

  final TimerSessionRepository _timerSessionRepo;
  Timer? _timer;
  String? _currentSessionId;

  void start({
    required String activityId,
    required String activityTitle,
    required Duration plannedDuration,
  }) {
    _timer?.cancel();
    state = TimerState(
      activityId: activityId,
      activityTitle: activityTitle,
      plannedDuration: plannedDuration,
      remaining: plannedDuration,
      isRunning: true,
      startTime: DateTime.now(),
    );
    _persistStart();
    _startTicker();
  }

  void togglePause() {
    if (state == null) return;
    if (state!.isRunning) {
      _timer?.cancel();
      state = state!.copyWith(isRunning: false);
    } else {
      state = state!.copyWith(isRunning: true);
      _startTicker();
    }
  }

  void reset() {
    if (state == null) return;
    _timer?.cancel();
    _persistStop(completed: false);
    state = state!.copyWith(
      remaining: state!.plannedDuration,
      isRunning: false,
      isBreak: false,
      sessionNumber: 1,
    );
  }

  void stop() {
    _timer?.cancel();
    _persistStop(completed: false);
    _currentSessionId = null;
    state = null;
  }

  void _startTicker() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state == null || !state!.isRunning) {
        timer.cancel();
        return;
      }

      if (state!.remaining.inSeconds > 0) {
        state = state!.copyWith(
          remaining: state!.remaining - const Duration(seconds: 1),
        );
      } else {
        timer.cancel();
        _onSessionComplete();
      }
    });
  }

  void _onSessionComplete() {
    if (state == null) return;

    if (!state!.isBreak) {
      // Focus session completed — persist completion, then switch to break
      _persistStop(completed: true);
      state = state!.copyWith(isRunning: false, isBreak: true);
    } else {
      // Break completed — back to focus, start new persisted session
      state = state!.copyWith(
        isRunning: false,
        isBreak: false,
        remaining: state!.plannedDuration,
        sessionNumber: state!.sessionNumber + 1,
      );
      _persistStart();
    }
  }

  /// Persists a new timer session start to the database.
  /// Failures are swallowed so the in-memory timer still works offline.
  Future<void> _persistStart() async {
    if (state == null) return;
    try {
      final session = await _timerSessionRepo.startSession(
        state!.activityId,
        state!.plannedDuration,
      );
      _currentSessionId = session.id;
    } catch (e) {
      debugPrint('Timer persist failed (start): $e');
    }
  }

  /// Persists session completion or early stop.
  /// Captures elapsed duration before any state mutation.
  Future<void> _persistStop({required bool completed}) async {
    final sessionId = _currentSessionId;
    final currentState = state;
    if (sessionId == null || currentState == null) return;

    final actualDuration = currentState.plannedDuration - currentState.remaining;
    try {
      if (completed) {
        await _timerSessionRepo.completeSession(sessionId, actualDuration);
      } else {
        await _timerSessionRepo.stopSession(sessionId, actualDuration);
      }
    } catch (e) {
      debugPrint('Timer persist failed (stop): $e');
    }
    _currentSessionId = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final activeTimerProvider = StateNotifierProvider<TimerNotifier, TimerState?>((ref) {
  return TimerNotifier(ref.watch(timerSessionRepositoryProvider));
});

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<Activity>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.isEmpty) return [];
  final repo = ref.watch(activityRepositoryProvider);
  return repo.search(query);
});

final filteredActivitiesProvider = Provider<List<Activity>>((ref) {
  final activities = ref.watch(activityListProvider);
  return activities.whenOrNull(data: (list) => list) ?? [];
});

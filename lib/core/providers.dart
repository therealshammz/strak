import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/database/database_service.dart';
import '../features/activities/data/repositories/activity_repository.dart';
import '../features/activities/data/repositories/category_repository.dart';
import '../features/activities/data/repositories/subtask_repository.dart';
import '../features/activities/data/repositories/completion_repository.dart';
import '../features/pomodoro/data/datasources/timer_session_repository.dart';
import '../features/habits/data/repositories/habit_repository.dart';
import '../features/habits/data/repositories/habit_note_repository.dart';
import '../features/focus/data/repositories/focus_session_repository.dart';
import '../features/export/providers/export_service.dart';
import '../features/export/providers/backup_service.dart';
import '../features/procrastination/domain/entities/procrastination_engine.dart';
import '../features/procrastination/domain/entities/behaviour_engine.dart';
import '../features/analytics/domain/entities/analytics_service.dart';
import '../features/settings/providers/settings_repository.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return databaseServiceInstance;
});

final databaseServiceInstance = DatabaseService();

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(databaseServiceProvider));
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(ref.watch(databaseServiceProvider));
});

final subtaskRepositoryProvider = Provider<SubtaskRepository>((ref) {
  return SubtaskRepository(ref.watch(databaseServiceProvider));
});

final completionRepositoryProvider = Provider<CompletionRepository>((ref) {
  return CompletionRepository(ref.watch(databaseServiceProvider));
});

final timerSessionRepositoryProvider = Provider<TimerSessionRepository>((ref) {
  return TimerSessionRepository(ref.watch(databaseServiceProvider));
});

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(ref.watch(databaseServiceProvider));
});

final habitNoteRepositoryProvider = Provider<HabitNoteRepository>((ref) {
  return HabitNoteRepository(ref.watch(databaseServiceProvider));
});

final focusSessionRepositoryProvider = Provider<FocusSessionRepository>((ref) {
  return FocusSessionRepository(ref.watch(databaseServiceProvider));
});

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService(ref.watch(databaseServiceProvider));
});

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(exportServiceProvider));
});

final procrastinationEngineProvider = Provider<ProcrastinationEngine>((ref) {
  return ProcrastinationEngine();
});

final behaviourEngineProvider = Provider<BehaviourEngine>((ref) {
  return BehaviourEngine();
});

final settingsRepositoryProvider = ChangeNotifierProvider<SettingsRepository>((
  ref,
) {
  throw UnimplementedError();
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService();
});

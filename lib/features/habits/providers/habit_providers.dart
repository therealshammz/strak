import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/habit.dart';
import '../domain/entities/habit_note.dart';
import '../../../core/providers.dart';

final habitListProvider = FutureProvider<List<Habit>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getAll();
});

final habitDetailProvider = FutureProvider.family<Habit?, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getById(habitId);
});

final habitNotesProvider = FutureProvider.family<List<HabitNote>, String>((ref, habitId) async {
  final repo = ref.watch(habitNoteRepositoryProvider);
  return repo.getByHabit(habitId);
});

final habitStreakProvider = Provider.family<int, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.currentStreak ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

final habitLongestStreakProvider = Provider.family<int, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.longestStreak ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

final habitTotalCompletionsProvider = Provider.family<int, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.totalCompletions ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

final habitMoneySavedProvider = Provider.family<double, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.moneySaved ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

final habitCleanDaysProvider = Provider.family<int, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.cleanDays ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

final habitConsistencyProvider = Provider.family<int, String>((ref, habitId) {
  final asyncHabit = ref.watch(habitDetailProvider(habitId));
  return asyncHabit.when(
    data: (habit) => habit?.consistency ?? 0,
    loading: () => 0,
    error: (_, _) => 0,
  );
});

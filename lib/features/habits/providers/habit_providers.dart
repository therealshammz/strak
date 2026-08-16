import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/habit.dart';
import '../../../core/providers.dart';

final habitListProvider = FutureProvider<List<Habit>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getAll();
});

final habitCheckinsProvider =
    FutureProvider.family<List<HabitCheckin>, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getCheckins(habitId);
});

final habitTodayCheckinProvider =
    FutureProvider.family<HabitCheckin?, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getTodayCheckin(habitId);
});

final habitStreakProvider =
    FutureProvider.family<int, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getCurrentStreak(habitId);
});

final habitLongestStreakProvider =
    FutureProvider.family<int, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getLongestStreak(habitId);
});

final habitRelapseCountProvider =
    FutureProvider.family<int, String>((ref, habitId) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getRelapseCount(habitId);
});

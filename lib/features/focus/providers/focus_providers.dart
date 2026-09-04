import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/focus_session.dart';
import '../../../core/providers.dart';

final focusSessionsProvider = FutureProvider<List<FocusSession>>((ref) async {
  final repo = ref.watch(focusSessionRepositoryProvider);
  return repo.getAll();
});

final focusSessionsByHabitProvider = FutureProvider.family<List<FocusSession>, String>((ref, habitId) async {
  final repo = ref.watch(focusSessionRepositoryProvider);
  return repo.getByHabit(habitId);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../groups/group_provider.dart';
import 'schedule_repository.dart';
import 'session_model.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  return ScheduleRepository();
});

final sessionsStreamProvider = StreamProvider<List<SessionModel>>((ref) {
  return ref.watch(scheduleRepositoryProvider).sessionsStream();
});

// Sessions grouped by date (day only, time zeroed) for calendar markers
final sessionsByDateProvider = Provider<Map<DateTime, List<SessionModel>>>((ref) {
  final sessions = ref.watch(sessionsStreamProvider).valueOrNull ?? [];
  final map = <DateTime, List<SessionModel>>{};
  for (final s in sessions) {
    final day = DateTime(s.date.year, s.date.month, s.date.day);
    map.putIfAbsent(day, () => []).add(s);
  }
  return map;
});

// Sessions filtered theo group user đã chọn
final filteredSessionsProvider = Provider<List<SessionModel>>((ref) {
  final all = ref.watch(sessionsStreamProvider).valueOrNull ?? [];
  final selectedIds = ref.watch(selectedGroupIdsProvider);
  if (selectedIds.isEmpty) return all;
  return all.where((s) {
    if (s.groupIds.contains('all')) return true;
    return s.groupIds.any((id) => selectedIds.contains(id));
  }).toList();
});

// Filtered sessions grouped by date for calendar markers
final filteredSessionsByDateProvider =
    Provider<Map<DateTime, List<SessionModel>>>((ref) {
  final sessions = ref.watch(filteredSessionsProvider);
  final map = <DateTime, List<SessionModel>>{};
  for (final s in sessions) {
    final day = DateTime(s.date.year, s.date.month, s.date.day);
    map.putIfAbsent(day, () => []).add(s);
  }
  return map;
});

// Currently selected day on calendar
final selectedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());

// Sessions for the selected day (filtered)
final selectedDaySessionsProvider = Provider<List<SessionModel>>((ref) {
  final selected = ref.watch(selectedDayProvider);
  final byDate = ref.watch(filteredSessionsByDateProvider);
  final key = DateTime(selected.year, selected.month, selected.day);
  return byDate[key] ?? [];
});

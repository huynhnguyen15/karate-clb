import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../clubs/club_provider.dart';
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

// Sessions filtered theo role và group user đã chọn
final filteredSessionsProvider = Provider<List<SessionModel>>((ref) {
  final all = ref.watch(sessionsStreamProvider).valueOrNull ?? [];
  final selectedIds = ref.watch(selectedGroupIdsProvider);
  final isMember = ref.watch(isMemberProvider);
  final membership = ref.watch(effectiveClubMembershipProvider);
  final userRegionId = ref.watch(currentUserRegionIdProvider);
  final userGroupIds = ref.watch(currentUserGroupIdsProvider);

  List<SessionModel> visible;

  if (isMember && membership.isActive) {
    visible = all.where((s) {
      // Public session of clubs in the same region
      final isPublicInRegion = s.groupIds.contains('all') &&
          (s.regionId == null || s.regionId == userRegionId);
      // Private session for a group the member belongs to
      final isForMyGroup = s.groupIds.any((id) => userGroupIds.contains(id));
      return isPublicInRegion || isForMyGroup;
    }).toList();
  } else {
    visible = all;
  }

  // Apply user's manual group filter on top
  if (selectedIds.isEmpty) return visible;
  return visible.where((s) {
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

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../clubs/club_provider.dart';
import '../groups/group_provider.dart';
import 'announcement_model.dart';
import 'announcement_repository.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  return AnnouncementRepository();
});

final announcementsStreamProvider =
    StreamProvider<List<AnnouncementModel>>((ref) {
  return ref.watch(announcementRepositoryProvider).announcementsStream();
});

// Role-aware announcement filter
final filteredAnnouncementsProvider =
    Provider<List<AnnouncementModel>>((ref) {
  final all = ref.watch(announcementsStreamProvider).valueOrNull ?? [];
  final selectedIds = ref.watch(selectedGroupIdsProvider);
  final isMember = ref.watch(isMemberProvider);
  final isCoach = ref.watch(isCoachProvider);
  final isGuest = ref.watch(isGuestProvider);
  final membership = ref.watch(effectiveClubMembershipProvider);
  final userClubId = ref.watch(currentUserClubIdProvider);
  final userGroupIds = ref.watch(currentUserGroupIdsProvider);

  List<AnnouncementModel> visible;

  if (isMember && membership.isActive) {
    visible = all.where((a) {
      // Public announcement from member's club
      final isClubPublic = a.isForAll &&
          (a.clubId == null || a.clubId == userClubId);
      // Announcement targeting a group the member belongs to
      final isForMyGroup = a.groupIds.any((id) => userGroupIds.contains(id));
      return isClubPublic || isForMyGroup;
    }).toList();
  } else if (isCoach) {
    // Coach sees their club's announcements
    visible = all
        .where((a) => a.clubId == null || a.clubId == userClubId)
        .toList();
  } else if (isGuest || isMember) {
    // Khách và thành viên chưa vào CLB chỉ xem thông báo gửi cho tất cả.
    visible = all.where((a) => a.isForAll).toList();
  } else {
    visible = all;
  }

  // Apply manual group filter on top (empty = no filter, show all visible)
  if (selectedIds.isEmpty) return visible;
  return visible.where((a) {
    if (a.isForAll) return true;
    return a.groupIds.any((id) => selectedIds.contains(id));
  }).toList();
});

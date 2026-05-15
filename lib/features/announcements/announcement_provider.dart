import 'package:flutter_riverpod/flutter_riverpod.dart';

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

// Chỉ hiện thông báo liên quan đến group user đã chọn (hoặc 'all')
final filteredAnnouncementsProvider =
    Provider<List<AnnouncementModel>>((ref) {
  final all = ref.watch(announcementsStreamProvider).valueOrNull ?? [];
  final selectedIds = ref.watch(selectedGroupIdsProvider);
  if (selectedIds.isEmpty) {
    return all.where((a) => a.isForAll).toList();
  }
  return all.where((a) {
    if (a.isForAll) return true;
    return a.groupIds.any((id) => selectedIds.contains(id));
  }).toList();
});

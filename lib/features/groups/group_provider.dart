import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_provider.dart';
import 'group_model.dart';
import 'group_repository.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepository();
});

final groupsStreamProvider = StreamProvider<List<GroupModel>>((ref) {
  return ref.watch(groupRepositoryProvider).groupsStream();
});

// Group IDs that the current user (member/coach) belongs to
final currentUserGroupIdsProvider = Provider<Set<String>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return {};
  final groups = ref.watch(groupsStreamProvider).valueOrNull ?? [];
  return groups
      .where((g) => g.memberIds.contains(user.uid))
      .map((g) => g.id)
      .toSet();
});

// IDs các group user đã chọn, lưu local
const _kPrefKey = 'selected_group_ids';

final selectedGroupIdsProvider =
    StateNotifierProvider<SelectedGroupIdsNotifier, Set<String>>((ref) {
  return SelectedGroupIdsNotifier();
});

class SelectedGroupIdsNotifier extends StateNotifier<Set<String>> {
  SelectedGroupIdsNotifier() : super({}) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_kPrefKey) ?? [];
    state = ids.toSet();
  }

  Future<void> toggle(String groupId) async {
    final next = Set<String>.from(state);
    if (next.contains(groupId)) {
      next.remove(groupId);
    } else {
      next.add(groupId);
    }
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kPrefKey, next.toList());
  }

  Future<void> setAll(Set<String> ids) async {
    state = ids;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kPrefKey, ids.toList());
  }
}

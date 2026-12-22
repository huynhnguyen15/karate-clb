import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/club_member_model.dart';
import '../clubs/club_provider.dart';
import '../clubs/coach_access.dart';
import '../groups/group_model.dart';
import '../groups/group_provider.dart';

const _kPresetColors = [
  Color(0xFFE53935), Color(0xFFFF6D00), Color(0xFFFFD600),
  Color(0xFF43A047), Color(0xFF00ACC1), Color(0xFF1E88E5),
  Color(0xFF5E35B1), Color(0xFFD81B60), Color(0xFF6D4C41), Color(0xFF546E7A),
];

class CoachGroupScreen extends ConsumerWidget {
  const CoachGroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = ref.watch(currentUserClubIdProvider);
    final groupsAsync = ref.watch(groupsStreamProvider);

    final groups = groupsAsync.valueOrNull
            ?.where((g) => g.clubId == clubId)
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(title: const Text('Nhóm của câu lạc bộ')),
      body: groupsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StreamErrorView(error: e),
        data: (_) => groups.isEmpty
            ? const Center(child: Text('Chưa có nhóm nào'))
            : ListView.builder(
                itemCount: groups.length,
                itemBuilder: (context, i) {
                  final group = groups[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: group.color,
                      child: Text(group.name[0].toUpperCase(),
                          style: TextStyle(
                              color: group.textColor,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text(group.name),
                    subtitle: Text('${group.memberIds.length} thành viên',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.people_outline),
                          tooltip: 'Quản lý thành viên',
                          onPressed: () => _showMembersSheet(
                              context, group.id, group.name, group.color),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showForm(context, ref, group, clubId),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () =>
                              _confirmDelete(context, ref, group),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, ref, null, clubId),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref, GroupModel? group,
      String? clubId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _CoachGroupFormSheet(group: group, clubId: clubId),
    );
  }

  void _showMembersSheet(
      BuildContext context, String groupId, String groupName, Color groupColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _CoachGroupMembersSheet(
        groupId: groupId,
        groupName: groupName,
        groupColor: groupColor,
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, GroupModel group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa nhóm?'),
        content: Text('Xóa nhóm "${group.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red[400]),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true) {
      final allowed = coachCanManageClubId(
        isAdmin: ref.read(isAdminProvider),
        isCoach: ref.read(isCoachProvider),
        selectedClubId: ref.read(currentUserClubIdProvider),
        resourceClubId: group.clubId,
      );
      if (!allowed) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không có quyền xoá nhóm của CLB khác')),
          );
        }
        return;
      }
      await ref.read(groupRepositoryProvider).deleteGroup(group.id);
    }
  }
}

class _CoachGroupFormSheet extends ConsumerStatefulWidget {
  final GroupModel? group;
  final String? clubId;
  const _CoachGroupFormSheet({this.group, this.clubId});

  @override
  ConsumerState<_CoachGroupFormSheet> createState() =>
      _CoachGroupFormSheetState();
}

class _CoachGroupFormSheetState extends ConsumerState<_CoachGroupFormSheet> {
  late TextEditingController _nameCtrl;
  Color _selectedColor = _kPresetColors[0];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.group?.name ?? '');
    if (widget.group != null) _selectedColor = widget.group!.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    final repo = ref.read(groupRepositoryProvider);
    try {
      if (widget.group != null) {
        final allowed = coachCanManageClubId(
          isAdmin: ref.read(isAdminProvider),
          isCoach: ref.read(isCoachProvider),
          selectedClubId: ref.read(currentUserClubIdProvider),
          resourceClubId: widget.group!.clubId,
        );
        if (!allowed) {
          throw StateError('Không có quyền sửa nhóm của CLB khác');
        }
        await repo.updateGroup(GroupModel(
          id: widget.group!.id,
          name: _nameCtrl.text.trim(),
          colorValue: _selectedColor.toARGB32(),
          createdAt: widget.group!.createdAt,
          memberIds: widget.group!.memberIds,
          clubId: widget.clubId,
        ));
      } else {
        await repo.addGroup(GroupModel(
          id: '',
          name: _nameCtrl.text.trim(),
          colorValue: _selectedColor.toARGB32(),
          createdAt: DateTime.now(),
          clubId: widget.clubId,
        ));
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.group != null ? 'Sửa nhóm' : 'Thêm nhóm',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Tên nhóm *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.group),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kPresetColors.map((color) {
              final isSelected = _selectedColor.toARGB32() == color.toARGB32();
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = color),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: Colors.black, width: 3)
                        : null,
                  ),
                  child: isSelected
                      ? Icon(Icons.check,
                          size: 18,
                          color: color.computeLuminance() > 0.4
                              ? Colors.black
                              : Colors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Text(widget.group != null ? 'Cập nhật' : 'Thêm nhóm'),
          ),
        ],
      ),
    );
  }
}

class _CoachGroupMembersSheet extends ConsumerWidget {
  final String groupId;
  final String groupName;
  final Color groupColor;

  const _CoachGroupMembersSheet({
    required this.groupId,
    required this.groupName,
    required this.groupColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = ref.watch(currentUserClubIdProvider) ?? '';
    final groupsAsync = ref.watch(groupsStreamProvider);
    final membersAsync = clubId.isEmpty
        ? const AsyncValue<List<ClubMemberModel>>.data([])
        : ref.watch(clubMembersStreamProvider(clubId));

    final group =
        groupsAsync.valueOrNull?.where((g) => g.id == groupId).firstOrNull;
    final memberIds = group?.memberIds ?? [];

    final clubMembers = membersAsync.valueOrNull ?? [];

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: groupColor,
                  child: Text(groupName[0].toUpperCase(),
                      style: TextStyle(
                        color: groupColor.computeLuminance() > 0.4
                            ? Colors.black87
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                      )),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(groupName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      Text('${memberIds.length} thành viên',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: membersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => StreamErrorView(error: e),
              data: (_) => clubMembers.isEmpty
                    ? Center(
                        child: Text('Câu lạc bộ chưa có thành viên nào',
                            style:
                                TextStyle(color: Colors.grey.shade500)),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: clubMembers.length,
                        itemBuilder: (context, i) {
                          final m = clubMembers[i];
                          final inGroup = memberIds.contains(m.userId);
                          return CheckboxListTile(
                            value: inGroup,
                            onChanged: (_) async {
                              final repo = ref.read(groupRepositoryProvider);
                              if (inGroup) {
                                await repo.removeMemberFromGroup(
                                    groupId, m.userId);
                              } else {
                                await repo.addMemberToGroup(
                                    groupId, m.userId);
                              }
                            },
                            secondary: CircleAvatar(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              radius: 18,
                              child: Text(
                                m.memberName.isNotEmpty
                                    ? m.memberName[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(m.memberName),
                            subtitle: Text(m.memberEmail,
                                style: const TextStyle(fontSize: 12)),
                          );
                        },
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

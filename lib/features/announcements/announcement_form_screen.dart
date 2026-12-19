import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/coach_access.dart';
import '../groups/group_provider.dart';
import 'announcement_model.dart';
import 'announcement_provider.dart';

class AnnouncementFormScreen extends ConsumerStatefulWidget {
  final AnnouncementModel? announcement;
  const AnnouncementFormScreen({super.key, this.announcement});

  @override
  ConsumerState<AnnouncementFormScreen> createState() =>
      _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState
    extends ConsumerState<AnnouncementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _bodyCtrl;
  bool _sendToAll = true;
  Set<String> _selectedGroupIds = {};
  bool _isLoading = false;

  bool get _isEditing => widget.announcement != null;

  @override
  void initState() {
    super.initState();
    final a = widget.announcement;
    _titleCtrl = TextEditingController(text: a?.title ?? '');
    _bodyCtrl = TextEditingController(text: a?.body ?? '');
    if (a != null) {
      _sendToAll = a.isForAll;
      _selectedGroupIds = a.groupIds.toSet()..remove('all');
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final groupIds =
        _sendToAll ? ['all'] : _selectedGroupIds.toList();

    final coachClubId = ref.read(currentUserClubIdProvider);
    final repo = ref.read(announcementRepositoryProvider);
    if (ref.read(isCoachProvider) &&
        _isEditing &&
        widget.announcement!.clubId != null &&
        !coachCanManageClubId(
          isAdmin: ref.read(isAdminProvider),
          isCoach: true,
          selectedClubId: coachClubId,
          resourceClubId: widget.announcement!.clubId,
        )) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không có quyền sửa thông báo của CLB khác')),
        );
        setState(() => _isLoading = false);
      }
      return;
    }
    try {
      if (_isEditing) {
        await repo.updateAnnouncement(AnnouncementModel(
          id: widget.announcement!.id,
          title: _titleCtrl.text.trim(),
          body: _bodyCtrl.text.trim(),
          groupIds: groupIds,
          clubId: coachClubId ?? widget.announcement!.clubId,
          createdAt: widget.announcement!.createdAt,
        ));
      } else {
        await repo.addAnnouncement(AnnouncementModel(
          id: '',
          title: _titleCtrl.text.trim(),
          body: _bodyCtrl.text.trim(),
          groupIds: groupIds,
          clubId: coachClubId,
          createdAt: DateTime.now(),
        ));
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsStreamProvider);
    final isCoach = ref.watch(isCoachProvider);
    final coachClubId = ref.watch(currentUserClubIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa thông báo' : 'Thêm thông báo'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tiêu đề' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bodyCtrl,
              decoration: const InputDecoration(
                labelText: 'Nội dung *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.message),
              ),
              maxLines: 4,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập nội dung' : null,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Gửi đến tất cả'),
              subtitle: const Text('Tắt để chọn nhóm cụ thể'),
              value: _sendToAll,
              onChanged: (v) => setState(() => _sendToAll = v),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            if (!_sendToAll) ...[
              const SizedBox(height: 12),
              groupsAsync.when(
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => StreamErrorView(error: e),
                data: (groups) {
                  final visibleGroups = isCoach
                      ? groups.where((g) => g.clubId == coachClubId).toList()
                      : groups;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Chọn nhóm:',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 8),
                      ...visibleGroups.map((g) => CheckboxListTile(
                            dense: true,
                            secondary: CircleAvatar(
                              radius: 14,
                              backgroundColor: g.color,
                              child: Text(g.name[0].toUpperCase(),
                                  style: TextStyle(
                                      color: g.textColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                            ),
                            title: Text(g.name),
                            value: _selectedGroupIds.contains(g.id),
                            onChanged: (_) => setState(() {
                              if (_selectedGroupIds.contains(g.id)) {
                                _selectedGroupIds.remove(g.id);
                              } else {
                                _selectedGroupIds.add(g.id);
                              }
                            }),
                          )),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(_isEditing ? 'Cập nhật' : 'Gửi thông báo'),
            ),
          ],
        ),
      ),
    );
  }
}

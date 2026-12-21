import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/profile_edit.dart';
import '../../shared/widgets/stream_error_view.dart';
import '../auth/account_profile_validators.dart';
import '../auth/auth_provider.dart';
import 'chiho_constants.dart';
import 'club_colors.dart';
import 'club_member_model.dart';
import 'club_model.dart';
import 'club_provider.dart';
import 'club_repository.dart';
import 'coach_invite_model.dart';

const kLegacyCoachVerifyNote =
    'HLV cần đăng nhập bằng Google hoặc xác minh email để giữ quyền';

const kCoachVerifiedLoginNote =
    'HLV cần đăng nhập bằng email đã xác minh (Google hoặc email đã xác minh) để có quyền HLV.';

enum _AddCoachMethod { fromMembers, email }

/// Thành viên ACTIVE của CLB, chưa là HLV, khớp tìm theo tên/email.
List<ClubMemberModel> filterCoachMemberCandidates({
  required Iterable<ClubMemberModel> members,
  required String clubId,
  required Iterable<String> coachEmails,
  String query = '',
}) {
  final existing = coachEmails
      .map(normalizeCoachEmail)
      .where((email) => email.isNotEmpty)
      .toSet();
  final q = query.trim().toLowerCase();
  final result = <ClubMemberModel>[];
  for (final member in members) {
    if (member.clubId != clubId) continue;
    if (member.status != 'active') continue;
    final email = normalizeCoachEmail(member.memberEmail);
    if (email.isEmpty || existing.contains(email)) continue;
    if (q.isNotEmpty) {
      final name = member.memberName.toLowerCase();
      final rawEmail = member.memberEmail.toLowerCase();
      if (!name.contains(q) && !email.contains(q) && !rawEmail.contains(q)) {
        continue;
      }
    }
    result.add(member);
  }
  result.sort(
    (a, b) => a.memberName.toLowerCase().compareTo(b.memberName.toLowerCase()),
  );
  return result;
}

class AdminClubDetailScreen extends ConsumerWidget {
  final String clubId;
  const AdminClubDetailScreen({super.key, required this.clubId});

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/admin/clubs');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubByIdProvider(clubId));
    final members = ref.watch(allClubMembersStreamProvider).valueOrNull ?? [];
    final invites =
        ref.watch(clubCoachInvitesProvider(clubId)).valueOrNull ?? [];
    final memberCount =
        members.where((m) => m.clubId == clubId).length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            clubAsync.when(
              loading: () => AppPageHeader(
                title: 'Câu lạc bộ',
                closeTooltip: 'Đóng',
                onClose: () => _close(context),
              ),
              error: (e, _) => AppPageHeader(
                title: 'Câu lạc bộ',
                closeTooltip: 'Đóng',
                onClose: () => _close(context),
              ),
              data: (club) => AppPageHeader(
                title: club?.name ?? 'Câu lạc bộ',
                closeTooltip: 'Đóng',
                onClose: () => _close(context),
              ),
            ),
            Expanded(
              child: clubAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => StreamErrorView(error: e),
                data: (club) {
                  if (club == null) {
                    return const Center(child: Text('Không tìm thấy câu lạc bộ'));
                  }
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      ProfileInfoField(
                        label: 'Tên câu lạc bộ',
                        value: club.name,
                        actionLabel: 'Đổi',
                        actionSemantics: 'Đổi tên câu lạc bộ',
                        onAction: () => _editName(context, ref, club),
                      ),
                      ProfileInfoField(
                        label: 'Khu vực',
                        value: club.regionName,
                        actionLabel: 'Đổi',
                        actionSemantics: 'Đổi khu vực',
                        onAction: () => _editRegion(context, ref, club),
                      ),
                      _ClubColorField(
                        color: club.color,
                        onEdit: () => _editColor(context, ref, club),
                      ),
                      Container(
                        width: double.infinity,
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Text(
                          'Huấn luyện viên (${club.coachCount})',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      if (club.coaches.isEmpty)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 8, 16, 8),
                          child: Text('Chưa có HLV'),
                        ),
                      for (final coach in club.coaches)
                        _CoachInfoRow(
                          coach: coach,
                          onEdit: () =>
                              _editCoach(context, ref, club, coach),
                        ),
                      if (invites.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                          child: Text(
                            'Đang chờ xác nhận',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        for (final invite in invites)
                          _PendingInviteRow(
                            invite: invite,
                            onResend: () =>
                                _resendInvite(context, ref, invite),
                            onCancel: () =>
                                _cancelInvite(context, ref, invite),
                          ),
                      ],
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () => _addCoach(context, ref, club),
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: const Text('Thêm huấn luyện viên'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: TextButton(
                          onPressed: () => _confirmDelete(
                            context,
                            ref,
                            club,
                            memberCount,
                          ),
                          child: Text(
                            'Xoá câu lạc bộ',
                            style: TextStyle(color: Colors.red[400]),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
  ) async {
    await showProfileEditSheet(
      context: context,
      title: 'Đổi tên câu lạc bộ',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _ClubNameEditor(
          formKey: formKey,
          initial: club.name,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (name) => saveProfileSheet(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            errorMapper: _clubError,
            action: () => ref.read(clubRepositoryProvider).updateClubInfo(
                  clubId: club.id,
                  name: name,
                  regionId: club.regionId,
                  regionName: club.regionName,
                ),
          ),
        );
      },
    );
  }

  Future<void> _editRegion(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
  ) async {
    await showProfileEditSheet(
      context: context,
      title: 'Đổi khu vực',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _ClubRegionEditor(
          formKey: formKey,
          initialRegionId: club.regionId,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (chiho) => saveProfileSheet(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            errorMapper: _clubError,
            action: () => ref.read(clubRepositoryProvider).updateClubInfo(
                  clubId: club.id,
                  name: club.name,
                  regionId: chiho['id']!,
                  regionName: chiho['name']!,
                ),
          ),
        );
      },
    );
  }

  Future<void> _editColor(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
  ) async {
    await showProfileEditSheet(
      context: context,
      title: 'Đổi màu CLB',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _ClubColorEditor(
          formKey: formKey,
          initial: club.color,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (color) => saveProfileSheet(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            errorMapper: _clubError,
            action: () => ref.read(clubRepositoryProvider).updateClubColor(
                  clubId: club.id,
                  colorValue: color.toARGB32(),
                ),
          ),
        );
      },
    );
  }

  Future<void> _addCoach(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
  ) async {
    final method = await showModalBottomSheet<_AddCoachMethod>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Thêm huấn luyện viên',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    _AddCoachMethod.fromMembers,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Chọn từ thành viên CLB'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(sheetContext, _AddCoachMethod.email),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Nhập email'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted || method == null) return;
    if (method == _AddCoachMethod.email) {
      await _addCoachByEmail(context, ref, club);
      return;
    }
    await _addCoachFromMembers(context, club);
  }

  Future<void> _addCoachByEmail(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
  ) async {
    await showProfileEditSheet(
      context: context,
      title: 'Mời huấn luyện viên',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _CoachEditor(
          formKey: formKey,
          saving: saving,
          error: error,
          showLegacyNote: club.usesLegacyCoachFields,
          inviteMode: true,
          onClearError: () => setError(null),
          onSave: (name, email) => saveProfileSheet(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            errorMapper: _clubError,
            successMessage: 'Đã gửi lời mời tới ${normalizeCoachEmail(email)}',
            action: () => ref.read(coachInviteRepositoryProvider).createInvite(
                  clubId: club.id,
                  name: name,
                  email: email,
                  invitedBy: ref.read(currentUidProvider) ?? '',
                ),
          ),
        );
      },
    );
  }

  Future<void> _resendInvite(
    BuildContext context,
    WidgetRef ref,
    CoachInviteModel invite,
  ) async {
    try {
      await ref.read(coachInviteRepositoryProvider).resendInviteEmail(
            clubId: invite.clubId,
            email: invite.email,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã gửi lại email tới ${invite.email}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_clubError(e))),
        );
      }
    }
  }

  Future<void> _cancelInvite(
    BuildContext context,
    WidgetRef ref,
    CoachInviteModel invite,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Huỷ lời mời?'),
        content: Text(
          'Huỷ lời mời HLV gửi tới ${invite.email}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Không'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red[400]),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Huỷ lời mời'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(coachInviteRepositoryProvider).cancelInvite(
            clubId: invite.clubId,
            email: invite.email,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã huỷ lời mời')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_clubError(e))),
        );
      }
    }
  }

  Future<void> _addCoachFromMembers(
    BuildContext context,
    ClubModel club,
  ) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return _CoachMemberPickerSheet(club: club);
      },
    );
    if (added == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu')),
      );
    }
  }

  Future<void> _editCoach(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
    ClubCoach coach,
  ) async {
    await showProfileEditSheet(
      context: context,
      title: 'Đổi huấn luyện viên',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _CoachEditor(
          formKey: formKey,
          initialName: coach.name,
          initialEmail: coach.email,
          saving: saving,
          error: error,
          showLegacyNote: club.usesLegacyCoachFields,
          canRemove: true,
          onClearError: () => setError(null),
          onSave: (name, email) async {
            final nextEmail = normalizeCoachEmail(email);
            if (nextEmail != coach.email) {
              final confirmed = await showDialog<bool>(
                context: sheetContext,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Đổi email HLV?'),
                  content: Text(
                    '${coach.email} sẽ mất quyền HLV của CLB này, $nextEmail sẽ có quyền',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Huỷ'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Đổi'),
                    ),
                  ],
                ),
              );
              if (confirmed != true) return;
            }
            if (!sheetContext.mounted) return;
            await saveProfileSheet(
              context: context,
              sheetContext: sheetContext,
              setSaving: setSaving,
              setError: setError,
              errorMapper: _clubError,
              action: () => ref.read(clubRepositoryProvider).updateCoach(
                    clubId: club.id,
                    currentEmail: coach.email,
                    name: name,
                    email: email,
                  ),
            );
          },
          onRemove: () async {
            final confirmed = await showDialog<bool>(
              context: sheetContext,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Gỡ khỏi câu lạc bộ?'),
                content: Text(
                  'Gỡ ${coach.name.isEmpty ? coach.email : coach.name} khỏi câu lạc bộ?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Huỷ'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.red[400]),
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Gỡ'),
                  ),
                ],
              ),
            );
            if (confirmed != true || !sheetContext.mounted) return;
            await saveProfileSheet(
              context: context,
              sheetContext: sheetContext,
              setSaving: setSaving,
              setError: setError,
              errorMapper: _clubError,
              successMessage: 'Đã gỡ huấn luyện viên',
              action: () => ref.read(clubRepositoryProvider).removeCoach(
                    clubId: club.id,
                    email: coach.email,
                  ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ClubModel club,
    int memberCount,
  ) async {
    final extra = memberCount > 0
        ? ' CLB đang có $memberCount thành viên.'
        : '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xoá câu lạc bộ?'),
        content: Text(
          'Xoá CLB "${club.name}"?$extra Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red[400]),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(clubRepositoryProvider).deleteClub(club.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã xoá câu lạc bộ')),
          );
          _close(context);
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không xoá được. Vui lòng thử lại.'),
            ),
          );
        }
      }
    }
  }
}

class _ClubColorField extends StatelessWidget {
  final Color color;
  final VoidCallback onEdit;

  const _ClubColorField({
    required this.color,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 9, 16, 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Màu CLB',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: colorScheme.outline),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: kProfileFieldButtonWidth,
              height: 48,
              child: Semantics(
                container: true,
                button: true,
                label: 'Đổi màu CLB',
                excludeSemantics: true,
                onTap: onEdit,
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.primary,
                    side: BorderSide(color: colorScheme.primary),
                    shape: const StadiumBorder(),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(kProfileFieldButtonWidth, 48),
                  ),
                  child: const Text('Đổi'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubColorEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final Color initial;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<Color> onSave;

  const _ClubColorEditor({
    required this.formKey,
    required this.initial,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_ClubColorEditor> createState() => _ClubColorEditorState();
}

class _ClubColorEditorState extends State<_ClubColorEditor> {
  late Color _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClubColorPicker(
            selected: _selected,
            onSelected: widget.saving
                ? null
                : (color) => setState(() => _selected = color),
          ),
          const SizedBox(height: 16),
          ProfileSheetSaveError(message: widget.error),
          ProfileSheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              widget.onSave(_selected);
            },
          ),
        ],
      ),
    );
  }
}

class _CoachInfoRow extends StatelessWidget {
  final ClubCoach coach;
  final VoidCallback onEdit;

  const _CoachInfoRow({
    required this.coach,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final name = coach.name.isEmpty ? 'HLV' : coach.name;
    final email = coach.email.isEmpty ? 'Chưa cập nhật' : coach.email;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 9, 16, 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: kProfileFieldButtonWidth,
              height: 48,
              child: Semantics(
                container: true,
                button: true,
                label: 'Đổi huấn luyện viên ${coach.name}',
                excludeSemantics: true,
                onTap: onEdit,
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.primary,
                    side: BorderSide(color: colorScheme.primary),
                    shape: const StadiumBorder(),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(kProfileFieldButtonWidth, 48),
                  ),
                  child: const Text('Đổi'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _clubError(Object error) {
  if (error is ClubCoachException) return error.message;
  return 'Không lưu được. Vui lòng thử lại.';
}

class _ClubNameEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initial;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<String> onSave;

  const _ClubNameEditor({
    required this.formKey,
    required this.initial,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_ClubNameEditor> createState() => _ClubNameEditorState();
}

class _ClubNameEditorState extends State<_ClubNameEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _ctrl,
            enabled: !widget.saving,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Tên câu lạc bộ *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.sports_martial_arts),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
          ),
          const SizedBox(height: 16),
          ProfileSheetSaveError(message: widget.error),
          ProfileSheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_ctrl.text.trim());
            },
          ),
        ],
      ),
    );
  }
}

class _ClubRegionEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initialRegionId;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<Map<String, String>> onSave;

  const _ClubRegionEditor({
    required this.formKey,
    required this.initialRegionId,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_ClubRegionEditor> createState() => _ClubRegionEditorState();
}

class _ClubRegionEditorState extends State<_ClubRegionEditor> {
  late Map<String, String> _chiho;

  @override
  void initState() {
    super.initState();
    _chiho = kChihoList.firstWhere(
      (c) => c['id'] == widget.initialRegionId,
      orElse: () => kChihoList.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<Map<String, String>>(
            initialValue: _chiho,
            decoration: const InputDecoration(
              labelText: 'Khu vực *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on),
            ),
            items: kChihoList
                .map((chiho) => DropdownMenuItem(
                      value: chiho,
                      child: Text(chiho['name']!),
                    ))
                .toList(),
            onChanged: widget.saving
                ? null
                : (val) {
                    if (val != null) setState(() => _chiho = val);
                  },
          ),
          const SizedBox(height: 16),
          ProfileSheetSaveError(message: widget.error),
          ProfileSheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              widget.onSave(_chiho);
            },
          ),
        ],
      ),
    );
  }
}

class _CoachMemberPickerSheet extends ConsumerStatefulWidget {
  final ClubModel club;

  const _CoachMemberPickerSheet({required this.club});

  @override
  ConsumerState<_CoachMemberPickerSheet> createState() =>
      _CoachMemberPickerSheetState();
}

class _CoachMemberPickerSheetState
    extends ConsumerState<_CoachMemberPickerSheet> {
  final _searchCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectMember(ClubMemberModel member) async {
    if (_saving) return;
    final name = member.memberName.trim().isEmpty
        ? member.memberEmail.trim()
        : member.memberName.trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Thêm huấn luyện viên?'),
        content: Text('Thêm $name làm HLV của ${widget.club.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(clubRepositoryProvider).addCoach(
            clubId: widget.club.id,
            name: member.memberName.trim().isEmpty
                ? member.memberEmail.trim()
                : member.memberName.trim(),
            email: normalizeCoachEmail(member.memberEmail),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _clubError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final membersAsync =
        ref.watch(clubMembersStreamProvider(widget.club.id));
    final maxHeight = MediaQuery.of(context).size.height * 0.75;

    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SizedBox(
          height: maxHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Chọn từ thành viên CLB',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchCtrl,
                enabled: !_saving,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Tìm theo tên hoặc email',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: _saving
                              ? null
                              : () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Expanded(
                child: membersAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => StreamErrorView(error: e),
                  data: (members) {
                    final eligible = filterCoachMemberCandidates(
                      members: members,
                      clubId: widget.club.id,
                      coachEmails: widget.club.coachEmails,
                    );
                    if (eligible.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Chưa có thành viên đã duyệt',
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Có thể mời HLV bằng email.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final visible = filterCoachMemberCandidates(
                      members: members,
                      clubId: widget.club.id,
                      coachEmails: widget.club.coachEmails,
                      query: _searchCtrl.text,
                    );
                    if (visible.isEmpty) {
                      return Center(
                        child: Text(
                          'Không tìm thấy thành viên',
                          style: theme.textTheme.bodyMedium,
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final member = visible[index];
                        final name = member.memberName.trim().isEmpty
                            ? member.memberEmail
                            : member.memberName;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(name),
                          subtitle: Text(member.memberEmail),
                          enabled: !_saving,
                          onTap: () => _selectMember(member),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                kCoachVerifiedLoginNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Huỷ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingInviteRow extends StatelessWidget {
  final CoachInviteModel invite;
  final VoidCallback onResend;
  final VoidCallback onCancel;

  const _PendingInviteRow({
    required this.invite,
    required this.onResend,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final name = invite.name.isEmpty ? 'HLV' : invite.name;
    final invitedAt = invite.invitedAt.millisecondsSinceEpoch == 0
        ? ''
        : DateFormat('dd/MM/yyyy').format(invite.invitedAt);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 9, 16, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            invite.email,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (invitedAt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Mời ngày $invitedAt',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onResend,
                child: const Text('Gửi lại email'),
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  'Huỷ lời mời',
                  style: TextStyle(color: Colors.red[400]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoachEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initialName;
  final String initialEmail;
  final bool saving;
  final String? error;
  final bool showLegacyNote;
  final bool canRemove;
  final bool inviteMode;
  final VoidCallback onClearError;
  final void Function(String name, String email) onSave;
  final VoidCallback? onRemove;

  const _CoachEditor({
    required this.formKey,
    this.initialName = '',
    this.initialEmail = '',
    required this.saving,
    required this.error,
    required this.showLegacyNote,
    this.canRemove = false,
    this.inviteMode = false,
    required this.onClearError,
    required this.onSave,
    this.onRemove,
  });

  @override
  State<_CoachEditor> createState() => _CoachEditorState();
}

class _CoachEditorState extends State<_CoachEditor> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showLegacyNote) ...[
            Text(
              kLegacyCoachVerifyNote,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.orange.shade800,
                  ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _nameCtrl,
            enabled: !widget.saving,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
            decoration: const InputDecoration(
              labelText: 'Tên HLV *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: validateAccountFullName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailCtrl,
            enabled: !widget.saving,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Email (Gmail) *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.email_outlined),
              helperText: widget.inviteMode
                  ? 'Gửi lời mời. Người được mời xác nhận mới thành HLV.'
                  : 'HLV đăng nhập bằng Gmail này',
            ),
            validator: validateAccountEmail,
          ),
          const SizedBox(height: 16),
          ProfileSheetSaveError(message: widget.error),
          ProfileSheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_nameCtrl.text.trim(), _emailCtrl.text.trim());
            },
          ),
          if (widget.canRemove) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: widget.saving ? null : widget.onRemove,
              child: Text(
                'Gỡ khỏi câu lạc bộ',
                style: TextStyle(color: Colors.red[400]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

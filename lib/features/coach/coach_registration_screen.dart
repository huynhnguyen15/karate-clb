import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/club_member_model.dart';
import '../clubs/club_member_repository.dart';
import '../clubs/club_provider.dart';

class CoachRegistrationScreen extends ConsumerWidget {
  const CoachRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = ref.watch(currentUserClubIdProvider) ?? '';
    final membersAsync = clubId.isEmpty
        ? const AsyncValue<List<ClubMemberModel>>.data([])
        : ref.watch(clubMembersStreamProvider(clubId));

    final pending = membersAsync.valueOrNull
            ?.where((m) => m.status == 'pending')
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(title: const Text('Danh sách đăng ký')),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StreamErrorView(error: e),
        data: (_) => pending.isEmpty
            ? const Center(
                child: Text('Không có đăng ký nào đang chờ duyệt'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: pending.length,
                itemBuilder: (context, i) =>
                    _PendingMemberCard(member: pending[i]),
              ),
      ),
    );
  }
}

class _PendingMemberCard extends ConsumerWidget {
  final ClubMemberModel member;
  const _PendingMemberCard({required this.member});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                member.memberName.isNotEmpty
                    ? member.memberName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.memberName,
                      style:
                          const TextStyle(fontWeight: FontWeight.w600)),
                  Text(member.memberEmail,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600)),
                  Text(
                    'Đăng ký: ${DateFormat('dd/MM/yyyy').format(member.joinedAt)}',
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                FilledButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Duyệt'),
                  onPressed: () => _approve(context, ref),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4)),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Từ chối'),
                  onPressed: () => _reject(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Duyệt đăng ký?'),
        content: Text('Duyệt "${member.memberName}" vào câu lạc bộ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Duyệt')),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ref.read(clubMemberRepositoryProvider).approveMember(member);
      } on ApproveMemberException catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không duyệt được đăng ký. Vui lòng thử lại.'),
          ),
        );
      }
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Từ chối đăng ký?'),
        content: Text('Từ chối "${member.memberName}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Từ chối')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(clubMemberRepositoryProvider)
          .deleteMember(member.id);
    }
  }
}

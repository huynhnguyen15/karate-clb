import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/club_member_model.dart';
import '../clubs/club_provider.dart';

class CoachMemberScreen extends ConsumerWidget {
  const CoachMemberScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final clubId = ref.watch(currentUserClubIdProvider) ?? '';
    final clubName = ref.watch(currentUserClubNameProvider) ?? 'Câu lạc bộ';
    final membersAsync = clubId.isEmpty
        ? const AsyncValue<List<ClubMemberModel>>.data([])
        : ref.watch(clubMembersStreamProvider(clubId));

    final members = membersAsync.valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Thành viên - $clubName'),
      ),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StreamErrorView(error: e),
        data: (_) => members.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_off_outlined,
                        size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('CLB chưa có thành viên',
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.grey)),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Text(
                      '${members.length} thành viên',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: members.length,
                      itemBuilder: (context, i) =>
                          _MemberCard(member: members[i]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final ClubMemberModel member;
  const _MemberCard({required this.member});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = member.status == 'active';
    final statusColor = isActive ? Colors.green : Colors.orange;
    final statusLabel = isActive ? 'Hoạt động' : 'Chờ duyệt';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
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
        title: Text(member.memberName,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(member.memberEmail,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border:
                    Border.all(color: statusColor.withValues(alpha: 0.5)),
              ),
              child: Text(statusLabel,
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('dd/MM/yyyy').format(member.joinedAt),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}

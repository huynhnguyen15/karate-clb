import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../clubs/chiho_constants.dart';
import '../clubs/club_member_model.dart';
import '../clubs/club_provider.dart';

class AdminRegistrationScreen extends ConsumerStatefulWidget {
  const AdminRegistrationScreen({super.key});

  @override
  ConsumerState<AdminRegistrationScreen> createState() =>
      _AdminRegistrationScreenState();
}

class _AdminRegistrationScreenState
    extends ConsumerState<AdminRegistrationScreen> {
  String? _selectedRegionId;
  String? _selectedClubId;

  @override
  Widget build(BuildContext context) {
    final allMembersAsync = ref.watch(allClubMembersStreamProvider);
    final clubsAsync = ref.watch(clubsStreamProvider);

    final allPending = allMembersAsync.valueOrNull
            ?.where((m) => m.status == 'pending')
            .toList() ??
        [];

    final regionFiltered = _selectedRegionId == null
        ? allPending
        : allPending.where((m) => m.regionId == _selectedRegionId).toList();

    final filtered = _selectedClubId == null
        ? regionFiltered
        : regionFiltered.where((m) => m.clubId == _selectedClubId).toList();

    final availableClubs = clubsAsync.valueOrNull
            ?.where((c) =>
                _selectedRegionId == null || c.regionId == _selectedRegionId)
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(title: const Text('Danh sách đăng ký')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    value: _selectedRegionId,
                    decoration: const InputDecoration(
                      labelText: 'Khu vực',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('Tất cả')),
                      ...kChihoList.map((c) => DropdownMenuItem(
                            value: c['id'],
                            child: Text(c['name']!),
                          )),
                    ],
                    onChanged: (val) => setState(() {
                      _selectedRegionId = val;
                      _selectedClubId = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    value: _selectedClubId,
                    decoration: const InputDecoration(
                      labelText: 'Câu lạc bộ',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('Tất cả')),
                      ...availableClubs.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          )),
                    ],
                    onChanged: (val) => setState(() => _selectedClubId = val),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Text(
              '${filtered.length} đăng ký chờ duyệt',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: allMembersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text('Lỗi tải dữ liệu:\n$e',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ),
              data: (_) => filtered.isEmpty
                  ? const Center(
                      child: Text('Không có đăng ký nào đang chờ duyệt'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) =>
                          _PendingMemberCard(member: filtered[i]),
                    ),
            ),
          ),
        ],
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
    final color = theme.colorScheme.primary;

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
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(member.memberEmail,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _Badge(label: member.clubName, color: color),
                      _Badge(
                          label: member.regionName,
                          color: Colors.orange.shade700),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Đăng ký: ${DateFormat('dd/MM/yyyy').format(member.joinedAt)}',
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade500),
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
      builder: (_) => AlertDialog(
        title: const Text('Duyệt đăng ký?'),
        content: Text(
            'Duyệt "${member.memberName}" vào CLB ${member.clubName}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Duyệt')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(clubMemberRepositoryProvider)
          .updateMemberStatus(member.id, 'active');
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Từ chối đăng ký?'),
        content: Text('Từ chối "${member.memberName}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Từ chối')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(clubMemberRepositoryProvider).deleteMember(member.id);
    }
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

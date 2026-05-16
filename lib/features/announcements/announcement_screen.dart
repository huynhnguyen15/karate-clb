import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/app_drawer.dart';
import '../auth/auth_provider.dart';
import 'announcement_model.dart';
import 'announcement_provider.dart';

class AnnouncementScreen extends ConsumerWidget {
  const AnnouncementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final canManage = isAdmin || isCoach;
    final announcements = ref.watch(filteredAnnouncementsProvider);
    final isLoading =
        ref.watch(announcementsStreamProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Thông báo')),
      drawer: const AppDrawer(),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : announcements.isEmpty
              ? const Center(child: Text('Không có thông báo nào'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: announcements.length,
                  itemBuilder: (context, i) =>
                      _AnnouncementCard(announcement: announcements[i]),
                ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () => context.push('/announcements/new'),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class _AnnouncementCard extends ConsumerWidget {
  final AnnouncementModel announcement;
  const _AnnouncementCard({required this.announcement});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final canManage = isAdmin || isCoach;
    final dateStr =
        DateFormat('dd/MM/yyyy HH:mm').format(announcement.createdAt);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(announcement.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                if (announcement.isForAll)
                  _Tag('Tất cả', Colors.blue)
                else
                  _Tag('Nhóm (${announcement.groupIds.length})',
                      Colors.orange),
                if (canManage) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => context.push('/announcements/edit',
                        extra: announcement),
                    child: const Icon(Icons.edit_outlined,
                        size: 18, color: Colors.grey),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => _confirmDelete(context, ref),
                    child: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(announcement.body,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(dateStr,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa thông báo?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: Colors.red[400]),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(announcementRepositoryProvider)
          .deleteAnnouncement(announcement.id);
    }
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

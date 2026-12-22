import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/linked_notes.dart';
import '../auth/auth_provider.dart';
import '../clubs/coach_access.dart';
import 'schedule_provider.dart';
import 'session_model.dart';

class SessionDetailSheet extends ConsumerWidget {
  final SessionModel session;

  const SessionDetailSheet({super.key, required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final coachClubId = ref.watch(currentUserClubIdProvider);
    final coachClubName = ref.watch(currentUserClubNameProvider);
    final ownsClub = session.clubId != null
        ? session.clubId == coachClubId
        : coachClubName != null &&
            session.clubName.toLowerCase() == coachClubName.toLowerCase();
    final canManage = coachCanManageClubId(
          isAdmin: isAdmin,
          isCoach: isCoach,
          selectedClubId: coachClubId,
          resourceClubId: session.clubId,
        ) ||
        (isCoach && session.clubId == null && ownsClub);
    final dateStr = DateFormat('EEEE, dd/MM/yyyy', 'vi').format(session.date);

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(session.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  )),
          const SizedBox(height: 12),
          _InfoRow(Icons.sports_martial_arts, session.type.label),
          _InfoRow(Icons.calendar_today, dateStr),
          _InfoRow(Icons.access_time,
              '${session.startTime} - ${session.endTime}'),
          _InfoRow(Icons.location_on, session.location),
          if (session.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(Icons.notes, size: 18, color: Colors.grey[600]),
                ),
                const SizedBox(width: 10),
                Expanded(child: LinkedNotes(text: session.notes)),
              ],
            ),
          ],
          if (canManage) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Sao chép'),
                onPressed: () {
                  context.pop();
                  context.push('/session/copy', extra: session);
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('Sửa'),
                    onPressed: () {
                      context.pop();
                      context.push('/session/edit', extra: session);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.red[400]),
                    icon: const Icon(Icons.delete),
                    label: const Text('Xóa'),
                    onPressed: () => _confirmDelete(context, ref),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa buổi tập?'),
        content: Text('Xóa "${session.title}"?'),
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
    if (confirmed == true && context.mounted) {
      final isAdmin = ref.read(isAdminProvider);
      final isCoach = ref.read(isCoachProvider);
      final selectedClubId = ref.read(currentUserClubIdProvider);
      final allowed = coachCanManageClubId(
            isAdmin: isAdmin,
            isCoach: isCoach,
            selectedClubId: selectedClubId,
            resourceClubId: session.clubId,
          ) ||
          (isCoach &&
              session.clubId == null &&
              (ref.read(currentUserClubNameProvider)?.toLowerCase() ==
                  session.clubName.toLowerCase()));
      if (!allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không có quyền xoá buổi tập này')),
        );
        return;
      }
      try {
        await ref.read(scheduleRepositoryProvider).deleteSession(session.id);
        if (context.mounted) context.pop();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không xóa được: $e')),
          );
        }
      }
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[600]),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

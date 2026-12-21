import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notifications/notification_service.dart';
import '../../shared/widgets/stream_error_view.dart';
import 'group_provider.dart';

class GroupPickerScreen extends ConsumerWidget {
  const GroupPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupsStreamProvider);
    final selectedIds = ref.watch(selectedGroupIdsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Nhóm của tôi')),
      body: groupsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StreamErrorView(error: e),
        data: (groups) {
          if (groups.isEmpty) {
            return const Center(
              child: Text('Chưa có nhóm nào.\nAdmin cần tạo nhóm trước.',
                  textAlign: TextAlign.center),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Chọn nhóm bạn thuộc về để xem lịch và thông báo phù hợp.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, i) {
                    final group = groups[i];
                    final isSelected = selectedIds.contains(group.id);
                    return CheckboxListTile(
                      secondary: CircleAvatar(
                        backgroundColor: group.color,
                        child: Text(
                          group.name[0].toUpperCase(),
                          style: TextStyle(
                              color: group.textColor,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(group.name),
                      value: isSelected,
                      onChanged: (_) async {
                        await ref
                            .read(selectedGroupIdsProvider.notifier)
                            .toggle(group.id);
                        await NotificationService.updateGroupTopics(
                          ref.read(selectedGroupIdsProvider),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/stream_error_view.dart';
import 'chiho_constants.dart';
import 'club_provider.dart';

class AdminClubMemberScreen extends ConsumerStatefulWidget {
  const AdminClubMemberScreen({super.key});

  @override
  ConsumerState<AdminClubMemberScreen> createState() =>
      _AdminClubMemberScreenState();
}

class _AdminClubMemberScreenState
    extends ConsumerState<AdminClubMemberScreen> {
  String? _selectedRegionId;
  String? _selectedClubId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(clubsStreamProvider);
    final allMembersAsync = ref.watch(allClubMembersStreamProvider);

    final filteredClubs = clubsAsync.valueOrNull
            ?.where((c) => c.regionId == _selectedRegionId)
            .toList() ??
        [];

    final filteredMembers = allMembersAsync.valueOrNull
            ?.where((m) => m.clubId == _selectedClubId)
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(title: const Text('Thành viên CLB')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Bộ lọc ──────────────────────────────────────────────────────
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _selectedRegionId,
                    decoration: const InputDecoration(
                      labelText: 'Khu vực',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    hint: const Text('Chọn khu vực'),
                    items: kChihoList
                        .map((c) => DropdownMenuItem(
                              value: c['id'],
                              child: Text(c['name']!),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() {
                      _selectedRegionId = val;
                      _selectedClubId = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedClubId,
                    decoration: InputDecoration(
                      labelText: 'Câu lạc bộ',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.sports_martial_arts),
                      enabled: _selectedRegionId != null,
                    ),
                    hint: const Text('Chọn câu lạc bộ'),
                    items: filteredClubs
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ))
                        .toList(),
                    onChanged: _selectedRegionId == null
                        ? null
                        : (val) => setState(() => _selectedClubId = val),
                  ),
                ],
              ),
            ),
          ),

          // ── Header ──────────────────────────────────────────────────────
          if (_selectedClubId != null)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                '${filteredMembers.length} thành viên',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

          // ── Danh sách thành viên ─────────────────────────────────────────
          Expanded(
            child: _selectedClubId == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text('Vui lòng chọn CLB',
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey)),
                      ],
                    ),
                  )
                : allMembersAsync.hasError
                    ? StreamErrorView(error: allMembersAsync.error!)
                    : allMembersAsync.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredMembers.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_off_outlined,
                                    size: 64, color: Colors.grey.shade300),
                                const SizedBox(height: 16),
                                Text('CLB này chưa có thành viên',
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(color: Colors.grey)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: filteredMembers.length,
                            itemBuilder: (context, i) {
                              final m = filteredMembers[i];
                              final isActive = m.status == 'active';
                              final statusColor =
                                  isActive ? Colors.green : Colors.orange;
                              final statusLabel =
                                  isActive ? 'Hoạt động' : 'Chờ duyệt';

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                    child: Text(
                                      m.memberName[0].toUpperCase(),
                                      style: TextStyle(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(m.memberName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text(m.memberEmail,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600)),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                          color: statusColor
                                              .withValues(alpha: 0.5)),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

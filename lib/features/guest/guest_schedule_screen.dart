import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/app_drawer.dart';
import 'guest_schedule_model.dart';
import 'guest_schedule_provider.dart';

class GuestScheduleScreen extends ConsumerStatefulWidget {
  const GuestScheduleScreen({super.key});

  @override
  ConsumerState<GuestScheduleScreen> createState() =>
      _GuestScheduleScreenState();
}

class _GuestScheduleScreenState extends ConsumerState<GuestScheduleScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      ref.read(guestSearchQueryProvider.notifier).state = _searchCtrl.text;
    });
    ref.read(guestSelectedRegionProvider.notifier).state = 'Kanto';
    ref.read(guestSelectedClubProvider.notifier).state = 'Akabane';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    // Reset filters when leaving screen
    super.dispose();
  }

  void _clearFilters() {
    _searchCtrl.clear();
    ref.read(guestSearchQueryProvider.notifier).state = '';
    ref.read(guestSelectedRegionProvider.notifier).state = null;
    ref.read(guestSelectedClubProvider.notifier).state = null;
  }

  @override
  Widget build(BuildContext context) {
    final schedulesAsync = ref.watch(publicSchedulesStreamProvider);
    final filtered = ref.watch(filteredPublicSchedulesProvider);
    final regions = ref.watch(guestAvailableRegionsProvider);
    final clubs = ref.watch(guestAvailableClubsProvider);
    final selectedRegion = ref.watch(guestSelectedRegionProvider);
    final selectedClub = ref.watch(guestSelectedClubProvider);
    final query = ref.watch(guestSearchQueryProvider);

    final hasActiveFilter =
        selectedRegion != null || selectedClub != null || query.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch tập luyện'),
        actions: [
          if (hasActiveFilter)
            TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.filter_alt_off, size: 18),
              label: const Text('Xóa lọc'),
            ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Tìm tên buổi tập, tên CLB...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(guestSearchQueryProvider.notifier).state =
                              '';
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
            ),
          ),

          // Filter dropdowns
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: _FilterDropdown(
                    value: selectedRegion,
                    allLabel: 'Tất cả khu vực',
                    options: regions,
                    onChanged: (v) {
                      ref.read(guestSelectedRegionProvider.notifier).state = v;
                      // Reset club when region changes
                      ref.read(guestSelectedClubProvider.notifier).state =
                          null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _FilterDropdown(
                    value: selectedClub,
                    allLabel: 'Tất cả CLB',
                    options: clubs,
                    onChanged: (v) {
                      ref.read(guestSelectedClubProvider.notifier).state = v;
                    },
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Content
          Expanded(
            child: schedulesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text('Lỗi: $e',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red)),
                  ],
                ),
              ),
              data: (_) => filtered.isEmpty
                  ? const _EmptyState()
                  : _ScheduleList(filtered),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filter Dropdown ───────────────────────────────────────────────────────────

class _FilterDropdown extends StatelessWidget {
  final String? value;
  final String allLabel;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.allLabel,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).colorScheme.surface,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          isExpanded: true,
          hint: Text(allLabel,
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis),
          items: [
            DropdownMenuItem(
              value: null,
              child: Text(allLabel,
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis),
            ),
            ...options.map(
              (o) => DropdownMenuItem(
                value: o,
                child: Text(o,
                    style: const TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// ── Grouped Schedule List ─────────────────────────────────────────────────────

class _ScheduleList extends StatelessWidget {
  final List<GuestScheduleModel> schedules;
  const _ScheduleList(this.schedules);

  @override
  Widget build(BuildContext context) {
    // Group by region name
    final grouped = <String, List<GuestScheduleModel>>{};
    for (final s in schedules) {
      final region = s.regionName.isEmpty ? 'Khu vực khác' : s.regionName;
      grouped.putIfAbsent(region, () => []).add(s);
    }

    final widgets = <Widget>[];
    for (final entry in grouped.entries) {
      widgets.add(_RegionHeader(entry.key));
      for (final s in entry.value) {
        widgets.add(_ScheduleCard(s));
      }
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: widgets,
    );
  }
}

// ── Region Section Header ─────────────────────────────────────────────────────

class _RegionHeader extends StatelessWidget {
  final String regionName;
  const _RegionHeader(this.regionName);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(Icons.location_on,
              size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 4),
          Text(
            regionName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

// ── Schedule Card ─────────────────────────────────────────────────────────────

class _ScheduleCard extends StatelessWidget {
  final GuestScheduleModel schedule;
  const _ScheduleCard(this.schedule);

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.sports_martial_arts, size: 20, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    schedule.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Club + Region
            Row(
              children: [
                Icon(Icons.group_outlined,
                    size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    schedule.clubName,
                    style: TextStyle(
                        color: Colors.grey.shade700, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (schedule.regionName.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text('•',
                        style:
                            TextStyle(color: Colors.grey.shade400)),
                  ),
                  Icon(Icons.location_on_outlined,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      schedule.regionName,
                      style: TextStyle(
                          color: Colors.grey.shade700, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),

            // Date + Time
            Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: primary),
                const SizedBox(width: 4),
                Text(
                  DateFormat('dd/MM/yyyy').format(schedule.date),
                  style: TextStyle(fontSize: 13, color: primary),
                ),
                const SizedBox(width: 16),
                Icon(Icons.access_time, size: 14, color: primary),
                const SizedBox(width: 4),
                Text(
                  '${schedule.startTime} – ${schedule.endTime}',
                  style: TextStyle(fontSize: 13, color: primary),
                ),
              ],
            ),

            // Description
            if (schedule.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                schedule.description,
                style: TextStyle(
                    fontSize: 12, color: Colors.grey.shade600),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Không có lịch tập nào',
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            'Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

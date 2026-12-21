import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'club_model.dart';
import 'club_provider.dart';

/// Dropdown khu vực + CLB, auto-select Kanto / Akabane lần đầu.
class ClubPickerFields extends ConsumerStatefulWidget {
  final String? selectedRegionId;
  final ClubModel? selectedClub;
  final ValueChanged<String?> onRegionChanged;
  final ValueChanged<ClubModel?> onClubChanged;

  /// `true`: chỉ chọn sẵn khi có Akabane ở Kanto; không có thì để trống.
  /// `false`: fallback CLB Kanto khác hoặc CLB đầu tiên (`/club/join`).
  final bool requireAkabaneDefault;

  const ClubPickerFields({
    super.key,
    required this.selectedRegionId,
    required this.selectedClub,
    required this.onRegionChanged,
    required this.onClubChanged,
    this.requireAkabaneDefault = false,
  });

  @override
  ConsumerState<ClubPickerFields> createState() => _ClubPickerFieldsState();
}

class _ClubPickerFieldsState extends ConsumerState<ClubPickerFields> {
  bool _defaultsSet = false;

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(clubsStreamProvider);

    return clubsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Không tải được danh sách CLB: $e'),
      data: (clubs) {
        if (!_defaultsSet && clubs.isNotEmpty && widget.selectedClub == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ClubModel? akabane;
            for (final c in clubs) {
              if (c.regionId == 'kanto' &&
                  c.name.toLowerCase().contains('akabane')) {
                akabane = c;
                break;
              }
            }
            setState(() => _defaultsSet = true);
            if (akabane != null) {
              widget.onRegionChanged(akabane.regionId);
              widget.onClubChanged(akabane);
              return;
            }
            if (widget.requireAkabaneDefault) return;
            final fallback = clubs.firstWhere(
              (c) => c.regionId == 'kanto',
              orElse: () => clubs.first,
            );
            widget.onRegionChanged(fallback.regionId);
            widget.onClubChanged(fallback);
          });
        }

        final regionMap = <String, String>{};
        for (final c in clubs) {
          regionMap[c.regionId] = c.regionName;
        }
        final regions = regionMap.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));

        final filteredClubs = widget.selectedRegionId == null
            ? <ClubModel>[]
            : clubs.where((c) => c.regionId == widget.selectedRegionId).toList();

        ClubModel? clubValue = widget.selectedClub;
        if (clubValue != null &&
            filteredClubs.every((c) => c.id != clubValue!.id)) {
          clubValue = null;
        } else if (clubValue != null) {
          clubValue = filteredClubs.firstWhere((c) => c.id == clubValue!.id);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              value: widget.selectedRegionId,
              decoration: const InputDecoration(
                labelText: 'Khu vực *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              items: regions
                  .map((e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ))
                  .toList(),
              onChanged: (val) {
                widget.onRegionChanged(val);
                widget.onClubChanged(null);
              },
              validator: (v) => v == null ? 'Vui lòng chọn khu vực' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ClubModel>(
              value: clubValue,
              decoration: const InputDecoration(
                labelText: 'Câu lạc bộ *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sports_martial_arts),
              ),
              items: filteredClubs
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c.name),
                      ))
                  .toList(),
              onChanged:
                  widget.selectedRegionId == null ? null : widget.onClubChanged,
              validator: (v) => v == null ? 'Vui lòng chọn câu lạc bộ' : null,
              hint: Text(
                widget.selectedRegionId == null
                    ? 'Chọn khu vực trước'
                    : filteredClubs.isEmpty
                        ? 'Không có CLB trong khu vực này'
                        : 'Chọn câu lạc bộ',
                style: TextStyle(color: Colors.grey.shade500),
              ),
            ),
          ],
        );
      },
    );
  }
}

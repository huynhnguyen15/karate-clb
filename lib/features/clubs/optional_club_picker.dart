import 'package:flutter/material.dart';

import '../auth/account_profile_form.dart';
import 'club_model.dart';
import 'club_picker_fields.dart';

/// Khối chọn CLB không bắt buộc trên `/signup` và `/onboarding`.
class OptionalClubPicker extends StatelessWidget {
  final bool joinNow;
  final String? selectedRegionId;
  final ClubModel? selectedClub;
  final ValueChanged<bool> onJoinNowChanged;
  final ValueChanged<String?> onRegionChanged;
  final ValueChanged<ClubModel?> onClubChanged;

  const OptionalClubPicker({
    super.key,
    required this.joinNow,
    required this.selectedRegionId,
    required this.selectedClub,
    required this.onJoinNowChanged,
    required this.onRegionChanged,
    required this.onClubChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AccountSectionLabel('Câu lạc bộ (không bắt buộc)'),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Đăng ký vào câu lạc bộ ngay'),
          value: joinNow,
          onChanged: onJoinNowChanged,
        ),
        if (joinNow) ...[
          const SizedBox(height: 12),
          ClubPickerFields(
            selectedRegionId: selectedRegionId,
            selectedClub: selectedClub,
            onRegionChanged: onRegionChanged,
            onClubChanged: onClubChanged,
            requireAkabaneDefault: true,
          ),
        ],
      ],
    );
  }
}

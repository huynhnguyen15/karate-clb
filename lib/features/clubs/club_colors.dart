import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Bảng màu CLB: đỏ hinomaru trước, rồi 10 màu preset cũ.
const kClubPresetColors = [
  AppTokens.primary, // đỏ hinomaru #C8102E
  Color(0xFFE53935), // đỏ
  Color(0xFFFF6D00), // cam
  Color(0xFFFFD600), // vàng
  Color(0xFF43A047), // xanh lá
  Color(0xFF00ACC1), // teal
  Color(0xFF1E88E5), // xanh dương
  Color(0xFF5E35B1), // tím
  Color(0xFFD81B60), // hồng
  Color(0xFF6D4C41), // nâu
  Color(0xFF546E7A), // xám xanh
];

/// Chọn màu CLB từ [kClubPresetColors].
class ClubColorPicker extends StatelessWidget {
  final Color selected;
  final ValueChanged<Color>? onSelected;

  const ClubColorPicker({
    super.key,
    required this.selected,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kClubPresetColors.map((color) {
        final isSelected = selected.toARGB32() == color.toARGB32();
        return GestureDetector(
          onTap: onSelected == null ? null : () => onSelected!(color),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: Colors.black, width: 3)
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? Icon(
                    Icons.check,
                    size: 18,
                    color: color.computeLuminance() > 0.4
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }
}

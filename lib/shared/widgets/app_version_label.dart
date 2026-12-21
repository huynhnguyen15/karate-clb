import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Số phiên bản nhỏ ở đáy menu. Ẩn khi chưa đọc được, không báo lỗi.
class AppVersionLabel extends StatefulWidget {
  final Color? color;
  final double? fontSize;

  const AppVersionLabel({super.key, this.color, this.fontSize});

  /// Bỏ hậu tố `-dev` của bản Android flavor dev.
  static String displayVersion(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('-dev')) {
      return trimmed.substring(0, trimmed.length - 4);
    }
    return trimmed;
  }

  @override
  State<AppVersionLabel> createState() => _AppVersionLabelState();
}

class _AppVersionLabelState extends State<AppVersionLabel> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final version = AppVersionLabel.displayVersion(info.version);
      if (!mounted) return;
      setState(() => _version = version);
    } catch (_) {
      // Chưa đọc được version: để trống.
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Text(
        _version,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.right,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: widget.color ?? colorScheme.onSurfaceVariant,
              fontSize: widget.fontSize,
            ),
      ),
    );
  }
}

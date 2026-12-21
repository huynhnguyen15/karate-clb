import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Header dùng chung cho menu trái và màn Thông tin cá nhân.
class AppPageHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final String? statusChip;
  final VoidCallback onClose;
  final String closeTooltip;
  final Color? backgroundColor;
  final Color? closeIconColor;
  final Color? accentColor;

  const AppPageHeader({
    super.key,
    this.title,
    this.subtitle,
    this.statusChip,
    required this.onClose,
    required this.closeTooltip,
    this.backgroundColor,
    this.closeIconColor,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final closeColor = closeIconColor ?? colorScheme.onSurfaceVariant;
    final barColor = accentColor ?? colorScheme.primary;

    return Material(
      color: backgroundColor ?? colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        if (hasSubtitle) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (statusChip != null) ...[
                          const SizedBox(height: 6),
                          _StatusChip(label: statusChip!),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: closeTooltip,
                    onPressed: onClose,
                    icon: Icon(Icons.close, color: closeColor),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: statusChip == null
                        ? const SizedBox.shrink()
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: constraints.maxWidth,
                                  ),
                                  child: _StatusChip(label: statusChip!),
                                ),
                              );
                            },
                          ),
                  ),
                  IconButton(
                    tooltip: closeTooltip,
                    onPressed: onClose,
                    icon: Icon(Icons.close, color: closeColor),
                  ),
                ],
              ),
            ),
          Container(height: 4, color: barColor),
        ],
      ),
    );
  }
}

class AppStatusChip extends StatelessWidget {
  final String label;
  const AppStatusChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) => _StatusChip(label: label);
}

class _StatusChip extends StatelessWidget {
  final String label;
  const _StatusChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final chip = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: kApprovedStatusChipBackground,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: kApprovedStatusChipForeground.withValues(alpha: 0.5),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: const TextStyle(
              color: kApprovedStatusChipForeground,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
        if (!constraints.hasBoundedWidth) return chip;
        return Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: chip,
          ),
        );
      },
    );
  }
}

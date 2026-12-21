import 'dart:async';

import 'package:flutter/material.dart';

import 'app_page_header.dart';

const kProfileFieldButtonWidth = 88.0;

/// Dòng thông tin có nút Đổi, dùng chung cho /profile và quản lý CLB.
class ProfileInfoField extends StatelessWidget {
  final String label;
  final String? value;
  final String? secondLabel;
  final String? secondValue;
  final String? chip;
  final String? actionLabel;
  final String? actionSemantics;
  final VoidCallback? onAction;

  const ProfileInfoField({
    super.key,
    required this.label,
    this.value,
    this.secondLabel,
    this.secondValue,
    this.chip,
    this.actionLabel,
    this.actionSemantics,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 9, 16, 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ProfileValueBlock(
                      label: label,
                      value: value,
                      chip: chip,
                    ),
                  ),
                  if (secondLabel != null) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      child: ProfileValueBlock(
                        label: secondLabel!,
                        value: secondValue,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: kProfileFieldButtonWidth,
              height: 48,
              child: onAction == null
                  ? const SizedBox.shrink()
                  : Semantics(
                      container: true,
                      button: true,
                      label: actionSemantics ?? actionLabel,
                      excludeSemantics: true,
                      onTap: onAction,
                      child: OutlinedButton(
                        onPressed: onAction,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.primary,
                          side: BorderSide(color: colorScheme.primary),
                          shape: const StadiumBorder(),
                          padding: EdgeInsets.zero,
                          minimumSize:
                              const Size(kProfileFieldButtonWidth, 48),
                        ),
                        child: Text(actionLabel ?? 'Đổi'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileValueBlock extends StatelessWidget {
  final String label;
  final String? value;
  final String? chip;

  const ProfileValueBlock({
    super.key,
    required this.label,
    this.value,
    this.chip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        if (chip != null)
          AppStatusChip(label: chip!)
        else
          Text(
            value ?? 'Chưa cập nhật',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
      ],
    );
  }
}

class ProfileSheetSaveError extends StatelessWidget {
  final String? message;
  const ProfileSheetSaveError({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        message!,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
      ),
    );
  }
}

class ProfileSheetActions extends StatelessWidget {
  final bool saving;
  final VoidCallback onSave;
  final String saveLabel;

  const ProfileSheetActions({
    super.key,
    required this.saving,
    required this.onSave,
    this.saveLabel = 'Lưu',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Huỷ'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            onPressed: saving ? null : onSave,
            child: saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(saveLabel),
          ),
        ),
      ],
    );
  }
}

typedef ProfileSheetBuilder = Widget Function(
  BuildContext sheetContext,
  GlobalKey<FormState> formKey,
  bool saving,
  void Function(bool) setSaving,
  String? error,
  void Function(String?) setError,
);

Future<void> showProfileEditSheet({
  required BuildContext context,
  required String title,
  required ProfileSheetBuilder builder,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    isDismissible: false,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) {
      return ProfileEditSheetScaffold(
        title: title,
        builder: builder,
      );
    },
  );
}

class ProfileEditSheetScaffold extends StatefulWidget {
  final String title;
  final ProfileSheetBuilder builder;

  const ProfileEditSheetScaffold({
    super.key,
    required this.title,
    required this.builder,
  });

  @override
  State<ProfileEditSheetScaffold> createState() =>
      _ProfileEditSheetScaffoldState();
}

class _ProfileEditSheetScaffoldState extends State<ProfileEditSheetScaffold> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  void _setSaving(bool value) {
    if (!mounted) return;
    setState(() => _saving = value);
  }

  void _setError(String? value) {
    if (!mounted) return;
    setState(() => _error = value);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              widget.builder(
                context,
                _formKey,
                _saving,
                _setSaving,
                _error,
                _setError,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String profileSheetErrorMessage(Object error, {String Function(Object)? mapper}) {
  if (error is TimeoutException) {
    return 'Mạng chậm hoặc mất kết nối. Thay đổi có thể được lưu khi có mạng lại.';
  }
  if (mapper != null) return mapper(error);
  return 'Không lưu được. Vui lòng thử lại.';
}

Future<void> saveProfileSheet({
  required BuildContext context,
  required BuildContext sheetContext,
  required void Function(bool) setSaving,
  required void Function(String?) setError,
  required Future<void> Function() action,
  String Function(Object error)? errorMapper,
  String successMessage = 'Đã lưu',
}) async {
  setError(null);
  setSaving(true);
  try {
    await action();
    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    }
  } catch (e) {
    setSaving(false);
    setError(profileSheetErrorMessage(e, mapper: errorMapper));
  }
}

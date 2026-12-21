import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/profile_edit.dart';
import '../../shared/widgets/stream_error_view.dart';
import 'chiho_constants.dart';
import 'club_colors.dart';
import 'club_provider.dart';

class AdminClubScreen extends ConsumerWidget {
  const AdminClubScreen({super.key});

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _createClub(BuildContext context, WidgetRef ref) async {
    String? createdId;
    await showProfileEditSheet(
      context: context,
      title: 'Tạo câu lạc bộ',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _CreateClubEditor(
          formKey: formKey,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (name, chiho, color) => saveProfileSheet(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            successMessage: 'Đã tạo câu lạc bộ',
            action: () async {
              createdId = await ref.read(clubRepositoryProvider).addClub(
                    name: name,
                    regionId: chiho['id']!,
                    regionName: chiho['name']!,
                    colorValue: color.toARGB32(),
                  );
            },
          ),
        );
      },
    );
    final id = createdId;
    if (id != null && context.mounted) {
      context.push('/admin/clubs/$id');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubsAsync = ref.watch(clubsStreamProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Quản lý câu lạc bộ',
              closeTooltip: 'Đóng',
              onClose: () => _close(context),
            ),
            Expanded(
              child: clubsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => StreamErrorView(error: e),
                data: (clubs) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: clubs.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.sports_martial_arts,
                                        size: 64,
                                        color: Colors.grey.shade300),
                                    const SizedBox(height: 16),
                                    Text('Chưa có câu lạc bộ nào',
                                        style: theme.textTheme.bodyMedium),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: clubs.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, i) {
                                  final club = clubs[i];
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: club.color,
                                      radius: 14,
                                    ),
                                    title: Text(
                                      club.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      '${club.regionName} · ${club.coachCountLabel}',
                                    ),
                                    trailing:
                                        const Icon(Icons.chevron_right),
                                    onTap: () => context
                                        .push('/admin/clubs/${club.id}'),
                                  );
                                },
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: FilledButton(
                          onPressed: () => _createClub(context, ref),
                          child: const Text('Tạo câu lạc bộ'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateClubEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final void Function(String name, Map<String, String> chiho, Color color)
      onSave;

  const _CreateClubEditor({
    required this.formKey,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_CreateClubEditor> createState() => _CreateClubEditorState();
}

class _CreateClubEditorState extends State<_CreateClubEditor> {
  final _nameCtrl = TextEditingController();
  Map<String, String>? _chiho;
  Color _color = AppTokens.primary;

  @override
  void initState() {
    super.initState();
    _chiho = kChihoList.firstWhere((c) => c['id'] == 'kanto');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameCtrl,
            enabled: !widget.saving,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Tên câu lạc bộ *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.sports_martial_arts),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Map<String, String>>(
            initialValue: _chiho,
            decoration: const InputDecoration(
              labelText: 'Khu vực *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on),
            ),
            items: kChihoList
                .map((chiho) => DropdownMenuItem(
                      value: chiho,
                      child: Text(chiho['name']!),
                    ))
                .toList(),
            onChanged: widget.saving
                ? null
                : (val) => setState(() => _chiho = val),
            validator: (val) => val == null ? 'Bắt buộc' : null,
          ),
          const SizedBox(height: 16),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Màu CLB',
              border: OutlineInputBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: ClubColorPicker(
                selected: _color,
                onSelected: widget.saving
                    ? null
                    : (color) => setState(() => _color = color),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ProfileSheetSaveError(message: widget.error),
          ProfileSheetActions(
            saving: widget.saving,
            saveLabel: 'Tạo',
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_nameCtrl.text.trim(), _chiho!, _color);
            },
          ),
        ],
      ),
    );
  }
}

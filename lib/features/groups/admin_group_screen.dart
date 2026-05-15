import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_model.dart';
import 'group_provider.dart';

const _kPresetColors = [
  Color(0xFFE53935), Color(0xFFFF6D00), Color(0xFFFFD600),
  Color(0xFF43A047), Color(0xFF00ACC1), Color(0xFF1E88E5),
  Color(0xFF5E35B1), Color(0xFFD81B60), Color(0xFF6D4C41), Color(0xFF546E7A),
];

class AdminGroupScreen extends ConsumerWidget {
  const AdminGroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý nhóm')),
      body: groupsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (groups) => groups.isEmpty
            ? const Center(child: Text('Chưa có nhóm nào'))
            : ListView.builder(
                itemCount: groups.length,
                itemBuilder: (context, i) {
                  final group = groups[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: group.color,
                      child: Text(group.name[0].toUpperCase(),
                          style: TextStyle(
                              color: group.textColor,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text(group.name),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showForm(context, ref, group),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () => _confirmDelete(context, ref, group),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, ref, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref, GroupModel? group) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _GroupFormSheet(group: group),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, GroupModel group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa nhóm?'),
        content: Text('Xóa nhóm "${group.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: Colors.red[400]),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(groupRepositoryProvider).deleteGroup(group.id);
    }
  }
}

class _GroupFormSheet extends ConsumerStatefulWidget {
  final GroupModel? group;
  const _GroupFormSheet({this.group});

  @override
  ConsumerState<_GroupFormSheet> createState() => _GroupFormSheetState();
}

class _GroupFormSheetState extends ConsumerState<_GroupFormSheet> {
  late TextEditingController _nameCtrl;
  Color _selectedColor = _kPresetColors[0];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.group?.name ?? '');
    if (widget.group != null) _selectedColor = widget.group!.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    final repo = ref.read(groupRepositoryProvider);
    final now = DateTime.now();
    try {
      if (widget.group != null) {
        await repo.updateGroup(GroupModel(
          id: widget.group!.id,
          name: _nameCtrl.text.trim(),
          colorValue: _selectedColor.toARGB32(),
          createdAt: widget.group!.createdAt,
        ));
      } else {
        await repo.addGroup(GroupModel(
          id: '',
          name: _nameCtrl.text.trim(),
          colorValue: _selectedColor.toARGB32(),
          createdAt: now,
        ));
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.group != null ? 'Sửa nhóm' : 'Thêm nhóm',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Tên nhóm *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.group),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kPresetColors.map((color) {
              final isSelected =
                  _selectedColor.toARGB32() == color.toARGB32();
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = color),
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
                  ),
                  child: isSelected
                      ? Icon(Icons.check,
                          size: 18,
                          color: color.computeLuminance() > 0.4
                              ? Colors.black
                              : Colors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isLoading ? null : _submit,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Text(widget.group != null ? 'Cập nhật' : 'Thêm nhóm'),
          ),
        ],
      ),
    );
  }
}

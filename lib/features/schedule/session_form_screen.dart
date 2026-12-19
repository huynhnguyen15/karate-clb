import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/coach_access.dart';
import '../groups/group_provider.dart';
import 'schedule_provider.dart';
import 'session_model.dart';

const _kPresetColors = [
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

class SessionFormScreen extends ConsumerStatefulWidget {
  final SessionModel? session;
  final DateTime? initialDate;
  final bool copying;

  const SessionFormScreen({
    super.key,
    this.session,
    this.initialDate,
    this.copying = false,
  });

  @override
  ConsumerState<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends ConsumerState<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _clubNameCtrl;
  late DateTime _selectedDate;
  TimeOfDay _startTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 9, minute: 0);
  Color _selectedColor = _kPresetColors[0];
  bool _sendToAll = true;
  Set<String> _selectedGroupIds = {};
  bool _isLoading = false;

  bool get _isEditing => widget.session != null && !widget.copying;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    _titleCtrl = TextEditingController(text: s?.title ?? '');
    _locationCtrl = TextEditingController(text: s?.location ?? '');
    _notesCtrl = TextEditingController(text: s?.notes ?? '');
    _clubNameCtrl = TextEditingController(text: s?.clubName ?? '')
      ..addListener(() => setState(() {}));
    _selectedDate = s?.date ?? widget.initialDate ?? DateTime.now();
    if (s != null) {
      _startTime = _parseTime(s.startTime);
      _endTime = _parseTime(s.endTime);
      _selectedColor = s.clubColor;
      _sendToAll = s.groupIds.contains('all');
      _selectedGroupIds = s.groupIds.toSet()..remove('all');
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _clubNameCtrl.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String t) {
    final parts = t.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final now = DateTime.now();
    final repo = ref.read(scheduleRepositoryProvider);

    try {
      final groupIds =
          _sendToAll ? ['all'] : _selectedGroupIds.toList();

      final coachClubId = ref.read(currentUserClubIdProvider);
      final coachRegionId = ref.read(currentUserRegionIdProvider);
      final isCoach = ref.read(isCoachProvider);
      final isAdmin = ref.read(isAdminProvider);

      if (isCoach &&
          _isEditing &&
          !coachCanManageClubId(
            isAdmin: isAdmin,
            isCoach: isCoach,
            selectedClubId: coachClubId,
            resourceClubId: widget.session!.clubId,
          ) &&
          widget.session!.clubId != null) {
        throw StateError('Không có quyền sửa buổi tập của CLB khác');
      }

      if (_isEditing) {
        final updated = widget.session!.copyWith(
          title: _titleCtrl.text.trim(),
          date: _selectedDate,
          startTime: _formatTime(_startTime),
          endTime: _formatTime(_endTime),
          location: _locationCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          clubName: _clubNameCtrl.text.trim(),
          clubColorValue: _selectedColor.toARGB32(),
          groupIds: groupIds,
          clubId: coachClubId ?? widget.session!.clubId,
          regionId: coachRegionId ?? widget.session!.regionId,
        );
        await repo.updateSession(updated);
      } else {
        final newSession = SessionModel(
          id: '',
          title: _titleCtrl.text.trim(),
          date: _selectedDate,
          startTime: _formatTime(_startTime),
          endTime: _formatTime(_endTime),
          location: _locationCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          clubName: _clubNameCtrl.text.trim(),
          clubColorValue: _selectedColor.toARGB32(),
          groupIds: groupIds,
          clubId: isCoach
              ? coachClubId
              : (widget.copying
                  ? widget.session?.clubId ?? coachClubId
                  : coachClubId),
          regionId: isCoach
              ? coachRegionId
              : (widget.copying
                  ? widget.session?.regionId ?? coachRegionId
                  : coachRegionId),
          createdAt: now,
          updatedAt: now,
        );
        await repo.addSession(newSession);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCoach = ref.watch(isCoachProvider);
    final coachClubId = ref.watch(currentUserClubIdProvider);
    final coachClubName = ref.watch(currentUserClubNameProvider);

    // Pre-fill club name for coach when creating a new session
    if (isCoach &&
        !_isEditing &&
        coachClubName != null &&
        coachClubName.isNotEmpty &&
        _clubNameCtrl.text != coachClubName) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _clubNameCtrl.text = coachClubName);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.copying
              ? 'Sao chép buổi tập'
              : _isEditing
                  ? 'Sửa buổi tập'
                  : 'Thêm buổi tập',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên buổi tập *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.fitness_center),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Ngày tập *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Giờ bắt đầu *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time),
                      ),
                      child: Text(_formatTime(_startTime)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickTime(false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Giờ kết thúc *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.access_time_filled),
                      ),
                      child: Text(_formatTime(_endTime)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationCtrl,
              decoration: const InputDecoration(
                labelText: 'Địa điểm *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập địa điểm'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Ghi chú',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _clubNameCtrl,
              readOnly: isCoach,
              decoration: InputDecoration(
                labelText: 'Tên CLB *',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.groups),
                suffixIcon: isCoach
                    ? const Icon(Icons.lock_outline, size: 18)
                    : null,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên CLB' : null,
            ),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Màu CLB',
                border: OutlineInputBorder(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _kPresetColors.map((color) {
                      final isSelected = _selectedColor.toARGB32() == color.toARGB32();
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
                            boxShadow: isSelected
                                ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)]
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
                  const SizedBox(height: 8),
                  // Preview chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _selectedColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _clubNameCtrl.text.isEmpty ? 'Tên CLB' : _clubNameCtrl.text,
                      style: TextStyle(
                        color: _selectedColor.computeLuminance() > 0.4
                            ? Colors.black87
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Hiện cho tất cả nhóm'),
              subtitle: const Text('Tắt để chọn nhóm cụ thể'),
              value: _sendToAll,
              onChanged: (v) => setState(() => _sendToAll = v),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            if (!_sendToAll) ...[
              const SizedBox(height: 8),
              ref.watch(groupsStreamProvider).when(
                loading: () => const CircularProgressIndicator(),
                error: (e, _) => StreamErrorView(error: e),
                data: (groups) {
                  final visibleGroups = isCoach
                      ? groups.where((g) => g.clubId == coachClubId).toList()
                      : groups;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 4),
                        child: Text('Chọn nhóm:',
                            style: Theme.of(context).textTheme.labelLarge),
                      ),
                      ...visibleGroups.map((g) => CheckboxListTile(
                            dense: true,
                            secondary: CircleAvatar(
                              radius: 14,
                              backgroundColor: g.color,
                              child: Text(g.name[0].toUpperCase(),
                                  style: TextStyle(
                                      color: g.textColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold)),
                            ),
                            title: Text(g.name),
                            value: _selectedGroupIds.contains(g.id),
                            onChanged: (_) => setState(() {
                              if (_selectedGroupIds.contains(g.id)) {
                                _selectedGroupIds.remove(g.id);
                              } else {
                                _selectedGroupIds.add(g.id);
                              }
                            }),
                          )),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      widget.copying
                          ? 'Lưu bản sao'
                          : _isEditing
                              ? 'Cập nhật'
                              : 'Thêm buổi tập',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

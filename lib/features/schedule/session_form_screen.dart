import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/stream_error_view.dart';
import '../auth/auth_provider.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import '../groups/group_provider.dart';
import 'schedule_provider.dart';
import 'session_model.dart';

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
  late DateTime _selectedDate;
  late SessionType _type;
  TimeOfDay _startTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 9, minute: 0);
  String? _selectedClubId;
  bool _sendToAll = true;
  Set<String> _selectedGroupIds = {};
  bool _isLoading = false;
  bool _didInitClub = false;

  bool get _isEditing => widget.session != null && !widget.copying;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    _titleCtrl = TextEditingController(text: s?.title ?? '');
    _locationCtrl = TextEditingController(text: s?.location ?? '');
    _notesCtrl = TextEditingController(text: s?.notes ?? '');
    _selectedDate = s?.date ?? widget.initialDate ?? DateTime.now();
    _type = s?.type ?? ref.read(selectedSessionTypeProvider);
    if (s != null) {
      _startTime = _parseTime(s.startTime);
      _endTime = _parseTime(s.endTime);
      _sendToAll = s.groupIds.contains('all');
      _selectedGroupIds = s.groupIds.toSet()..remove('all');
      final clubId = s.clubId;
      if (clubId != null && clubId.isNotEmpty) {
        _selectedClubId = clubId;
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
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

  List<ClubModel> _availableClubs({
    required bool isAdmin,
    required bool isCoach,
  }) {
    if (isAdmin) {
      return ref.read(clubsStreamProvider).valueOrNull ?? const <ClubModel>[];
    }
    if (isCoach) {
      return ref.read(coachClubsProvider);
    }
    return const [];
  }

  ClubModel? _clubById(List<ClubModel> clubs, String? id) {
    if (id == null || id.isEmpty) return null;
    for (final club in clubs) {
      if (club.id == id) return club;
    }
    return null;
  }

  String? _effectiveClubId({
    required bool isCoach,
    required List<ClubModel> clubs,
  }) {
    if (isCoach && clubs.length == 1) return clubs.first.id;
    if (_selectedClubId != null &&
        _clubById(clubs, _selectedClubId) != null) {
      return _selectedClubId;
    }
    return null;
  }

  void _ensureClubSelection({
    required List<ClubModel> clubs,
  }) {
    if (clubs.isEmpty || _didInitClub) return;
    _didInitClub = true;
    if (_selectedClubId != null &&
        _clubById(clubs, _selectedClubId) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedClubId = null);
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

      final isCoach = ref.read(isCoachProvider);
      final isAdmin = ref.read(isAdminProvider);
      final clubs = _availableClubs(isAdmin: isAdmin, isCoach: isCoach);
      final selectedClub = _clubById(
        clubs,
        _effectiveClubId(isCoach: isCoach, clubs: clubs),
      );
      if (selectedClub == null) {
        throw StateError('Vui lòng chọn câu lạc bộ');
      }

      if (isCoach && _isEditing) {
        final resourceClubId = widget.session!.clubId;
        final canEdit = resourceClubId == null ||
            resourceClubId.isEmpty ||
            clubs.any((club) => club.id == resourceClubId);
        if (!canEdit) {
          throw StateError('Không có quyền sửa buổi tập của CLB khác');
        }
      }

      if (_isEditing) {
        final updated = widget.session!.copyWith(
          title: _titleCtrl.text.trim(),
          type: _type,
          date: _selectedDate,
          startTime: _formatTime(_startTime),
          endTime: _formatTime(_endTime),
          location: _locationCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          clubName: selectedClub.name,
          clubColorValue: selectedClub.color.toARGB32(),
          groupIds: groupIds,
          clubId: selectedClub.id,
          regionId: selectedClub.regionId,
        );
        await repo.updateSession(updated);
      } else {
        final newSession = SessionModel(
          id: '',
          title: _titleCtrl.text.trim(),
          type: _type,
          date: _selectedDate,
          startTime: _formatTime(_startTime),
          endTime: _formatTime(_endTime),
          location: _locationCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          clubName: selectedClub.name,
          clubColorValue: selectedClub.color.toARGB32(),
          groupIds: groupIds,
          clubId: selectedClub.id,
          regionId: selectedClub.regionId,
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
    final isAdmin = ref.watch(isAdminProvider);
    final clubsAsync = ref.watch(clubsStreamProvider);
    final coachClubs = ref.watch(coachClubsProvider);
    final clubs = isAdmin
        ? (clubsAsync.valueOrNull ?? const <ClubModel>[])
        : (isCoach ? coachClubs : const <ClubModel>[]);
    final lockClub = isCoach && clubs.length == 1;
    _ensureClubSelection(clubs: clubs);

    final dropdownClubId = _effectiveClubId(isCoach: isCoach, clubs: clubs);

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
            DropdownButtonFormField<SessionType>(
              key: const ValueKey('session-type-dropdown'),
              initialValue: _type,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Loại buổi tập *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sports_martial_arts),
              ),
              items: [
                for (final type in SessionType.values)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              onChanged: (type) {
                if (type != null) setState(() => _type = type);
              },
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
            if (isAdmin && clubsAsync.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (isAdmin && clubsAsync.hasError)
              StreamErrorView(error: clubsAsync.error!)
            else
              DropdownButtonFormField<String>(
                key: const ValueKey('session-club-dropdown'),
                initialValue: dropdownClubId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Câu lạc bộ *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.groups),
                ),
                icon: lockClub
                    ? const Icon(Icons.lock_outline, size: 18)
                    : null,
                items: clubs
                    .map(
                      (club) => DropdownMenuItem<String>(
                        value: club.id,
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: club.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                club.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: lockClub
                    ? null
                    : (id) => setState(() => _selectedClubId = id),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Vui lòng chọn câu lạc bộ' : null,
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
                      ? groups
                          .where((g) => g.clubId == dropdownClubId)
                          .toList()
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

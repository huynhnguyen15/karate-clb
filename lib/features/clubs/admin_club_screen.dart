import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';
import '../auth/auth_repository.dart';
import 'chiho_constants.dart';
import 'club_model.dart';
import 'club_provider.dart';

class AdminClubScreen extends ConsumerStatefulWidget {
  const AdminClubScreen({super.key});

  @override
  ConsumerState<AdminClubScreen> createState() => _AdminClubScreenState();
}

class _AdminClubScreenState extends ConsumerState<AdminClubScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clubNameCtrl = TextEditingController();
  final _coachEmailCtrl = TextEditingController();
  final _coachNameCtrl = TextEditingController();
  Map<String, String>? _selectedChiho;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedChiho = kChihoList.firstWhere((c) => c['id'] == 'kanto');
  }

  @override
  void dispose() {
    _clubNameCtrl.dispose();
    _coachEmailCtrl.dispose();
    _coachNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedChiho == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn khu vực')),
      );
      return;
    }
    setState(() => _isLoading = true);
    FirebaseApp? secondaryApp;
    try {
      final coachEmail = _coachEmailCtrl.text.trim();
      secondaryApp = await Firebase.initializeApp(
        name: 'secondary_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: coachEmail,
        password: _randomPassword(),
      );
      final coachUid = cred.user!.uid;
      await secondaryAuth.sendPasswordResetEmail(email: coachEmail);

      final club = ClubModel(
        id: '',
        name: _clubNameCtrl.text.trim(),
        regionId: _selectedChiho!['id']!,
        regionName: _selectedChiho!['name']!,
        coachEmail: coachEmail,
        coachName: _coachNameCtrl.text.trim(),
        coachUid: coachUid,
        createdAt: DateTime.now(),
      );
      final clubId = await ref.read(clubRepositoryProvider).addClub(club);

      // Save coach's user profile so they get role 'coach' on login
      await AuthRepository().saveUserProfile(coachUid, {
        'role': 'coach',
        'clubId': clubId,
        'clubName': _clubNameCtrl.text.trim(),
        'regionId': _selectedChiho!['id']!,
        'regionName': _selectedChiho!['name']!,
        'coachName': _coachNameCtrl.text.trim(),
        'coachEmail': coachEmail,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });

      _formKey.currentState!.reset();
      _clubNameCtrl.clear();
      _coachEmailCtrl.clear();
      _coachNameCtrl.clear();
      setState(() => _selectedChiho = null);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã gửi email đặt mật khẩu cho HLV'),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        final msg = e.code == 'email-already-in-use'
            ? 'Email HLV đã được sử dụng'
            : 'Lỗi tạo tài khoản: ${e.message}';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      final app = secondaryApp;
      if (app != null) {
        try {
          await app.delete();
        } catch (error, stackTrace) {
          debugPrint(
            'Secondary Firebase app delete failed: $error\n$stackTrace',
          );
        }
      }
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showEditSheet(ClubModel club) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _ClubEditSheet(club: club),
    );
  }

  Future<void> _confirmDeleteClub(ClubModel club) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa câu lạc bộ?'),
        content: Text('Xóa CLB "${club.name}"? Hành động này không thể hoàn tác.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red[400]),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(clubRepositoryProvider).deleteClub(club.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa câu lạc bộ')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(clubsStreamProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý Câu lạc bộ')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Form tạo CLB ────────────────────────────────────────────────
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Tạo câu lạc bộ mới',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<Map<String, String>>(
                      initialValue: _selectedChiho,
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
                      onChanged: (val) => setState(() => _selectedChiho = val),
                      validator: (val) => val == null ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _clubNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên câu lạc bộ *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.sports_martial_arts),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _coachEmailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email HLV *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Bắt buộc';
                        if (!v.contains('@')) return 'Email không hợp lệ';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _coachNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên HLV *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Tạo câu lạc bộ'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Header danh sách ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Danh sách câu lạc bộ',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // ── Danh sách CLB ───────────────────────────────────────────────
          Expanded(
            child: clubsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Lỗi: $e')),
              data: (clubs) => clubs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sports_martial_arts,
                              size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text('Chưa có câu lạc bộ nào',
                              style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: clubs.length,
                      itemBuilder: (context, i) {
                        final club = clubs[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            child: Text(
                              club.name[0].toUpperCase(),
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(club.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(club.coachName),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _RegionChip(club.regionName),
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _showEditSheet(club),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: () => _confirmDeleteClub(club),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubEditSheet extends ConsumerStatefulWidget {
  final ClubModel club;
  const _ClubEditSheet({required this.club});

  @override
  ConsumerState<_ClubEditSheet> createState() => _ClubEditSheetState();
}

class _ClubEditSheetState extends ConsumerState<_ClubEditSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _coachNameCtrl;
  Map<String, String>? _selectedChiho;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.club.name);
    _coachNameCtrl = TextEditingController(text: widget.club.coachName);
    _selectedChiho = kChihoList.firstWhere(
      (c) => c['id'] == widget.club.regionId,
      orElse: () => kChihoList.first,
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _coachNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty || _coachNameCtrl.text.trim().isEmpty) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      final updated = widget.club.copyWith(
        name: _nameCtrl.text.trim(),
        regionId: _selectedChiho!['id'],
        regionName: _selectedChiho!['name'],
        coachName: _coachNameCtrl.text.trim(),
      );
      await ref.read(clubRepositoryProvider).updateClub(updated);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật thành công')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Sửa câu lạc bộ',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          DropdownButtonFormField<Map<String, String>>(
            initialValue: _selectedChiho,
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
            onChanged: (val) => setState(() => _selectedChiho = val),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Tên câu lạc bộ *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.sports_martial_arts),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _coachNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Tên HLV *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Email HLV',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.lock_outline),
            ),
            child: Text(
              widget.club.coachEmail,
              style: TextStyle(color: Colors.grey.shade600),
            ),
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
                : const Text('Cập nhật'),
          ),
        ],
      ),
    );
  }
}

String _randomPassword({int length = 24}) {
  const chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  final random = Random.secure();
  return List.generate(
    length,
    (_) => chars[random.nextInt(chars.length)],
  ).join();
}

class _RegionChip extends StatelessWidget {
  final String label;
  const _RegionChip(this.label);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

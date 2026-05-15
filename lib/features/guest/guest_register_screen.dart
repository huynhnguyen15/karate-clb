import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../clubs/club_member_model.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import 'guest_user_model.dart';
import 'guest_user_repository.dart';

final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[a-zA-Z]{2,}$');
final _vnPhoneRegex = RegExp(r'^(0[35789]\d{8})$');

class GuestRegisterScreen extends ConsumerStatefulWidget {
  const GuestRegisterScreen({super.key});

  @override
  ConsumerState<GuestRegisterScreen> createState() =>
      _GuestRegisterScreenState();
}

class _GuestRegisterScreenState extends ConsumerState<GuestRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _visaCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  DateTime? _visaExpiredDate;
  GuestTrainingPurpose _purpose = GuestTrainingPurpose.fitness;
  GuestTrainingExperience _experience = GuestTrainingExperience.lessThan6m;
  String? _selectedRegionId;
  ClubModel? _selectedClub;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _visaCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVisaDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year + 1),
      firstDate: now,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _visaExpiredDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_visaExpiredDate == null) {
      _showError('Vui lòng chọn thời hạn visa');
      return;
    }
    if (_selectedClub == null) {
      _showError('Vui lòng chọn câu lạc bộ');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final club = _selectedClub!;
      final email = _emailCtrl.text.trim();
      final fullName = _nameCtrl.text.trim();
      final now = DateTime.now();

      // 1. Create Firebase Auth account
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: _passCtrl.text,
      );
      final uid = credential.user!.uid;

      // 2. Create Firestore user document
      await GuestUserRepository().createUser(
        GuestUserModel(
          id: uid,
          fullName: fullName,
          email: email,
          phoneNumber: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          visa: _visaCtrl.text.trim(),
          visaExpiredDate: _visaExpiredDate!,
          trainingPurpose: _purpose,
          trainingExperience: _experience,
          role: 'member_user',
          createdAt: now,
          clubId: club.id,
          clubName: club.name,
          regionId: club.regionId,
          regionName: club.regionName,
        ),
      );

      // 3. Create club-member record
      await ref.read(clubMemberRepositoryProvider).addMember(
            ClubMemberModel(
              id: '',
              clubId: club.id,
              clubName: club.name,
              regionId: club.regionId,
              regionName: club.regionName,
              userId: uid,
              memberName: fullName,
              memberEmail: email,
              status: 'pending',
              joinedAt: now,
            ),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đăng ký thành công! Chào mừng bạn đến CLB.'),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/guest/schedules');
      }
    } on FirebaseAuthException catch (e) {
      final msg = switch (e.code) {
        'email-already-in-use' => 'Email này đã được sử dụng',
        'weak-password' => 'Mật khẩu quá yếu (tối thiểu 6 ký tự)',
        'invalid-email' => 'Email không hợp lệ',
        _ => 'Lỗi: ${e.message}',
      };
      if (mounted) _showError(msg);
    } catch (e) {
      if (mounted) _showError('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(clubsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký thành viên')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(Icons.sports_martial_arts,
                      size: 52, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('Tạo tài khoản',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Điền thông tin để đăng ký thành viên',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey.shade600)),
                ],
              ),
            ),

            _SectionLabel('Thông tin cá nhân'),
            const SizedBox(height: 12),

            // Họ tên
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Họ và tên *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập họ tên'
                  : null,
            ),
            const SizedBox(height: 16),

            // Email
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
                hintText: 'example@email.com',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Vui lòng nhập email';
                }
                if (!_emailRegex.hasMatch(v.trim())) {
                  return 'Email không đúng định dạng';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // SĐT
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone_outlined),
                hintText: '09x xxxx xxxx',
                helperText: 'Số điện thoại Việt Nam 10 chữ số',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Vui lòng nhập số điện thoại';
                }
                final digits = v.trim().replaceAll(RegExp(r'\s'), '');
                if (!_vnPhoneRegex.hasMatch(digits)) {
                  return 'SĐT không hợp lệ (VD: 0912345678)';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Địa chỉ
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập địa chỉ'
                  : null,
            ),
            const SizedBox(height: 24),

            _SectionLabel('Câu lạc bộ'),
            const SizedBox(height: 12),

            // Khu vực
            clubsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Không tải được danh sách CLB: $e'),
              data: (clubs) {
                // Derive unique regions from available clubs
                final regionMap = <String, String>{};
                for (final c in clubs) {
                  regionMap[c.regionId] = c.regionName;
                }
                final regions = regionMap.entries.toList()
                  ..sort((a, b) => a.value.compareTo(b.value));

                final filteredClubs = _selectedRegionId == null
                    ? <ClubModel>[]
                    : clubs
                        .where((c) => c.regionId == _selectedRegionId)
                        .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRegionId,
                      decoration: const InputDecoration(
                        labelText: 'Khu vực *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      items: regions
                          .map((e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() {
                        _selectedRegionId = val;
                        _selectedClub = null;
                      }),
                      validator: (v) =>
                          v == null ? 'Vui lòng chọn khu vực' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<ClubModel>(
                      initialValue: _selectedClub,
                      decoration: const InputDecoration(
                        labelText: 'Câu lạc bộ *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.sports_martial_arts),
                      ),
                      items: filteredClubs
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.name),
                              ))
                          .toList(),
                      onChanged: _selectedRegionId == null
                          ? null
                          : (val) => setState(() => _selectedClub = val),
                      validator: (v) =>
                          v == null ? 'Vui lòng chọn câu lạc bộ' : null,
                      hint: Text(
                        _selectedRegionId == null
                            ? 'Chọn khu vực trước'
                            : filteredClubs.isEmpty
                                ? 'Không có CLB trong khu vực này'
                                : 'Chọn câu lạc bộ',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            _SectionLabel('Thông tin Visa'),
            const SizedBox(height: 12),

            // Visa
            TextFormField(
              controller: _visaCtrl,
              decoration: const InputDecoration(
                labelText: 'Visa *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.credit_card_outlined),
                hintText: 'VD: Visa 500, PR...',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập loại visa'
                  : null,
            ),
            const SizedBox(height: 16),

            // Thời hạn visa
            InkWell(
              onTap: _pickVisaDate,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Thời hạn đến *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.event_available_outlined),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _visaExpiredDate == null
                            ? 'Chọn ngày hết hạn'
                            : DateFormat('dd/MM/yyyy')
                                .format(_visaExpiredDate!),
                        style: TextStyle(
                          color: _visaExpiredDate == null
                              ? Colors.grey.shade500
                              : null,
                        ),
                      ),
                    ),
                    const Icon(Icons.calendar_today_outlined, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            _SectionLabel('Kinh nghiệm tập luyện'),
            const SizedBox(height: 12),

            // Mục đích tập luyện
            DropdownButtonFormField<GuestTrainingPurpose>(
              initialValue: _purpose,
              decoration: const InputDecoration(
                labelText: 'Mục đích tập luyện *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: GuestTrainingPurpose.values
                  .map((p) => DropdownMenuItem(
                        value: p,
                        child: Text(p.label),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _purpose = v!),
            ),
            const SizedBox(height: 16),

            // Thời gian đã tập luyện
            DropdownButtonFormField<GuestTrainingExperience>(
              initialValue: _experience,
              decoration: const InputDecoration(
                labelText: 'Thời gian đã tập luyện *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer_outlined),
              ),
              items: GuestTrainingExperience.values
                  .map((e) => DropdownMenuItem(
                        value: e,
                        child: Text(e.label),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _experience = v!),
            ),
            const SizedBox(height: 24),

            _SectionLabel('Tạo mật khẩu'),
            const SizedBox(height: 12),

            // Mật khẩu
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscurePass,
              decoration: InputDecoration(
                labelText: 'Mật khẩu *',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePass
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () =>
                      setState(() => _obscurePass = !_obscurePass),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Mật khẩu tối thiểu 6 ký tự'
                  : null,
            ),
            const SizedBox(height: 16),

            // Xác nhận mật khẩu
            TextFormField(
              controller: _confirmPassCtrl,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: 'Xác nhận mật khẩu *',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              validator: (v) => v != _passCtrl.text
                  ? 'Mật khẩu xác nhận không khớp'
                  : null,
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _isLoading ? null : _submit,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.how_to_reg),
              label: const Text('Tạo tài khoản'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider()),
      ],
    );
  }
}

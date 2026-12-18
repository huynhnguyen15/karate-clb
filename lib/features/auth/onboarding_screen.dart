import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../clubs/club_member_model.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import '../guest/guest_user_model.dart';
import '../guest/guest_user_repository.dart';
import '../../shared/widgets/dojo_mark.dart';
import 'auth_provider.dart';

final _emailRegex = RegExp(r'^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$');
final _jpPhoneRegex = RegExp(r'^\d{11}$');

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  DateTime? _visaExpiredDate;
  String? _selectedVisa;
  GuestTrainingPurpose _purpose = GuestTrainingPurpose.fitness;
  GuestTrainingExperience _experience = GuestTrainingExperience.lessThan6m;
  String? _selectedRegionId;
  ClubModel? _selectedClub;
  bool _isLoading = false;
  bool _defaultsSet = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _nameCtrl.text = user?.displayName?.trim() ?? '';
    _emailCtrl.text = user?.email?.trim() ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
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

  Future<void> _signOut() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) context.go('/login');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedVisa == null) {
      _showError('Vui lòng chọn loại visa');
      return;
    }
    if (_visaExpiredDate == null) {
      _showError('Vui lòng chọn thời hạn visa');
      return;
    }
    if (_selectedClub == null) {
      _showError('Vui lòng chọn câu lạc bộ');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final club = _selectedClub!;
      final email = _emailCtrl.text.trim();
      final fullName = _nameCtrl.text.trim();
      final now = DateTime.now();

      final existing =
          await ref.read(clubMemberRepositoryProvider).findByEmail(email);
      if (existing != null) {
        await ref.read(authRepositoryProvider).signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Email này đã có hồ sơ. Hãy đăng nhập bằng mật khẩu.'),
            ),
          );
          context.go('/login');
        }
        return;
      }

      await GuestUserRepository().createUser(
        GuestUserModel(
          id: user.uid,
          fullName: fullName,
          email: email,
          phoneNumber: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          visa: _selectedVisa!,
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

      await ref.read(clubMemberRepositoryProvider).addMember(
            ClubMemberModel(
              id: '',
              clubId: club.id,
              clubName: club.name,
              regionId: club.regionId,
              regionName: club.regionName,
              userId: user.uid,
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
        context.go('/');
      }
    } catch (e) {
      _showError('Lỗi: $e');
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
      appBar: AppBar(
        title: const Text('Hoàn tất hồ sơ'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _signOut,
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  const DojoMark(patchSize: 56, beltWidth: 96),
                  const SizedBox(height: 12),
                  Text('Hoàn tất đăng ký',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Điền thông tin để đăng ký thành viên',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey.shade600)),
                ],
              ),
            ),

            const _SectionLabel('Thông tin cá nhân'),
            const SizedBox(height: 12),

            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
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

            TextFormField(
              controller: _emailCtrl,
              readOnly: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: const InputDecoration(
                labelText: 'Email *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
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

            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              decoration: const InputDecoration(
                labelText: 'Số điện thoại *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone_outlined),
                hintText: '09012345678',
                helperText: 'Số điện thoại Nhật 11 chữ số',
                counterText: '',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Vui lòng nhập số điện thoại';
                }
                if (!_jpPhoneRegex.hasMatch(v.trim())) {
                  return 'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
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

            const _SectionLabel('Câu lạc bộ'),
            const SizedBox(height: 12),

            clubsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Không tải được danh sách CLB: $e'),
              data: (clubs) {
                if (!_defaultsSet && clubs.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    final akabane = clubs.firstWhere(
                      (c) =>
                          c.regionId == 'kanto' &&
                          c.name.toLowerCase().contains('akabane'),
                      orElse: () => clubs.firstWhere(
                        (c) => c.regionId == 'kanto',
                        orElse: () => clubs.first,
                      ),
                    );
                    setState(() {
                      _defaultsSet = true;
                      _selectedRegionId = akabane.regionId;
                      _selectedClub = akabane;
                    });
                  });
                }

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

            const _SectionLabel('Thông tin Visa'),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              initialValue: _selectedVisa,
              decoration: const InputDecoration(
                labelText: 'Loại visa *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.credit_card_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'Du học sinh', child: Text('Du học sinh')),
                DropdownMenuItem(value: 'Kĩ sư', child: Text('Kĩ sư')),
                DropdownMenuItem(value: 'Thực tập sinh', child: Text('Thực tập sinh')),
                DropdownMenuItem(value: 'Gino', child: Text('Gino')),
                DropdownMenuItem(value: 'Vĩnh trú', child: Text('Vĩnh trú')),
              ],
              onChanged: (v) => setState(() => _selectedVisa = v),
              validator: (v) => v == null ? 'Vui lòng chọn loại visa' : null,
            ),
            const SizedBox(height: 16),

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

            const _SectionLabel('Kinh nghiệm tập luyện'),
            const SizedBox(height: 12),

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
              label: const Text('Hoàn tất đăng ký'),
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

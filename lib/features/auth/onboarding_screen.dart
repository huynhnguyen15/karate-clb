import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../clubs/club_provider.dart';
import '../guest/guest_user_model.dart';
import '../guest/guest_user_repository.dart';
import '../../shared/widgets/dojo_mark.dart';
import 'account_profile_form.dart';
import 'auth_provider.dart';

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
  bool _isLoading = false;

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
      if (mounted) context.go('/logged-out');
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

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
      return;
    }

    setState(() => _isLoading = true);
    try {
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
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tạo tài khoản thành công.'),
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
                  Text('Điền thông tin tài khoản. Bạn có thể đăng ký vào CLB sau.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey.shade600)),
                ],
              ),
            ),
            AccountProfileFormFields(
              nameCtrl: _nameCtrl,
              emailCtrl: _emailCtrl,
              phoneCtrl: _phoneCtrl,
              addressCtrl: _addressCtrl,
              emailReadOnly: true,
              selectedVisa: _selectedVisa,
              visaExpiredDate: _visaExpiredDate,
              purpose: _purpose,
              experience: _experience,
              onVisaChanged: (v) => setState(() => _selectedVisa = v),
              onPickVisaDate: _pickVisaDate,
              onPurposeChanged: (v) => setState(() => _purpose = v),
              onExperienceChanged: (v) => setState(() => _experience = v),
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

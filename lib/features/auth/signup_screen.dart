import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/app_shell.dart';
import '../clubs/club_join_request.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import '../clubs/optional_club_picker.dart';
import '../guest/guest_user_model.dart';
import '../guest/guest_user_repository.dart';
import 'account_profile_form.dart';
import 'auth_provider.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  DateTime? _visaExpiredDate;
  String? _selectedVisa;
  GuestTrainingPurpose? _purpose;
  GuestTrainingExperience? _experience;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _joinClubNow = true;
  String? _selectedRegionId;
  ClubModel? _selectedClub;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVisaDate() async {
    final picked = await pickAccountVisaDate(
      context,
      current: _visaExpiredDate,
    );
    if (picked != null) setState(() => _visaExpiredDate = picked);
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
    final clubError = validateOptionalClubJoin(
      joinNow: _joinClubNow,
      club: _selectedClub,
    );
    if (clubError != null) {
      _showError(clubError);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final email = _emailCtrl.text.trim();
      final fullName = _nameCtrl.text.trim();
      final now = DateTime.now();

      final uid = await ref
          .read(authRepositoryProvider)
          .signUp(email, _passCtrl.text);

      await GuestUserRepository().createUser(
        GuestUserModel(
          id: uid,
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

      final joinResult = await joinClubAfterAccountCreated(
        joinNow: _joinClubNow,
        club: _selectedClub,
        store: ref.read(clubMemberRepositoryProvider),
        userId: uid,
        memberName: fullName,
        memberEmail: email,
      );

      if (mounted) {
        _showAccountCreatedSnackBar(joinResult);
        context.go('/');
      }
    } on FirebaseAuthException catch (e) {
      final msg = switch (e.code) {
        'email-already-in-use' => 'Email này đã được sử dụng',
        'weak-password' => 'Mật khẩu quá yếu (tối thiểu 6 ký tự)',
        'invalid-email' => 'Email không hợp lệ',
        _ => 'Lỗi: ${e.message}',
      };
      _showError(msg);
    } catch (e) {
      _showError('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAccountCreatedSnackBar(AfterSignupClubJoinResult result) {
    final messenger = ScaffoldMessenger.of(context);
    switch (result.status) {
      case AfterSignupClubJoinStatus.skipped:
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Tạo tài khoản thành công.'),
            backgroundColor: Colors.green,
          ),
        );
      case AfterSignupClubJoinStatus.joined:
        messenger.showSnackBar(
          SnackBar(
            content: Text(signupClubJoinSuccessMessage(result.clubName ?? '')),
            backgroundColor: Colors.green,
          ),
        );
      case AfterSignupClubJoinStatus.failed:
        messenger.showSnackBar(
          const SnackBar(content: Text(kSignupClubJoinFailedMessage)),
        );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký tài khoản')),
      body: FormWidthLimit(
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AccountProfileFormFields(
              nameCtrl: _nameCtrl,
              emailCtrl: _emailCtrl,
              phoneCtrl: _phoneCtrl,
              addressCtrl: _addressCtrl,
              passwordCtrl: _passCtrl,
              confirmPasswordCtrl: _confirmPassCtrl,
              includePassword: true,
              obscurePassword: _obscurePass,
              obscureConfirm: _obscureConfirm,
              onToggleObscurePassword: () =>
                  setState(() => _obscurePass = !_obscurePass),
              onToggleObscureConfirm: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              selectedVisa: _selectedVisa,
              visaExpiredDate: _visaExpiredDate,
              purpose: _purpose,
              experience: _experience,
              onVisaChanged: (v) => setState(() => _selectedVisa = v),
              onPickVisaDate: _pickVisaDate,
              onPurposeChanged: (v) => setState(() => _purpose = v),
              onExperienceChanged: (v) => setState(() => _experience = v),
            ),
            const SizedBox(height: 24),
            OptionalClubPicker(
              joinNow: _joinClubNow,
              selectedRegionId: _selectedRegionId,
              selectedClub: _selectedClub,
              onJoinNowChanged: (v) => setState(() => _joinClubNow = v),
              onRegionChanged: (v) => setState(() => _selectedRegionId = v),
              onClubChanged: (v) => setState(() => _selectedClub = v),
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
                  : const Icon(Icons.person_add_alt_1),
              label: const Text('Tạo tài khoản'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _isLoading ? null : () => context.go('/login'),
              child: const Text('Đã có tài khoản? Đăng nhập'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      ),
    );
  }
}

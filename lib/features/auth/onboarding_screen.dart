import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../clubs/club_join_request.dart';
import '../clubs/club_model.dart';
import '../clubs/club_provider.dart';
import '../clubs/optional_club_picker.dart';
import '../guest/guest_user_model.dart';
import '../guest/guest_user_repository.dart';
import '../../shared/firestore_error.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/club_logo.dart';
import 'account_profile_form.dart';
import 'auth_provider.dart';
import 'sign_out.dart';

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
  GuestTrainingPurpose? _purpose;
  GuestTrainingExperience? _experience;
  bool _isLoading = false;
  bool _joinClubNow = true;
  String? _selectedRegionId;
  ClubModel? _selectedClub;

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
    final picked = await pickAccountVisaDate(
      context,
      current: _visaExpiredDate,
    );
    if (picked != null) setState(() => _visaExpiredDate = picked);
  }

  Future<void> _signOut() async {
    setState(() => _isLoading = true);
    try {
      await signOutAndShowLoggedOut(
        ref: ref,
        router: GoRouter.of(context),
      );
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
    final clubError = validateOptionalClubJoin(
      joinNow: _joinClubNow,
      club: _selectedClub,
    );
    if (clubError != null) {
      _showError(clubError);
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

      final joinResult = await joinClubAfterAccountCreated(
        joinNow: _joinClubNow,
        club: _selectedClub,
        store: ref.read(clubMemberRepositoryProvider),
        userId: user.uid,
        memberName: fullName,
        memberEmail: email,
      );

      if (mounted) {
        _showAccountCreatedSnackBar(joinResult);
        context.go('/');
      }
    } catch (e) {
      _showError(friendlyFirestoreError(e));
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
      body: FormWidthLimit(
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  const ClubLogo(height: 96, patchSize: 56, beltWidth: 96),
                  const SizedBox(height: 12),
                  Text('Hoàn tất đăng ký',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Điền thông tin tài khoản. Có thể đăng ký vào CLB ngay hoặc sau.',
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
                  : const Icon(Icons.how_to_reg),
              label: const Text('Hoàn tất đăng ký'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      ),
    );
  }
}

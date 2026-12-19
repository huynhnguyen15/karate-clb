import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shared/firestore_error.dart';
import '../../shared/widgets/app_drawer.dart';
import '../auth/account_profile_form.dart';
import '../auth/auth_provider.dart';
import 'club_member_model.dart';
import 'club_model.dart';
import 'club_picker_fields.dart';
import 'club_provider.dart';

class ClubJoinScreen extends ConsumerStatefulWidget {
  const ClubJoinScreen({super.key});

  @override
  ConsumerState<ClubJoinScreen> createState() => _ClubJoinScreenState();
}

class _ClubJoinScreenState extends ConsumerState<ClubJoinScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedRegionId;
  ClubModel? _selectedClub;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClub == null) {
      _showError('Vui lòng chọn câu lạc bộ');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (user == null || profile == null) {
      _showError('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(clubMemberRepositoryProvider);
      final existing = await repo.findByUserId(user.uid);
      if (existing != null &&
          (existing.status == 'pending' || existing.status == 'active')) {
        _showError(existing.status == 'pending'
            ? 'Bạn đã gửi đăng ký và đang chờ duyệt.'
            : 'Bạn đã là thành viên câu lạc bộ.');
        return;
      }

      final email = (profile['email'] as String?)?.trim().isNotEmpty == true
          ? (profile['email'] as String).trim()
          : (user.email ?? '');
      final byEmail = await repo.findByEmail(email);
      if (byEmail != null &&
          (byEmail.status == 'pending' || byEmail.status == 'active')) {
        _showError('Email này đã có hồ sơ câu lạc bộ.');
        return;
      }

      final club = _selectedClub!;
      final fullName = (profile['fullName'] as String?)?.trim().isNotEmpty == true
          ? (profile['fullName'] as String).trim()
          : (user.displayName ?? '');

      await repo.addMember(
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
          joinedAt: DateTime.now(),
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã gửi đăng ký vào ${club.name}. Chờ HLV duyệt.'),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/');
      }
    } catch (e) {
      _showError(friendlyFirestoreError(e));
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
    final membership = ref.watch(effectiveClubMembershipProvider);
    final theme = Theme.of(context);

    if (membership.hasRecord) {
      final pending = membership.isPending;
      return Scaffold(
        appBar: AppBar(title: const Text('Đăng ký vào CLB')),
        drawer: const AppDrawer(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  pending ? Icons.hourglass_top : Icons.check_circle_outline,
                  size: 56,
                  color: pending ? Colors.orange.shade700 : Colors.green,
                ),
                const SizedBox(height: 16),
                Text(
                  pending
                      ? 'Chờ duyệt: ${membership.clubName ?? 'câu lạc bộ'}'
                      : 'Bạn đã vào câu lạc bộ',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Về trang chủ'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký vào CLB')),
      drawer: const AppDrawer(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Chọn câu lạc bộ bạn muốn tham gia. Hồ sơ sẽ chờ huấn luyện viên duyệt.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            const AccountSectionLabel('Câu lạc bộ'),
            const SizedBox(height: 12),
            ClubPickerFields(
              selectedRegionId: _selectedRegionId,
              selectedClub: _selectedClub,
              onRegionChanged: (val) => setState(() => _selectedRegionId = val),
              onClubChanged: (val) => setState(() => _selectedClub = val),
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
              label: const Text('Gửi đăng ký'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }
}

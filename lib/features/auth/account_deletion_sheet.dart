import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../clubs/club_provider.dart';
import '../groups/group_provider.dart';
import 'account_deletion.dart';
import 'auth_provider.dart';

Future<void> showAccountDeletionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required bool isCoach,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: !ref.read(accountDeletionInProgressProvider),
    enableDrag: !ref.read(accountDeletionInProgressProvider),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => AccountDeletionSheet(isCoach: isCoach),
  );
}

class AccountDeletionSheet extends ConsumerStatefulWidget {
  final bool isCoach;

  const AccountDeletionSheet({super.key, required this.isCoach});

  @override
  ConsumerState<AccountDeletionSheet> createState() =>
      _AccountDeletionSheetState();
}

class _AccountDeletionSheetState extends ConsumerState<AccountDeletionSheet> {
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) {
      setState(() => _error = 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
      return;
    }
    final hasPassword = ref.read(hasPasswordLoginProvider);
    final hasGoogle = ref.read(hasGoogleLoginProvider);
    if (hasPassword && _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập mật khẩu để xác nhận.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    ref.read(accountDeletionInProgressProvider.notifier).state = true;

    final auth = ref.read(authRepositoryProvider);
    final groups = ref.read(groupRepositoryProvider);
    final members = ref.read(clubMemberRepositoryProvider);
    final router = GoRouter.of(context);

    try {
      final service = AccountDeletionService(
        AccountDeletionActions(
          reauthenticate: () async {
            if (hasPassword) {
              await auth.reauthenticateWithPassword(_passwordCtrl.text);
              return;
            }
            if (hasGoogle) {
              final ok = await auth.reauthenticateWithGoogle();
              if (!ok) {
                throw const AccountDeletionException(
                  AccountDeletionStep.reauth,
                  'Bạn đã huỷ xác thực Google.',
                );
              }
              return;
            }
            throw const AccountDeletionException(
              AccountDeletionStep.reauth,
              'Không xác thực lại được. Hãy đăng nhập lại.',
            );
          },
          removeUidFromGroups: groups.removeUidFromAllGroups,
          deleteOwnClubMembers: members.deleteOwnMemberships,
          deleteUserProfile: auth.deleteUserProfile,
          deleteAuthUser: auth.deleteAuthUser,
        ),
      );
      await service.run(uid);
      if (!mounted) return;
      Navigator.of(context).pop();
      router.go('/logged-out');
      ref.read(accountDeletionInProgressProvider.notifier).state = false;
    } on AccountDeletionException catch (e) {
      if (e.step == AccountDeletionStep.reauth) {
        ref.read(accountDeletionInProgressProvider.notifier).state = false;
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _friendly(e);
        });
      }
    } on FirebaseAuthException catch (e) {
      ref.read(accountDeletionInProgressProvider.notifier).state = false;
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _authError(e);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Không xoá được tài khoản. Bấm lại để chạy tiếp.';
        });
      }
    }
  }

  String _friendly(AccountDeletionException e) {
    if (e.step == AccountDeletionStep.reauth) {
      final text = e.message.toLowerCase();
      if (text.contains('huỷ')) return e.message;
      if (text.contains('wrong-password') ||
          text.contains('invalid-credential') ||
          text.contains('invalid-login-credentials')) {
        return 'Mật khẩu không đúng.';
      }
      return 'Xác thực lại không thành công. Kiểm tra mật khẩu rồi thử lại.';
    }
    return 'Không xoá được tài khoản. Bấm lại để chạy tiếp.';
  }

  String _authError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Mật khẩu không đúng.';
      case 'too-many-requests':
        return 'Thử quá nhiều lần. Vui lòng đợi rồi thử lại.';
      case 'network-request-failed':
        return 'Mất kết nối mạng. Vui lòng thử lại.';
      case 'requires-recent-login':
        return 'Cần xác thực lại. Hãy nhập mật khẩu hoặc đăng nhập Google.';
      default:
        return 'Không xoá được tài khoản. Bấm lại để chạy tiếp.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPassword = ref.watch(hasPasswordLoginProvider);
    final hasGoogle = ref.watch(hasGoogleLoginProvider);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, bottom + 24),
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
          Text(
            'Xoá tài khoản',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Thao tác này xoá hồ sơ cá nhân, đăng ký câu lạc bộ và tài khoản đăng nhập. Không khôi phục được.',
            style: theme.textTheme.bodyMedium,
          ),
          if (widget.isCoach) ...[
            const SizedBox(height: 8),
            Text(
              'Email của bạn vẫn nằm trong danh sách HLV của câu lạc bộ. Quản trị viên sẽ gỡ sau.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.orange.shade800,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (hasPassword)
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscure,
              enabled: !_busy,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Mật khẩu hiện tại *',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            )
          else if (hasGoogle)
            Text(
              'Bấm xác nhận rồi đăng nhập lại bằng Google để xác thực.',
              style: theme.textTheme.bodyMedium,
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red[400]),
            onPressed: _busy ? null : _confirm,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Xoá tài khoản'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Huỷ'),
          ),
        ],
      ),
    );
  }
}

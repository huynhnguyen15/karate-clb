import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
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
    isDismissible: false,
    enableDrag: false,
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

    // Giữ notifier/router trước await: widget có thể dispose khi đang xoá.
    final deletionFlag = ref.read(accountDeletionInProgressProvider.notifier);
    final holdProfile = ref.read(accountDeletionHoldProfileProvider.notifier);
    final router = GoRouter.of(context);
    deletionFlag.state = true;
    holdProfile.state = true;

    final overrideActions = ref.read(accountDeletionActionsOverrideProvider);
    final googleSignOutOverride =
        ref.read(accountDeletionGoogleSignOutProvider);
    final auth = overrideActions == null ? ref.read(authRepositoryProvider) : null;
    final groups =
        overrideActions == null ? ref.read(groupRepositoryProvider) : null;
    final members =
        overrideActions == null ? ref.read(clubMemberRepositoryProvider) : null;

    try {
      final actions = overrideActions ??
          AccountDeletionActions(
            reauthenticate: () async {
              if (hasPassword) {
                await auth!.reauthenticateWithPassword(_passwordCtrl.text);
                return;
              }
              if (hasGoogle) {
                final ok = await auth!.reauthenticateWithGoogle();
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
            removeUidFromGroups: (id) => leaveOwnGroupsForAccountDeletion(
              uid: id,
              loadOwnMembershipIds: members!.ownMembershipIds,
              removeOwnIdsFromAllGroups: groups!.removeOwnIdsFromAllGroups,
            ),
            deleteOwnClubMembers: members!.deleteOwnMemberships,
            deleteUserProfile: auth!.deleteUserProfile,
            deleteAuthUser: auth.deleteAuthUser,
          );
      final service = AccountDeletionService(
        actions,
        timeoutReauth: !hasGoogle,
      );
      await service.run(uid);
      if (hasGoogle) {
        try {
          final signOutGoogle = googleSignOutOverride ?? auth?.signOutGoogle;
          if (signOutGoogle != null) await signOutGoogle();
        } catch (_) {
          // Bỏ qua lỗi đăng xuất Google sau khi đã xoá tài khoản.
        }
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
      router.go('/logged-out');
      deletionFlag.state = false;
      holdProfile.state = false;
    } on AccountDeletionException catch (e) {
      if (e.step == AccountDeletionStep.reauth) {
        deletionFlag.state = false;
        holdProfile.state = false;
      } else if (!mounted) {
        deletionFlag.state = false;
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _friendly(e);
        });
      }
    } on FirebaseAuthException catch (e) {
      deletionFlag.state = false;
      holdProfile.state = false;
      if (mounted) {
        setState(() {
          _busy = false;
          _error = friendlyAccountDeletionError(
            AccountDeletionException(
              AccountDeletionStep.reauth,
              e.toString(),
              e,
            ),
          );
        });
      }
    } catch (e) {
      if (!mounted) {
        deletionFlag.state = false;
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _friendly(
            AccountDeletionException(
              AccountDeletionStep.authUser,
              e.toString(),
              e,
            ),
          );
        });
      }
    }
  }

  void _cancel() {
    ref.read(accountDeletionInProgressProvider.notifier).state = false;
    Navigator.of(context).pop();
  }

  String _friendly(AccountDeletionException e) =>
      friendlyAccountDeletionError(e);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPassword = ref.watch(hasPasswordLoginProvider);
    final hasGoogle = ref.watch(hasGoogleLoginProvider);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return PopScope(
      canPop: !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _busy) return;
        ref.read(accountDeletionInProgressProvider.notifier).state = false;
      },
      child: Padding(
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
              onPressed: _busy ? null : _cancel,
              child: const Text('Huỷ'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thông báo lỗi xoá tài khoản. Giữ lỗi gốc để không nhầm mạng với mật khẩu.
String friendlyAccountDeletionError(AccountDeletionException e) {
  final cause = e.cause ?? e;
  if (_isNetworkError(cause) || _isNetworkError(e.message)) {
    return 'Mất kết nối mạng. Vui lòng thử lại.';
  }
  if (cause is FirebaseAuthException) return _authError(cause);
  if (cause is TimeoutException) {
    return 'Hết thời gian chờ. Bấm lại để chạy tiếp.';
  }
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

bool _isNetworkError(Object? error) {
  if (error == null) return false;
  if (error is FirebaseAuthException &&
      error.code == 'network-request-failed') {
    return true;
  }
  if (error is FirebaseException &&
      (error.code == 'unavailable' ||
          error.code == 'network-request-failed')) {
    return true;
  }
  final text = error.toString().toLowerCase();
  return text.contains('network-request-failed') ||
      text.contains('socketexception') ||
      text.contains('failed host lookup') ||
      text.contains('network is unreachable') ||
      text.contains('connection failed') ||
      text.contains('clientexception');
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

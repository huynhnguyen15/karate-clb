import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

/// True trong lúc xoá tài khoản, để router/bootstrap không tạo lại hồ sơ.
final accountDeletionInProgressProvider = StateProvider<bool>((ref) => false);

/// True sau khi bắt đầu xoá: không tự tạo lại users/{uid} nếu hồ sơ đã mất.
/// Huỷ giữa chừng vẫn giữ cờ này cho tới khi đăng xuất hoặc đổi tài khoản.
final accountDeletionHoldProfileProvider = StateProvider<bool>((ref) => false);

/// Đăng xuất hoặc đổi tài khoản thì hạ cờ xoá, tránh kẹt /logged-out.
final accountDeletionAuthGuardProvider = Provider<void>((ref) {
  ref.listen(authStateProvider, (prev, next) {
    final prevUid = prev?.valueOrNull?.uid;
    final nextUid = next.valueOrNull?.uid;
    if (prevUid == null || prevUid == nextUid) return;
    ref.read(accountDeletionInProgressProvider.notifier).state = false;
    ref.read(accountDeletionHoldProfileProvider.notifier).state = false;
  });
});

/// Test override cho bước xoá. Null = sheet dùng repository thật.
final accountDeletionActionsOverrideProvider =
    Provider<AccountDeletionActions?>((ref) => null);

/// Test override: bỏ qua Google Sign-In thật sau khi xoá.
final accountDeletionGoogleSignOutProvider =
    Provider<Future<void> Function()?>((ref) => null);

enum AccountDeletionStep { reauth, groups, members, profile, authUser }

class AccountDeletionException implements Exception {
  final AccountDeletionStep step;
  final String message;
  final Object? cause;

  const AccountDeletionException(this.step, this.message, [this.cause]);

  @override
  String toString() => message;
}

/// Các bước xoá. Test override từng hàm.
class AccountDeletionActions {
  final Future<void> Function() reauthenticate;
  final Future<void> Function(String uid) removeUidFromGroups;
  final Future<void> Function(String uid) deleteOwnClubMembers;
  final Future<void> Function(String uid) deleteUserProfile;
  final Future<void> Function() deleteAuthUser;

  const AccountDeletionActions({
    required this.reauthenticate,
    required this.removeUidFromGroups,
    required this.deleteOwnClubMembers,
    required this.deleteUserProfile,
    required this.deleteAuthUser,
  });
}

const kAccountDeletionStepTimeout = Duration(seconds: 15);

/// Thứ tự: xác thực lại → gỡ nhóm → xoá club-members → xoá users → xoá Auth.
/// Mỗi bước gọi lại được nếu lần trước đã xong.
class AccountDeletionService {
  final AccountDeletionActions actions;
  final Duration stepTimeout;
  final bool timeoutReauth;

  const AccountDeletionService(
    this.actions, {
    this.stepTimeout = kAccountDeletionStepTimeout,
    this.timeoutReauth = true,
  });

  Future<void> run(String uid) async {
    if (uid.isEmpty) {
      throw const AccountDeletionException(
        AccountDeletionStep.reauth,
        'Phiên đăng nhập đã hết. Hãy đăng nhập lại.',
      );
    }
    await _step(
      AccountDeletionStep.reauth,
      actions.reauthenticate,
      timeout: timeoutReauth,
    );
    await _step(
      AccountDeletionStep.groups,
      () => actions.removeUidFromGroups(uid),
    );
    await _step(
      AccountDeletionStep.members,
      () => actions.deleteOwnClubMembers(uid),
    );
    await _step(
      AccountDeletionStep.profile,
      () => actions.deleteUserProfile(uid),
    );
    await _step(AccountDeletionStep.authUser, actions.deleteAuthUser);
  }

  Future<void> _step(
    AccountDeletionStep step,
    Future<void> Function() action, {
    bool timeout = true,
  }) async {
    try {
      final future = action();
      if (timeout) {
        await future.timeout(stepTimeout);
      } else {
        await future;
      }
    } on AccountDeletionException {
      rethrow;
    } catch (e) {
      throw AccountDeletionException(step, e.toString(), e);
    }
  }
}

/// Lấy ID club-members rồi gỡ khỏi nhóm. Gọi trước khi xoá membership.
Future<void> leaveOwnGroupsForAccountDeletion({
  required String uid,
  required Future<List<String>> Function(String uid) loadOwnMembershipIds,
  required Future<void> Function({
    required String uid,
    required Iterable<String> memberDocIds,
  }) removeOwnIdsFromAllGroups,
}) async {
  final memberDocIds = await loadOwnMembershipIds(uid);
  await removeOwnIdsFromAllGroups(uid: uid, memberDocIds: memberDocIds);
}

/// Redirect khi đang xoá tài khoản. `null` = giữ nguyên route hiện tại.
String? redirectDuringAccountDeletion({
  required bool deletionInProgress,
  required bool signedIn,
  required String location,
}) {
  if (!deletionInProgress) return null;
  if (!signedIn && location != '/logged-out') return '/logged-out';
  return null;
}

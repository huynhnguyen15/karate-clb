import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True trong lúc xoá tài khoản, để router/bootstrap không tạo lại hồ sơ.
final accountDeletionInProgressProvider = StateProvider<bool>((ref) => false);

enum AccountDeletionStep { reauth, groups, members, profile, authUser }

class AccountDeletionException implements Exception {
  final AccountDeletionStep step;
  final String message;

  const AccountDeletionException(this.step, this.message);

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

/// Thứ tự: xác thực lại → gỡ nhóm → xoá club-members → xoá users → xoá Auth.
/// Mỗi bước gọi lại được nếu lần trước đã xong.
class AccountDeletionService {
  final AccountDeletionActions actions;

  const AccountDeletionService(this.actions);

  Future<void> run(String uid) async {
    if (uid.isEmpty) {
      throw const AccountDeletionException(
        AccountDeletionStep.reauth,
        'Phiên đăng nhập đã hết. Hãy đăng nhập lại.',
      );
    }
    await _step(AccountDeletionStep.reauth, actions.reauthenticate);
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
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on AccountDeletionException {
      rethrow;
    } catch (e) {
      throw AccountDeletionException(step, e.toString());
    }
  }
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

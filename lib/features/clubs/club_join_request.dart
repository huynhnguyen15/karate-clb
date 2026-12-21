import 'club_member_model.dart';
import 'club_model.dart';

/// Đọc/ghi club-members khi gửi đăng ký pending.
abstract class ClubMemberJoinStore {
  Future<ClubMemberModel?> findByUserId(String userId);
  Future<ClubMemberModel?> findByEmail(String email);
  Future<void> addMember(ClubMemberModel member);
}

class ClubJoinException implements Exception {
  final String message;

  const ClubJoinException(this.message);

  @override
  String toString() => message;
}

const kClubJoinAlreadyPending = 'Bạn đã gửi đăng ký và đang chờ duyệt.';
const kClubJoinAlreadyActive = 'Bạn đã là thành viên câu lạc bộ.';
const kClubJoinEmailTaken = 'Email này đã có hồ sơ câu lạc bộ.';
const kClubJoinNeedClub = 'Vui lòng chọn câu lạc bộ';

const kSignupClubJoinFailedMessage =
    'Đã tạo tài khoản, nhưng chưa gửi được đăng ký CLB. Bạn có thể đăng ký lại ở mục Vào CLB.';

String signupClubJoinSuccessMessage(String clubName) =>
    'Đã tạo tài khoản và gửi đăng ký vào $clubName. Chờ HLV duyệt.';

/// Tắt switch thì không kiểm tra. Bật thì bắt buộc đã chọn CLB.
String? validateOptionalClubJoin({
  required bool joinNow,
  required ClubModel? club,
}) {
  if (!joinNow) return null;
  if (club == null) return kClubJoinNeedClub;
  return null;
}

/// Gửi `club-members` status=`pending` cho chính user.
/// Dùng chung `/club/join`, `/signup` và `/onboarding`.
Future<void> requestPendingClubJoin({
  required ClubMemberJoinStore store,
  required String userId,
  required String memberName,
  required String memberEmail,
  required ClubModel club,
  DateTime? joinedAt,
}) async {
  final existing = await store.findByUserId(userId);
  if (existing != null &&
      (existing.status == 'pending' || existing.status == 'active')) {
    throw ClubJoinException(
      existing.status == 'pending'
          ? kClubJoinAlreadyPending
          : kClubJoinAlreadyActive,
    );
  }

  final byEmail = await store.findByEmail(memberEmail);
  if (byEmail != null &&
      (byEmail.status == 'pending' || byEmail.status == 'active')) {
    throw const ClubJoinException(kClubJoinEmailTaken);
  }

  await store.addMember(
    ClubMemberModel(
      id: '',
      clubId: club.id,
      clubName: club.name,
      regionId: club.regionId,
      regionName: club.regionName,
      userId: userId,
      memberName: memberName,
      memberEmail: memberEmail,
      status: 'pending',
      joinedAt: joinedAt ?? DateTime.now(),
    ),
  );
}

enum AfterSignupClubJoinStatus { skipped, joined, failed }

class AfterSignupClubJoinResult {
  final AfterSignupClubJoinStatus status;
  final String? clubName;

  const AfterSignupClubJoinResult({
    required this.status,
    this.clubName,
  });

  static const skipped =
      AfterSignupClubJoinResult(status: AfterSignupClubJoinStatus.skipped);
  static const failed =
      AfterSignupClubJoinResult(status: AfterSignupClubJoinStatus.failed);
}

/// Sau khi đã tạo `users/{uid}`: tắt switch thì bỏ qua; bật thì gửi pending.
/// Lỗi bước CLB không ném ra — tài khoản giữ nguyên.
Future<AfterSignupClubJoinResult> joinClubAfterAccountCreated({
  required bool joinNow,
  required ClubModel? club,
  required ClubMemberJoinStore store,
  required String userId,
  required String memberName,
  required String memberEmail,
}) async {
  if (!joinNow) return AfterSignupClubJoinResult.skipped;
  if (club == null) return AfterSignupClubJoinResult.failed;
  try {
    await requestPendingClubJoin(
      store: store,
      userId: userId,
      memberName: memberName,
      memberEmail: memberEmail,
      club: club,
    );
    return AfterSignupClubJoinResult(
      status: AfterSignupClubJoinStatus.joined,
      clubName: club.name,
    );
  } catch (_) {
    return AfterSignupClubJoinResult.failed;
  }
}

import 'club_model.dart';

/// CLB HLV được quản lý.
/// - `coachEmails` chứa email của mình chỉ khi email đã xác minh.
/// - CLB cũ `coachUid == uid` vẫn được tính, không cần emailVerified.
List<ClubModel> clubsManagedByCoach({
  required List<ClubModel> clubs,
  required String uid,
  required String? email,
  required bool emailVerified,
}) {
  if (uid.isEmpty) return const [];
  final normalized = normalizeCoachEmail(email);
  final result = <ClubModel>[];
  final seen = <String>{};
  for (final club in clubs) {
    final byUid = club.coachUid.isNotEmpty && club.coachUid == uid;
    final byEmail =
        emailVerified && normalized.isNotEmpty && club.hasCoachEmail(normalized);
    if ((byUid || byEmail) && seen.add(club.id)) {
      result.add(club);
    }
  }
  return result;
}

/// 'admin' | 'coach' | 'member_user' | null.
/// Đang tải profile hoặc danh sách CLB (khi không phải admin) thì trả null.
String? resolveUserRole({
  required bool isGuest,
  required bool profileLoaded,
  required Map<String, dynamic>? profile,
  required bool coachClubsLoaded,
  required int coachClubCount,
}) {
  if (isGuest) return null;
  if (!profileLoaded) return null;
  if (profile == null) return null;
  final storedRole = profile['role'] as String?;
  if (storedRole == 'admin') return 'admin';
  if (!coachClubsLoaded) return null;
  if (coachClubCount > 0) return 'coach';
  return 'member_user';
}

/// CLB HLV đang chọn: giữ id đã lưu nếu còn trong danh sách, không thì CLB đầu.
String? resolveSelectedClubId({
  required List<String> clubIds,
  required String? storedId,
}) {
  if (clubIds.isEmpty) return null;
  if (storedId != null && clubIds.contains(storedId)) return storedId;
  return clubIds.first;
}

bool coachCanManageClubId({
  required bool isAdmin,
  required bool isCoach,
  required String? selectedClubId,
  required String? resourceClubId,
}) {
  if (isAdmin) return true;
  if (!isCoach) return false;
  if (selectedClubId == null || selectedClubId.isEmpty) return false;
  return resourceClubId != null && resourceClubId == selectedClubId;
}

/// Hồ sơ HLV cũ (`users.role == 'coach'`) đã bị gỡ hết CLB.
/// Không được fallback `clubId` trên hồ sơ thành membership active.
bool isFormerCoachProfile({
  required Map<String, dynamic>? profile,
  required bool coachClubsReady,
  required int coachClubCount,
}) {
  if (profile == null) return false;
  if (profile['role'] != 'coach') return false;
  if (!coachClubsReady) return false;
  return coachClubCount == 0;
}

/// Hồ sơ tối thiểu khi HLV đã xác minh email đăng nhập lần đầu.
Map<String, dynamic>? coachBootstrapProfile({
  required bool emailVerified,
  required String? email,
  required List<ClubModel> clubs,
}) {
  if (!emailVerified) return null;
  final normalized = normalizeCoachEmail(email);
  if (normalized.isEmpty) return null;
  for (final club in clubs) {
    if (!club.hasCoachEmail(normalized)) continue;
    final name = club.coachNameForEmail(normalized);
    return {
      'fullName': name,
      'email': normalized,
      'role': 'member_user',
    };
  }
  return null;
}

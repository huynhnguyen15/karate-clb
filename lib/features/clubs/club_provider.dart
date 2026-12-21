import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_provider.dart';
import 'club_member_model.dart';
import 'club_member_repository.dart';
import 'club_model.dart';
import 'club_repository.dart';
import 'coach_access.dart';
import 'coach_invite_model.dart';
import 'coach_invite_repository.dart';

final clubRepositoryProvider = Provider<ClubRepository>((ref) {
  return ClubRepository();
});

final clubsStreamProvider = StreamProvider<List<ClubModel>>((ref) {
  return ref.watch(clubRepositoryProvider).clubsStream();
});

final clubByIdProvider =
    StreamProvider.family<ClubModel?, String>((ref, clubId) {
  return ref.watch(clubRepositoryProvider).clubStream(clubId);
});

final coachInviteRepositoryProvider = Provider<CoachInviteRepository>((ref) {
  return CoachInviteRepository(
    authRepository: ref.watch(authRepositoryProvider),
  );
});

/// Lời mời HLV pending của một CLB. Chỉ admin.
final clubCoachInvitesProvider =
    StreamProvider.family<List<CoachInviteModel>, String>((ref, clubId) {
  if (clubId.isEmpty) return Stream.value(const <CoachInviteModel>[]);
  if (!ref.watch(isAdminProvider)) {
    return Stream.value(const <CoachInviteModel>[]);
  }
  return ref.watch(coachInviteRepositoryProvider).invitesForClub(clubId);
});

/// Lời mời HLV pending gửi tới email đã xác minh của user đang đăng nhập.
final myPendingCoachInvitesProvider =
    StreamProvider<List<CoachInviteModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null || !user.emailVerified) {
    return Stream.value(const <CoachInviteModel>[]);
  }
  final email = normalizeCoachEmail(user.email);
  if (email.isEmpty) return Stream.value(const <CoachInviteModel>[]);
  return ref.watch(coachInviteRepositoryProvider).invitesForEmail(email);
});

final clubMemberRepositoryProvider = Provider<ClubMemberRepository>((ref) {
  return ClubMemberRepository();
});

/// Toàn bộ club-members. Chỉ admin được list không lọc clubId.
final allClubMembersStreamProvider = StreamProvider<List<ClubMemberModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const <ClubMemberModel>[]);
  final profileAsync = ref.watch(userProfileProvider);
  if (!profileAsync.hasValue) {
    final controller = StreamController<List<ClubMemberModel>>();
    ref.onDispose(controller.close);
    return controller.stream;
  }
  if (profileAsync.valueOrNull?['role'] != 'admin') {
    return Stream.value(const <ClubMemberModel>[]);
  }
  return ref.watch(clubMemberRepositoryProvider).allMembersStream();
});

/// club-members của một CLB. HLV dùng query `where clubId ==`.
final clubMembersStreamProvider =
    StreamProvider.family<List<ClubMemberModel>, String>((ref, clubId) {
  if (clubId.isEmpty) return Stream.value(const <ClubMemberModel>[]);
  if (!ref.watch(roleReadyProvider)) {
    final controller = StreamController<List<ClubMemberModel>>();
    ref.onDispose(controller.close);
    return controller.stream;
  }
  final isAdmin = ref.watch(isAdminProvider);
  final isCoach = ref.watch(isCoachProvider);
  if (!isAdmin && !isCoach) {
    return Stream.value(const <ClubMemberModel>[]);
  }
  return ref.watch(clubMemberRepositoryProvider).membersStream(clubId);
});

enum ClubMembershipStatus { none, pending, active }

class MyClubMembership {
  final ClubMembershipStatus status;
  final ClubMemberModel? member;
  final String? clubName;

  const MyClubMembership({
    required this.status,
    this.member,
    this.clubName,
  });

  static const none = MyClubMembership(status: ClubMembershipStatus.none);

  bool get isActive => status == ClubMembershipStatus.active;
  bool get isPending => status == ClubMembershipStatus.pending;
  bool get hasRecord =>
      status == ClubMembershipStatus.pending ||
      status == ClubMembershipStatus.active;
}

/// club-members của user đang đăng nhập.
final myClubMembershipProvider = StreamProvider<MyClubMembership>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(MyClubMembership.none);
  return ref
      .watch(clubMemberRepositoryProvider)
      .membershipStream(user.uid)
      .map((member) {
    if (member == null) return MyClubMembership.none;
    if (member.status == 'active') {
      return MyClubMembership(
        status: ClubMembershipStatus.active,
        member: member,
        clubName: member.clubName,
      );
    }
    if (member.status == 'pending') {
      return MyClubMembership(
        status: ClubMembershipStatus.pending,
        member: member,
        clubName: member.clubName,
      );
    }
    return MyClubMembership.none;
  });
});

/// Membership hiệu lực: bản ghi club-members, hoặc clubId cũ trên users/{uid}.
/// Hồ sơ HLV cũ đã bị gỡ CLB chỉ tính club-members, không fallback clubId.
final effectiveClubMembershipProvider = Provider<MyClubMembership>((ref) {
  final streamed = ref.watch(myClubMembershipProvider).valueOrNull;
  if (streamed != null && streamed.hasRecord) return streamed;
  final profile = ref.watch(userProfileProvider).valueOrNull;
  if (isFormerCoachProfile(
    profile: profile,
    coachClubsReady: ref.watch(coachClubsReadyProvider),
    coachClubCount: ref.watch(coachClubsProvider).length,
  )) {
    return streamed ?? MyClubMembership.none;
  }
  final clubId = profile?['clubId'] as String?;
  if (clubId != null && clubId.isNotEmpty) {
    return MyClubMembership(
      status: ClubMembershipStatus.active,
      clubName: profile?['clubName'] as String?,
    );
  }
  return streamed ?? MyClubMembership.none;
});

/// True khi đã biết danh sách CLB HLV (clubs đã load, hoặc chưa đăng nhập).
final coachClubsReadyProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return true;
  final clubsAsync = ref.watch(clubsStreamProvider);
  return clubsAsync.hasValue || clubsAsync.hasError;
});

/// CLB mà user hiện tại đứng HLV.
final coachClubsProvider = Provider<List<ClubModel>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return const [];
  final clubs = ref.watch(clubsStreamProvider).valueOrNull ?? const <ClubModel>[];
  return clubsManagedByCoach(
    clubs: clubs,
    uid: user.uid,
    email: user.email,
    emailVerified: user.emailVerified,
  );
});

const _kSelectedClubPrefPrefix = 'selected_club_id_';

class SelectedClubIdNotifier extends StateNotifier<String?> {
  SelectedClubIdNotifier(this.uid) : super(null) {
    _load();
  }

  final String? uid;

  String? get _prefKey {
    final id = uid;
    if (id == null || id.isEmpty) return null;
    return '$_kSelectedClubPrefPrefix$id';
  }

  bool _userSelected = false;

  Future<void> _load() async {
    final key = _prefKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    // Người dùng đã bấm chọn trong lúc đang đọc prefs: giữ lựa chọn đó.
    if (_userSelected) return;
    state = prefs.getString(key);
  }

  /// Chỉ gọi khi người dùng bấm chọn CLB. Không tự ghi prefs.
  Future<void> select(String clubId) async {
    _userSelected = true;
    state = clubId;
    final key = _prefKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, clubId);
  }
}

final selectedClubIdPrefProvider =
    StateNotifierProvider<SelectedClubIdNotifier, String?>((ref) {
  final uid = ref.watch(currentUidProvider);
  return SelectedClubIdNotifier(uid);
});

/// CLB HLV đang chọn (đã đối chiếu với danh sách hiện tại).
final selectedClubIdProvider = Provider<String?>((ref) {
  final clubs = ref.watch(coachClubsProvider);
  final stored = ref.watch(selectedClubIdPrefProvider);
  return resolveSelectedClubId(
    clubIds: clubs.map((c) => c.id).toList(),
    storedId: stored,
  );
});

final selectedCoachClubProvider = Provider<ClubModel?>((ref) {
  final id = ref.watch(selectedClubIdProvider);
  if (id == null) return null;
  final clubs = ref.watch(coachClubsProvider);
  for (final club in clubs) {
    if (club.id == id) return club;
  }
  return null;
});

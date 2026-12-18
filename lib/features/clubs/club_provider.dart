import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'club_member_model.dart';
import 'club_member_repository.dart';
import 'club_model.dart';
import 'club_repository.dart';

final clubRepositoryProvider = Provider<ClubRepository>((ref) {
  return ClubRepository();
});

final clubsStreamProvider = StreamProvider<List<ClubModel>>((ref) {
  return ref.watch(clubRepositoryProvider).clubsStream();
});

final clubMemberRepositoryProvider = Provider<ClubMemberRepository>((ref) {
  return ClubMemberRepository();
});

final allClubMembersStreamProvider = StreamProvider<List<ClubMemberModel>>((ref) {
  return ref.watch(clubMemberRepositoryProvider).allMembersStream();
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
final effectiveClubMembershipProvider = Provider<MyClubMembership>((ref) {
  final streamed = ref.watch(myClubMembershipProvider).valueOrNull;
  if (streamed != null && streamed.hasRecord) return streamed;
  final profile = ref.watch(userProfileProvider).valueOrNull;
  final clubId = profile?['clubId'] as String?;
  if (clubId != null && clubId.isNotEmpty) {
    return MyClubMembership(
      status: ClubMembershipStatus.active,
      clubName: profile?['clubName'] as String?,
    );
  }
  return streamed ?? MyClubMembership.none;
});

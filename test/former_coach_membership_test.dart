import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_member_model.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({
    required this.uid,
    required this.email,
    this.emailVerified = true,
  });

  @override
  final String uid;
  @override
  final String? email;
  @override
  final bool emailVerified;
}

ClubModel _club({
  required String id,
  List<ClubCoach> coaches = const [],
}) {
  return ClubModel(
    id: id,
    name: id == 'akabane' ? 'Akabane' : id,
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: coaches,
    coachEmails: coaches.map((c) => c.email).toList(),
    createdAt: DateTime(2024, 1, 1),
  );
}

Future<ProviderContainer> _container({
  required Map<String, dynamic> profile,
  required List<ClubModel> clubs,
  MyClubMembership membership = MyClubMembership.none,
}) async {
  final user = _FakeUser(uid: 'uid-1', email: 'hlv@mail.com');
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith((ref) => Stream<User?>.value(user)),
      userProfileProvider.overrideWith(
        (ref) => Stream<Map<String, dynamic>?>.value(profile),
      ),
      clubsStreamProvider.overrideWith((ref) => Stream.value(clubs)),
      myClubMembershipProvider.overrideWith(
        (ref) => Stream.value(membership),
      ),
    ],
  );
  await container.read(authStateProvider.future);
  await container.read(userProfileProvider.future);
  await container.read(clubsStreamProvider.future);
  await container.read(myClubMembershipProvider.future);
  return container;
}

void main() {
  const formerCoachProfile = {
    'role': 'coach',
    'clubId': 'akabane',
    'clubName': 'Akabane',
    'regionId': 'kanto',
    'regionName': 'Kanto',
  };

  const memberProfile = {
    'role': 'member_user',
    'clubId': 'akabane',
    'clubName': 'Akabane',
    'regionId': 'kanto',
    'regionName': 'Kanto',
  };

  test('HLV cũ bị gỡ CLB không fallback clubId thành thành viên active',
      () async {
    final container = await _container(
      profile: formerCoachProfile,
      clubs: [_club(id: 'akabane')],
    );
    addTearDown(container.dispose);

    expect(container.read(coachClubsProvider), isEmpty);
    expect(container.read(userRoleProvider), 'member_user');
    expect(
      container.read(effectiveClubMembershipProvider).status,
      ClubMembershipStatus.none,
    );
    expect(container.read(effectiveClubMembershipProvider).isActive, isFalse);
    expect(container.read(currentUserClubIdProvider), isNull);
    expect(container.read(currentUserRegionIdProvider), isNull);
    expect(container.read(currentUserClubNameProvider), isNull);
  });

  test('HLV cũ còn club-members active thì chỉ tính club-members', () async {
    final member = ClubMemberModel(
      id: 'm1',
      clubId: 'shinjuku',
      clubName: 'Shinjuku',
      regionId: 'kanto',
      regionName: 'Kanto',
      userId: 'uid-1',
      memberName: 'Hải',
      memberEmail: 'hlv@mail.com',
      status: 'active',
      joinedAt: DateTime(2024, 1, 1),
    );
    final container = await _container(
      profile: formerCoachProfile,
      clubs: [_club(id: 'akabane')],
      membership: MyClubMembership(
        status: ClubMembershipStatus.active,
        member: member,
        clubName: member.clubName,
      ),
    );
    addTearDown(container.dispose);

    expect(container.read(effectiveClubMembershipProvider).isActive, isTrue);
    expect(container.read(currentUserClubIdProvider), 'shinjuku');
    expect(container.read(currentUserRegionIdProvider), 'kanto');
    expect(container.read(currentUserClubNameProvider), 'Shinjuku');
  });

  test('thành viên thường vẫn fallback clubId trên hồ sơ', () async {
    final container = await _container(
      profile: memberProfile,
      clubs: [_club(id: 'akabane')],
    );
    addTearDown(container.dispose);

    expect(container.read(effectiveClubMembershipProvider).isActive, isTrue);
    expect(
      container.read(effectiveClubMembershipProvider).clubName,
      'Akabane',
    );
    expect(container.read(currentUserClubIdProvider), 'akabane');
    expect(container.read(currentUserRegionIdProvider), 'kanto');
    expect(container.read(currentUserClubNameProvider), 'Akabane');
  });
}

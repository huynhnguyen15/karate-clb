import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/coach_access.dart';
import 'package:flutter_test/flutter_test.dart';

ClubModel club({
  required String id,
  List<ClubCoach> coaches = const [],
  String coachUid = '',
  String coachEmail = '',
}) {
  final normalized = normalizeCoachList(coaches);
  return ClubModel(
    id: id,
    name: id,
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: normalized,
    coachEmails: coachEmailsOf(normalized),
    coachUid: coachUid,
    coachEmail: coachEmail,
    createdAt: DateTime(2024, 1, 1),
  );
}

void main() {
  final akabane = club(
    id: 'akabane',
    coaches: const [ClubCoach(email: 'hlv@mail.com', name: 'Hải')],
  );
  final shinjuku = club(
    id: 'shinjuku',
    coaches: const [ClubCoach(email: 'hlv@mail.com', name: 'Hải')],
  );
  final legacy = club(
    id: 'legacy',
    coachUid: 'uid-legacy',
    coachEmail: 'old@mail.com',
    coaches: const [ClubCoach(email: 'old@mail.com', name: 'Cũ')],
  );

  test('email chưa xác minh không thành HLV qua coachEmails', () {
    final clubs = clubsManagedByCoach(
      clubs: [akabane],
      uid: 'uid-1',
      email: 'hlv@mail.com',
      emailVerified: false,
    );
    expect(clubs, isEmpty);

    expect(
      resolveUserRole(
        isGuest: false,
        profileLoaded: true,
        profile: {'role': 'member_user'},
        coachClubsLoaded: true,
        coachClubCount: clubs.length,
      ),
      'member_user',
    );
  });

  test('email đã xác minh thì thành HLV', () {
    final clubs = clubsManagedByCoach(
      clubs: [akabane, shinjuku],
      uid: 'uid-1',
      email: 'HLV@mail.com',
      emailVerified: true,
    );
    expect(clubs.map((c) => c.id), ['akabane', 'shinjuku']);
    expect(
      resolveUserRole(
        isGuest: false,
        profileLoaded: true,
        profile: {'role': 'member_user'},
        coachClubsLoaded: true,
        coachClubCount: clubs.length,
      ),
      'coach',
    );
  });

  test('CLB cũ theo coachUid không cần emailVerified', () {
    final clubs = clubsManagedByCoach(
      clubs: [legacy],
      uid: 'uid-legacy',
      email: 'other@mail.com',
      emailVerified: false,
    );
    expect(clubs.map((c) => c.id), ['legacy']);
  });

  test('gỡ khỏi CLB thì hết quyền', () {
    final afterRemove = club(id: 'akabane', coaches: const []);
    final clubs = clubsManagedByCoach(
      clubs: [afterRemove],
      uid: 'uid-1',
      email: 'hlv@mail.com',
      emailVerified: true,
    );
    expect(clubs, isEmpty);
    expect(
      resolveUserRole(
        isGuest: false,
        profileLoaded: true,
        profile: {'role': 'coach'},
        coachClubsLoaded: true,
        coachClubCount: 0,
      ),
      'member_user',
    );
  });

  test('admin luôn là admin dù không đứng CLB', () {
    expect(
      resolveUserRole(
        isGuest: false,
        profileLoaded: true,
        profile: {'role': 'admin'},
        coachClubsLoaded: false,
        coachClubCount: 0,
      ),
      'admin',
    );
  });

  test('đang tải CLB thì role chưa xác định, trừ admin', () {
    expect(
      resolveUserRole(
        isGuest: false,
        profileLoaded: true,
        profile: {'role': 'member_user'},
        coachClubsLoaded: false,
        coachClubCount: 0,
      ),
      isNull,
    );
  });

  test('HLV 2 CLB đổi lựa chọn', () {
    expect(
      resolveSelectedClubId(
        clubIds: ['akabane', 'shinjuku'],
        storedId: 'shinjuku',
      ),
      'shinjuku',
    );
    expect(
      resolveSelectedClubId(
        clubIds: ['akabane', 'shinjuku'],
        storedId: 'missing',
      ),
      'akabane',
    );
    expect(
      resolveSelectedClubId(clubIds: ['akabane'], storedId: null),
      'akabane',
    );
  });

  test('HLV không sửa được tài nguyên CLB khác với CLB đang chọn', () {
    expect(
      coachCanManageClubId(
        isAdmin: false,
        isCoach: true,
        selectedClubId: 'akabane',
        resourceClubId: 'shinjuku',
      ),
      isFalse,
    );
    expect(
      coachCanManageClubId(
        isAdmin: false,
        isCoach: true,
        selectedClubId: 'akabane',
        resourceClubId: 'akabane',
      ),
      isTrue,
    );
  });

  test('bootstrap hồ sơ HLV chỉ khi email đã xác minh', () {
    expect(
      coachBootstrapProfile(
        emailVerified: false,
        email: 'hlv@mail.com',
        clubs: [akabane],
      ),
      isNull,
    );
    expect(
      coachBootstrapProfile(
        emailVerified: true,
        email: 'HLV@mail.com',
        clubs: [akabane],
      ),
      {
        'fullName': 'Hải',
        'email': 'hlv@mail.com',
        'role': 'member_user',
      },
    );
  });
}

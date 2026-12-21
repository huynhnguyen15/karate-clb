import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_repository.dart';
import 'package:clb_app/features/clubs/coach_invite_model.dart';
import 'package:flutter_test/flutter_test.dart';

ClubModel _club({
  List<ClubCoach> coaches = const [
    ClubCoach(email: 'hlv@mail.com', name: 'HLV Hiện Tại'),
  ],
}) {
  return ClubModel(
    id: 'akabane',
    name: 'Akabane',
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: coaches,
    coachEmails: coaches.map((c) => c.email).toList(),
    createdAt: DateTime(2024, 1, 1),
  );
}

class _MemoryInviteStore {
  ClubModel club;
  final invites = <String, CoachInviteModel>{};

  _MemoryInviteStore(this.club);

  void createInvite({
    required String name,
    required String email,
  }) {
    final id = coachInviteDocId(club.id, email);
    final plan = planCoachInviteCreate(
      club: club,
      name: name,
      email: email,
      invitedBy: 'admin-1',
      invitedAt: DateTime(2026, 12, 21),
      existing: invites[id],
    );
    invites[plan.inviteId] = plan.invite;
  }

  void acceptInvite(String email) {
    final id = coachInviteDocId(club.id, email);
    final invite = invites[id];
    if (invite == null || !invite.isPending) {
      throw const ClubCoachException('Lời mời không còn hiệu lực');
    }
    final next = coachesAfterAcceptingInvite(
      current: club.coaches,
      email: invite.email,
      name: invite.name,
    );
    club = club.copyWith(coaches: next);
    invites.remove(id);
  }

  void rejectInvite(String email) {
    invites.remove(coachInviteDocId(club.id, email));
  }
}

void main() {
  test('tạo lời mời không đổi coachEmails', () {
    final store = _MemoryInviteStore(_club());
    store.createInvite(name: 'Nguyễn Văn An', email: '  An@Mail.COM ');

    expect(store.club.coachEmails, ['hlv@mail.com']);
    expect(store.club.coaches, hasLength(1));
    expect(store.invites.keys, ['akabane_an@mail.com']);
    expect(store.invites['akabane_an@mail.com']!.email, 'an@mail.com');
    expect(store.invites['akabane_an@mail.com']!.status, 'pending');
  });

  test('đã là HLV thì không mời', () {
    final store = _MemoryInviteStore(_club());
    expect(
      () => store.createInvite(name: 'HLV Hiện Tại', email: ' HLV@Mail.com '),
      throwsA(
        isA<ClubCoachException>().having(
          (e) => e.message,
          'message',
          'Email HLV đã có trong câu lạc bộ này',
        ),
      ),
    );
    expect(store.invites, isEmpty);
    expect(store.club.coachEmails, ['hlv@mail.com']);
  });

  test('chấp nhận thì thêm đúng email lowercase và xoá lời mời', () {
    final store = _MemoryInviteStore(_club());
    store.createInvite(name: 'Nguyễn Văn An', email: 'An@Mail.COM');
    store.acceptInvite('  AN@Mail.com ');

    expect(store.club.coachEmails, ['hlv@mail.com', 'an@mail.com']);
    expect(store.club.coaches.last.email, 'an@mail.com');
    expect(store.club.coaches.last.name, 'Nguyễn Văn An');
    expect(store.invites, isEmpty);
  });

  test('từ chối chỉ xoá lời mời', () {
    final store = _MemoryInviteStore(_club());
    store.createInvite(name: 'Nguyễn Văn An', email: 'an@mail.com');
    store.rejectInvite('an@mail.com');

    expect(store.invites, isEmpty);
    expect(store.club.coachEmails, ['hlv@mail.com']);
    expect(store.club.coaches, hasLength(1));
  });

  test('parse email/clubId từ link', () {
    final hash = parseCoachInviteLink(
      'https://akabane.finit.com.vn/#/coach-invite?clubId=akabane&email=HLV@Mail.com',
    );
    expect(hash.clubId, 'akabane');
    expect(hash.email, 'hlv@mail.com');

    final withAuth = parseCoachInviteLink(
      'https://kafinit-dev.web.app/?mode=signIn&oobCode=abc'
      '#/coach-invite?clubId=club-a&email=Invitee%40Example.com',
    );
    expect(withAuth.clubId, 'club-a');
    expect(withAuth.email, 'invitee@example.com');

    final queryOnly = parseCoachInviteLink(
      'https://akabane.finit.com.vn/coach-invite?clubId=shinjuku&email=b@mail.com',
    );
    expect(queryOnly.clubId, 'shinjuku');
    expect(queryOnly.email, 'b@mail.com');
  });
}

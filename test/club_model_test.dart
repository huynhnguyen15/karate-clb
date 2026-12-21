import 'package:clb_app/core/theme/app_tokens.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('đọc CLB cũ từ coachEmail/coachName/coachUid', () {
    final club = ClubModel.fromMap('c1', {
      'name': 'Akabane',
      'regionId': 'kanto',
      'regionName': 'Kanto',
      'coachEmail': ' HLV@Gmail.com ',
      'coachName': 'Vũ Hoàng Hải',
      'coachUid': 'uid-1',
    });

    expect(club.usesLegacyCoachFields, isTrue);
    expect(club.coaches, hasLength(1));
    expect(club.coaches.first.email, 'hlv@gmail.com');
    expect(club.coaches.first.name, 'Vũ Hoàng Hải');
    expect(club.coachEmails, ['hlv@gmail.com']);
    expect(club.coachUid, 'uid-1');
    expect(club.coachCountLabel, '1 HLV');
  });

  test('đọc CLB mới từ coaches/coachEmails', () {
    final club = ClubModel.fromMap('c2', {
      'name': 'Shinjuku',
      'regionId': 'kanto',
      'regionName': 'Kanto',
      'coaches': [
        {'email': 'A@Mail.com', 'name': 'An'},
        {'email': 'b@mail.com', 'name': 'Bình'},
      ],
      'coachEmails': ['a@mail.com', 'b@mail.com'],
    });

    expect(club.usesLegacyCoachFields, isFalse);
    expect(club.coachCount, 2);
    expect(club.coachEmails, ['a@mail.com', 'b@mail.com']);
    expect(club.coachCountLabel, '2 HLV');
  });

  test('thiếu trường không crash', () {
    final club = ClubModel.fromMap('c3', {});
    expect(club.name, '');
    expect(club.coaches, isEmpty);
    expect(club.coachCountLabel, 'Chưa có HLV');
    expect(club.createdAt.millisecondsSinceEpoch, 0);
  });

  test('email chuẩn hoá và không trùng trong 1 CLB', () {
    final coaches = normalizeCoachList(const [
      ClubCoach(email: '  HLV@Gmail.com ', name: ' Một '),
      ClubCoach(email: 'hlv@gmail.com', name: 'Hai'),
      ClubCoach(email: '  ', name: 'Trống'),
      ClubCoach(email: 'other@mail.com', name: 'Khác'),
    ]);

    expect(coaches.map((c) => c.email), ['hlv@gmail.com', 'other@mail.com']);
    expect(coaches.first.name, 'Một');
    expect(normalizeCoachEmail('  AbC@Mail.COM '), 'abc@mail.com');
  });

  test('toFirestore ghi coaches và coachEmails cùng nhau, không ghi trường cũ', () {
    final club = ClubModel.fromMap('c4', {
      'name': 'Osaka',
      'regionId': 'kinki',
      'regionName': 'Kinki',
      'coaches': [
        {'email': 'x@mail.com', 'name': 'X'},
      ],
    });
    final data = club.toFirestore();
    expect(data['coaches'], [
      {'email': 'x@mail.com', 'name': 'X'},
    ]);
    expect(data['coachEmails'], ['x@mail.com']);
    expect(data.containsKey('coachEmail'), isFalse);
    expect(data.containsKey('coachUid'), isFalse);
  });

  test('đọc colorValue và mặc định đỏ hinomaru khi null', () {
    final withColor = ClubModel.fromMap('c5', {
      'name': 'Akabane',
      'colorValue': 0xFF1E88E5,
    });
    expect(withColor.colorValue, 0xFF1E88E5);
    expect(withColor.color, const Color(0xFF1E88E5));

    final missing = ClubModel.fromMap('c6', {'name': 'Shinjuku'});
    expect(missing.colorValue, isNull);
    expect(missing.color, AppTokens.primary);
    expect(missing.color, const Color(0xFFC8102E));

    final fromNum = ClubModel.fromMap('c7', {'colorValue': 0xFF43A047});
    expect(fromNum.colorValue, 0xFF43A047);
  });

  test('toFirestore ghi colorValue khi đã đặt', () {
    final club = ClubModel.fromMap('c8', {
      'name': 'Osaka',
      'colorValue': 0xFFC8102E,
    });
    expect(club.toFirestore()['colorValue'], 0xFFC8102E);

    final unset = ClubModel.fromMap('c9', {'name': 'Kobe'});
    expect(unset.toFirestore().containsKey('colorValue'), isFalse);
  });
}

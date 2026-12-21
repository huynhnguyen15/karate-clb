import 'package:clb_app/features/auth/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sanitizeProfileUpdate chỉ giữ trường hồ sơ được phép', () {
    final data = sanitizeProfileUpdate({
      'fullName': 'Nguyễn Văn A',
      'phoneNumber': '09012345678',
    });
    expect(data.keys, unorderedEquals(['fullName', 'phoneNumber']));
    expect(data.containsKey('role'), isFalse);
    expect(data.containsKey('email'), isFalse);
    expect(data.containsKey('clubId'), isFalse);
  });

  test('sanitizeProfileUpdate từ chối role, email, clubId', () {
    for (final key in ['role', 'email', 'clubId', 'clubName', 'regionId', 'regionName', 'createdAt']) {
      expect(
        () => sanitizeProfileUpdate({key: 'x', 'fullName': 'A'}),
        throwsArgumentError,
        reason: 'không được ghi $key',
      );
    }
  });

  test('payload đổi từng mục không chứa role/email/clubId', () {
    final payloads = <Map<String, dynamic>>[
      {'fullName': 'Nguyễn Văn A'},
      {'phoneNumber': '09012345678'},
      {'phoneNumber': ''},
      {'address': 'Tokyo'},
      {'visa': 'Kĩ sư', 'visaExpiredDate': '2028-03-31'},
      {'trainingPurpose': 'fitness', 'trainingExperience': 'oneYear'},
      {'trainingPurpose': null, 'trainingExperience': null},
    ];
    for (final payload in payloads) {
      final data = sanitizeProfileUpdate(payload);
      expect(data.containsKey('role'), isFalse);
      expect(data.containsKey('email'), isFalse);
      expect(data.containsKey('clubId'), isFalse);
      expect(data.containsKey('clubName'), isFalse);
      expect(data.containsKey('createdAt'), isFalse);
    }
  });
}

import 'package:clb_app/features/auth/account_profile_validators.dart';
import 'package:clb_app/features/guest/guest_user_model.dart';
import 'package:clb_app/features/registration/registration_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SĐT trống hoặc chỉ khoảng trắng thì hợp lệ', () {
    expect(validateAccountPhone(null), isNull);
    expect(validateAccountPhone(''), isNull);
    expect(validateAccountPhone('   '), isNull);
  });

  test('SĐT Nhật 11 chữ số thì hợp lệ', () {
    expect(validateAccountPhone('09012345678'), isNull);
  });

  test('SĐT sai định dạng vẫn báo lỗi', () {
    expect(
      validateAccountPhone('0901234567'),
      'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)',
    );
    expect(
      validateAccountPhone('090123456789'),
      'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)',
    );
    expect(
      validateAccountPhone('abcdefghijk'),
      'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)',
    );
  });

  test('GuestUserModel lưu phoneNumber rỗng', () {
    final user = GuestUserModel(
      id: 'uid-1',
      fullName: 'Nguyễn Văn A',
      email: 'a@example.com',
      address: 'Tokyo',
      visa: 'Kĩ sư',
      visaExpiredDate: DateTime(2028, 3, 31),
      trainingPurpose: GuestTrainingPurpose.fitness,
      trainingExperience: GuestTrainingExperience.lessThan6m,
      createdAt: DateTime(2026, 1, 1),
    );
    expect(user.phoneNumber, '');
    expect(user.toFirestore()['phoneNumber'], '');
  });

  test('RegistrationModel lưu phone rỗng', () {
    final registration = RegistrationModel(
      id: '',
      fullName: 'Nguyễn Văn A',
      email: 'a@example.com',
      address: 'Tokyo',
      visaExpiry: DateTime(2028, 3, 31),
      trainingPurpose: TrainingPurpose.fitness,
      trainingDuration: TrainingDuration.none,
      createdAt: DateTime(2026, 1, 1),
    );
    expect(registration.phone, '');
    expect(registration.toFirestore()['phone'], '');
  });

  test('Họ tên, địa chỉ, visa vẫn bắt buộc', () {
    expect(validateAccountFullName(null), 'Vui lòng nhập họ tên');
    expect(validateAccountFullName(''), 'Vui lòng nhập họ tên');
    expect(validateAccountAddress(null), 'Vui lòng nhập địa chỉ');
    expect(validateAccountAddress('  '), 'Vui lòng nhập địa chỉ');
    expect(validateAccountVisa(null), 'Vui lòng chọn loại visa');
    expect(validateAccountVisa(''), 'Vui lòng chọn loại visa');
  });

  test('GuestUserModel bỏ trống mục đích và thời gian tập thì không ghi field',
      () {
    final user = GuestUserModel(
      id: 'uid-1',
      fullName: 'Nguyễn Văn A',
      email: 'a@example.com',
      address: 'Tokyo',
      visa: 'Kĩ sư',
      visaExpiredDate: DateTime(2028, 3, 31),
      createdAt: DateTime(2026, 1, 1),
    );
    final data = user.toFirestore();
    expect(data.containsKey('trainingPurpose'), isFalse);
    expect(data.containsKey('trainingExperience'), isFalse);
    expect(GuestTrainingPurpose.tryFrom(null), isNull);
    expect(GuestTrainingPurpose.tryFrom(''), isNull);
    expect(GuestTrainingExperience.tryFrom(null), isNull);
  });

  test('RegistrationModel bỏ trống mục đích và thời gian tập thì không ghi field',
      () {
    final registration = RegistrationModel(
      id: '',
      fullName: 'Nguyễn Văn A',
      email: 'a@example.com',
      address: 'Tokyo',
      visaExpiry: DateTime(2028, 3, 31),
      createdAt: DateTime(2026, 1, 1),
    );
    final data = registration.toFirestore();
    expect(data.containsKey('trainingPurpose'), isFalse);
    expect(data.containsKey('trainingDuration'), isFalse);
    expect(TrainingPurpose.tryFrom(null), isNull);
    expect(TrainingDuration.tryFrom(''), isNull);
  });
}

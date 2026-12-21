import 'package:flutter/material.dart';

import '../guest/guest_user_model.dart';

final accountEmailRegex = RegExp(r'^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$');
final accountJpPhoneRegex = RegExp(r'^\d{11}$');

const kAccountAddressPrivacyHelper =
    'Thông tin cá nhân sẽ được bảo mật tuyệt đối';

const kAccountVisaTypes = <String>[
  'Du học sinh',
  'Kĩ sư',
  'Thực tập sinh',
  'Gino',
  'Vĩnh trú',
];

String? validateAccountFullName(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập họ tên' : null;

String? validateAccountEmail(String? v) {
  if (v == null || v.trim().isEmpty) {
    return 'Vui lòng nhập email';
  }
  if (!accountEmailRegex.hasMatch(v.trim())) {
    return 'Email không đúng định dạng';
  }
  return null;
}

String? validateAccountPhone(String? v) {
  if (v == null || v.trim().isEmpty) {
    return null;
  }
  if (!accountJpPhoneRegex.hasMatch(v.trim())) {
    return 'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)';
  }
  return null;
}

String? validateAccountAddress(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập địa chỉ' : null;

String? validateAccountVisa(String? v) =>
    v == null || v.trim().isEmpty ? 'Vui lòng chọn loại visa' : null;

String? validateAccountPassword(String? v) =>
    (v == null || v.length < 6) ? 'Mật khẩu tối thiểu 6 ký tự' : null;

String? validateAccountPasswordConfirm(String? v, String password) =>
    v != password ? 'Mật khẩu xác nhận không khớp' : null;

/// Dropdown visa: giữ giá trị cũ nếu không nằm trong danh sách chuẩn.
List<DropdownMenuItem<String>> accountVisaDropdownItems(String? current) {
  final values = <String>[...kAccountVisaTypes];
  if (current != null &&
      current.trim().isNotEmpty &&
      !values.contains(current)) {
    values.add(current);
  }
  return values
      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
      .toList();
}

const kAccountTrainingUnsetLabel = 'Chưa chọn';

List<DropdownMenuItem<GuestTrainingPurpose?>> accountPurposeDropdownItems() {
  return [
    const DropdownMenuItem<GuestTrainingPurpose?>(
      value: null,
      child: Text(kAccountTrainingUnsetLabel),
    ),
    ...GuestTrainingPurpose.values.map(
      (p) => DropdownMenuItem<GuestTrainingPurpose?>(
        value: p,
        child: Text(p.label),
      ),
    ),
  ];
}

List<DropdownMenuItem<GuestTrainingExperience?>>
    accountExperienceDropdownItems() {
  return [
    const DropdownMenuItem<GuestTrainingExperience?>(
      value: null,
      child: Text(kAccountTrainingUnsetLabel),
    ),
    ...GuestTrainingExperience.values.map(
      (e) => DropdownMenuItem<GuestTrainingExperience?>(
        value: e,
        child: Text(e.label),
      ),
    ),
  ];
}

Future<DateTime?> pickAccountVisaDate(
  BuildContext context, {
  DateTime? current,
  bool allowPast = false,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final firstDate = allowPast ? DateTime(1990) : today;
  final lastDate = DateTime(2100);
  var initial = current ?? DateTime(now.year + 1, now.month, now.day);
  if (initial.isBefore(firstDate)) initial = firstDate;
  if (initial.isAfter(lastDate)) initial = lastDate;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}

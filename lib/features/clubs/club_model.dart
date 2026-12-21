import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Email HLV: trim + lowercase. Rỗng nếu không dùng được.
String normalizeCoachEmail(String? email) {
  return (email ?? '').trim().toLowerCase();
}

class ClubCoach {
  final String email;
  final String name;

  const ClubCoach({required this.email, required this.name});

  ClubCoach copyWith({String? email, String? name}) {
    return ClubCoach(
      email: email ?? this.email,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'name': name,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClubCoach && other.email == email && other.name == name;

  @override
  int get hashCode => Object.hash(email, name);
}

/// Chuẩn hoá danh sách HLV: email trim/lowercase, bỏ email rỗng, không trùng.
List<ClubCoach> normalizeCoachList(Iterable<ClubCoach> coaches) {
  final seen = <String>{};
  final result = <ClubCoach>[];
  for (final coach in coaches) {
    final email = normalizeCoachEmail(coach.email);
    if (email.isEmpty || seen.contains(email)) continue;
    seen.add(email);
    result.add(ClubCoach(email: email, name: coach.name.trim()));
  }
  return result;
}

List<String> coachEmailsOf(List<ClubCoach> coaches) =>
    coaches.map((c) => c.email).toList();

class ClubModel {
  final String id;
  final String name;
  final String regionId;
  final String regionName;
  final List<ClubCoach> coaches;
  final List<String> coachEmails;
  /// Trường cũ, chỉ để đọc / tương thích.
  final String coachEmail;
  final String coachName;
  final String coachUid;
  /// True khi document chưa có mảng `coaches` (CLB cũ).
  final bool usesLegacyCoachFields;
  /// Màu CLB (ARGB). Null khi chưa đặt.
  final int? colorValue;
  final DateTime createdAt;

  const ClubModel({
    required this.id,
    required this.name,
    required this.regionId,
    required this.regionName,
    required this.coaches,
    required this.coachEmails,
    this.coachEmail = '',
    this.coachName = '',
    this.coachUid = '',
    this.usesLegacyCoachFields = false,
    this.colorValue,
    required this.createdAt,
  });

  /// Màu hiển thị: [colorValue], hoặc đỏ hinomaru khi chưa đặt.
  Color get color => Color(colorValue ?? AppTokens.primary.toARGB32());

  factory ClubModel.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic>
        ? raw
        : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
    return ClubModel.fromMap(doc.id, data);
  }

  /// Đọc dữ liệu cũ và mới. Thiếu trường thì dùng giá trị rỗng, không crash.
  factory ClubModel.fromMap(String id, Map<String, dynamic> data) {
    final legacyEmail = _asString(data['coachEmail']);
    final legacyName = _asString(data['coachName']);
    final legacyUid = _asString(data['coachUid']);
    final hasCoachesField = data.containsKey('coaches');

    List<ClubCoach> coaches;
    if (hasCoachesField) {
      coaches = normalizeCoachList(_parseCoaches(data['coaches']));
    } else if (legacyEmail.isNotEmpty ||
        legacyName.isNotEmpty ||
        legacyUid.isNotEmpty) {
      final email = normalizeCoachEmail(legacyEmail);
      coaches = email.isEmpty && legacyName.isEmpty
          ? const []
          : [
              ClubCoach(
                email: email,
                name: legacyName,
              ),
            ];
    } else {
      coaches = const [];
    }

    return ClubModel(
      id: id,
      name: _asString(data['name']),
      regionId: _asString(data['regionId']),
      regionName: _asString(data['regionName']),
      coaches: coaches,
      coachEmails: coachEmailsOf(coaches),
      coachEmail: legacyEmail,
      coachName: legacyName,
      coachUid: legacyUid,
      usesLegacyCoachFields: !hasCoachesField,
      colorValue: _asColorValue(data['colorValue']),
      createdAt: _asDate(data['createdAt']),
    );
  }

  int get coachCount => coaches.length;

  String get coachCountLabel {
    if (coachCount == 0) return 'Chưa có HLV';
    return '$coachCount HLV';
  }

  String coachNameForEmail(String email) {
    final normalized = normalizeCoachEmail(email);
    for (final coach in coaches) {
      if (coach.email == normalized) return coach.name;
    }
    return '';
  }

  bool hasCoachEmail(String email) {
    final normalized = normalizeCoachEmail(email);
    if (normalized.isEmpty) return false;
    return coachEmails.contains(normalized);
  }

  ClubModel copyWith({
    String? name,
    String? regionId,
    String? regionName,
    List<ClubCoach>? coaches,
    bool? usesLegacyCoachFields,
    int? colorValue,
  }) {
    final nextCoaches =
        coaches != null ? normalizeCoachList(coaches) : this.coaches;
    return ClubModel(
      id: id,
      name: name ?? this.name,
      regionId: regionId ?? this.regionId,
      regionName: regionName ?? this.regionName,
      coaches: nextCoaches,
      coachEmails: coachEmailsOf(nextCoaches),
      coachEmail: coachEmail,
      coachName: coachName,
      coachUid: coachUid,
      usesLegacyCoachFields: usesLegacyCoachFields ?? this.usesLegacyCoachFields,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
    );
  }

  /// Ghi CLB mới: coaches/coachEmails, không ghi 3 trường cũ.
  Map<String, dynamic> toFirestore() => {
        'name': name,
        'regionId': regionId,
        'regionName': regionName,
        'coaches': coaches.map((c) => c.toMap()).toList(),
        'coachEmails': coachEmails,
        if (colorValue != null) 'colorValue': colorValue,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ClubModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

String _asString(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

DateTime _asDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return DateTime.fromMillisecondsSinceEpoch(0);
}

int? _asColorValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

List<ClubCoach> _parseCoaches(dynamic raw) {
  if (raw is! List) return const [];
  final result = <ClubCoach>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    result.add(ClubCoach(
      email: _asString(map['email']),
      name: _asString(map['name']),
    ));
  }
  return result;
}

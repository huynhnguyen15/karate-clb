import 'package:cloud_firestore/cloud_firestore.dart';

enum GuestTrainingPurpose {
  weightLoss('Giảm cân'),
  selfDefense('Tự vệ'),
  competition('Thi đấu'),
  fitness('Rèn luyện sức khỏe'),
  other('Khác');

  final String label;
  const GuestTrainingPurpose(this.label);

  static GuestTrainingPurpose fromString(String v) =>
      GuestTrainingPurpose.values.firstWhere(
        (e) => e.name == v,
        orElse: () => GuestTrainingPurpose.other,
      );

  static GuestTrainingPurpose? tryFrom(dynamic v) {
    final raw = v?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return fromString(raw);
  }
}

enum GuestTrainingExperience {
  lessThan6m('Dưới 6 tháng'),
  sixMonths('6 tháng'),
  oneYear('1 năm'),
  threeYears('3 năm'),
  moreThan3y('Trên 3 năm');

  final String label;
  const GuestTrainingExperience(this.label);

  static GuestTrainingExperience fromString(String v) =>
      GuestTrainingExperience.values.firstWhere(
        (e) => e.name == v,
        orElse: () => GuestTrainingExperience.lessThan6m,
      );

  static GuestTrainingExperience? tryFrom(dynamic v) {
    final raw = v?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return fromString(raw);
  }
}

class GuestUserModel {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String address;
  final String visa;
  final DateTime visaExpiredDate;
  final GuestTrainingPurpose? trainingPurpose;
  final GuestTrainingExperience? trainingExperience;
  final String role;
  final DateTime createdAt;
  final String? clubId;
  final String? clubName;
  final String? regionId;
  final String? regionName;

  const GuestUserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phoneNumber = '',
    required this.address,
    required this.visa,
    required this.visaExpiredDate,
    this.trainingPurpose,
    this.trainingExperience,
    this.role = 'member_user',
    required this.createdAt,
    this.clubId,
    this.clubName,
    this.regionId,
    this.regionName,
  });

  factory GuestUserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return GuestUserModel(
      id: doc.id,
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String? ?? '',
      address: data['address'] as String? ?? '',
      visa: data['visa'] as String? ?? '',
      visaExpiredDate:
          (data['visaExpiredDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      trainingPurpose: GuestTrainingPurpose.tryFrom(data['trainingPurpose']),
      trainingExperience:
          GuestTrainingExperience.tryFrom(data['trainingExperience']),
      role: data['role'] as String? ?? 'member_user',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      clubId: data['clubId'] as String?,
      clubName: data['clubName'] as String?,
      regionId: data['regionId'] as String?,
      regionName: data['regionName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'fullName': fullName,
        'email': email,
        'phoneNumber': phoneNumber,
        'address': address,
        'visa': visa,
        'visaExpiredDate': Timestamp.fromDate(visaExpiredDate),
        if (trainingPurpose != null) 'trainingPurpose': trainingPurpose!.name,
        if (trainingExperience != null)
          'trainingExperience': trainingExperience!.name,
        'role': role,
        'createdAt': Timestamp.fromDate(createdAt),
        if (clubId != null) 'clubId': clubId,
        if (clubName != null) 'clubName': clubName,
        if (regionId != null) 'regionId': regionId,
        if (regionName != null) 'regionName': regionName,
      };
}

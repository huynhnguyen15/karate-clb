import 'package:cloud_firestore/cloud_firestore.dart';

// Mục đích tập luyện (FR-01)
enum TrainingPurpose {
  fitness('Tập thể thao / giữ sức khỏe'),
  competition('Thi đấu / nâng cấp đai'),
  selfDefense('Tự vệ'),
  kids('Trẻ em học kỷ luật'),
  other('Khác');

  final String label;
  const TrainingPurpose(this.label);

  static TrainingPurpose fromString(String v) =>
      TrainingPurpose.values.firstWhere((e) => e.name == v,
          orElse: () => TrainingPurpose.other);

  static TrainingPurpose? tryFrom(dynamic v) {
    final raw = v?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return fromString(raw);
  }
}

// Thời gian đã tập luyện (FR-01)
enum TrainingDuration {
  none('Chưa từng tập'),
  lessThan6m('Dưới 6 tháng'),
  sixTo12m('6 tháng – 1 năm'),
  oneToThreeY('1 – 3 năm'),
  moreThanThreeY('Trên 3 năm');

  final String label;
  const TrainingDuration(this.label);

  static TrainingDuration fromString(String v) =>
      TrainingDuration.values.firstWhere((e) => e.name == v,
          orElse: () => TrainingDuration.none);

  static TrainingDuration? tryFrom(dynamic v) {
    final raw = v?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    return fromString(raw);
  }
}

class RegistrationModel {
  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String address;
  final DateTime visaExpiry;
  final TrainingPurpose? trainingPurpose;
  final TrainingDuration? trainingDuration;
  final DateTime createdAt;
  final String status;
  final String? clubId;
  final String? clubName;

  const RegistrationModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone = '',
    required this.address,
    required this.visaExpiry,
    this.trainingPurpose,
    this.trainingDuration,
    required this.createdAt,
    this.status = 'pending',
    this.clubId,
    this.clubName,
  });

  bool get isVisaExpired => visaExpiry.isBefore(DateTime.now());

  bool get isVisaExpiringSoon =>
      visaExpiry.isBefore(DateTime.now().add(const Duration(days: 30)));

  bool get isApproved => status == 'approved';

  RegistrationModel copyWith({String? status}) {
    return RegistrationModel(
      id: id,
      fullName: fullName,
      email: email,
      phone: phone,
      address: address,
      visaExpiry: visaExpiry,
      trainingPurpose: trainingPurpose,
      trainingDuration: trainingDuration,
      createdAt: createdAt,
      status: status ?? this.status,
      clubId: clubId,
      clubName: clubName,
    );
  }

  factory RegistrationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RegistrationModel(
      id: doc.id,
      fullName: data['fullName'] as String,
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      address: data['address'] as String,
      visaExpiry: (data['visaExpiry'] as Timestamp).toDate(),
      trainingPurpose: TrainingPurpose.tryFrom(data['trainingPurpose']),
      trainingDuration: TrainingDuration.tryFrom(data['trainingDuration']),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      status: (data['status'] as String?) ?? 'pending',
      clubId: data['clubId'] as String?,
      clubName: data['clubName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'address': address,
        'visaExpiry': Timestamp.fromDate(visaExpiry),
        if (trainingPurpose != null) 'trainingPurpose': trainingPurpose!.name,
        if (trainingDuration != null)
          'trainingDuration': trainingDuration!.name,
        'createdAt': Timestamp.fromDate(createdAt),
        'status': status,
        if (clubId != null) 'clubId': clubId,
        if (clubName != null) 'clubName': clubName,
      };
}

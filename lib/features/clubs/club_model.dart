import 'package:cloud_firestore/cloud_firestore.dart';

class ClubModel {
  final String id;
  final String name;
  final String regionId;
  final String regionName;
  final String coachEmail;
  final String coachName;
  final String coachUid;
  final DateTime createdAt;

  const ClubModel({
    required this.id,
    required this.name,
    required this.regionId,
    required this.regionName,
    required this.coachEmail,
    required this.coachName,
    required this.coachUid,
    required this.createdAt,
  });

  factory ClubModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClubModel(
      id: doc.id,
      name: data['name'] as String,
      regionId: data['regionId'] as String,
      regionName: data['regionName'] as String,
      coachEmail: data['coachEmail'] as String,
      coachName: data['coachName'] as String,
      coachUid: data['coachUid'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  ClubModel copyWith({
    String? name,
    String? regionId,
    String? regionName,
    String? coachName,
  }) {
    return ClubModel(
      id: id,
      name: name ?? this.name,
      regionId: regionId ?? this.regionId,
      regionName: regionName ?? this.regionName,
      coachEmail: coachEmail,
      coachName: coachName ?? this.coachName,
      coachUid: coachUid,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'regionId': regionId,
        'regionName': regionName,
        'coachEmail': coachEmail,
        'coachName': coachName,
        'coachUid': coachUid,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ClubModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

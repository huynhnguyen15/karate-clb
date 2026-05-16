import 'package:cloud_firestore/cloud_firestore.dart';

class ClubMemberModel {
  final String id;
  final String clubId;
  final String clubName;
  final String regionId;
  final String regionName;
  final String userId;
  final String memberName;
  final String memberEmail;
  final String status; // 'pending' | 'active'
  final DateTime joinedAt;

  const ClubMemberModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.regionId,
    required this.regionName,
    required this.userId,
    required this.memberName,
    required this.memberEmail,
    this.status = 'pending',
    required this.joinedAt,
  });

  factory ClubMemberModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClubMemberModel(
      id: doc.id,
      clubId: (data['clubId'] as String?) ?? '',
      clubName: (data['clubName'] as String?) ?? '',
      regionId: (data['regionId'] as String?) ?? '',
      regionName: (data['regionName'] as String?) ?? '',
      userId: (data['userId'] as String?) ?? '',
      memberName: (data['memberName'] as String?) ?? '',
      memberEmail: (data['memberEmail'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'pending',
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'clubId': clubId,
        'clubName': clubName,
        'regionId': regionId,
        'regionName': regionName,
        'userId': userId,
        'memberName': memberName,
        'memberEmail': memberEmail,
        'status': status,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };
}

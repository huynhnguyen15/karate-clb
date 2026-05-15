import 'package:cloud_firestore/cloud_firestore.dart';

class GuestScheduleModel {
  final String id;
  final String title;
  final String clubId;
  final String clubName;
  final String regionId;
  final String regionName;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String description;
  final bool isPublic;

  const GuestScheduleModel({
    required this.id,
    required this.title,
    required this.clubId,
    required this.clubName,
    required this.regionId,
    required this.regionName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.description,
    required this.isPublic,
  });

  factory GuestScheduleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GuestScheduleModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      clubId: data['clubId'] as String? ?? '',
      clubName: data['clubName'] as String? ?? '',
      regionId: data['regionId'] as String? ?? '',
      regionName: data['regionName'] as String? ?? '',
      date: (data['date'] as Timestamp).toDate(),
      startTime: data['startTime'] as String? ?? '',
      endTime: data['endTime'] as String? ?? '',
      description: data['description'] as String? ?? '',
      isPublic: data['isPublic'] as bool? ?? false,
    );
  }
}

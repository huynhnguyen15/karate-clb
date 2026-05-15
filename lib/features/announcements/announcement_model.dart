import 'package:cloud_firestore/cloud_firestore.dart';

class AnnouncementModel {
  final String id;
  final String title;
  final String body;
  final List<String> groupIds; // ['all'] hoặc specific group IDs
  final DateTime createdAt;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.body,
    required this.groupIds,
    required this.createdAt,
  });

  bool get isForAll => groupIds.contains('all');

  factory AnnouncementModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AnnouncementModel(
      id: doc.id,
      title: data['title'] as String,
      body: data['body'] as String,
      groupIds: List<String>.from(data['groupIds'] as List? ?? ['all']),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'body': body,
        'groupIds': groupIds,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

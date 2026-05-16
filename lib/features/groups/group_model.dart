import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class GroupModel {
  final String id;
  final String name;
  final int colorValue;
  final DateTime createdAt;
  final List<String> memberIds;
  final String? clubId;

  const GroupModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.createdAt,
    this.memberIds = const [],
    this.clubId,
  });

  Color get color => Color(colorValue);

  Color get textColor =>
      color.computeLuminance() > 0.4 ? Colors.black87 : Colors.white;

  GroupModel copyWith({List<String>? memberIds, String? clubId}) {
    return GroupModel(
      id: id,
      name: name,
      colorValue: colorValue,
      createdAt: createdAt,
      memberIds: memberIds ?? this.memberIds,
      clubId: clubId ?? this.clubId,
    );
  }

  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupModel(
      id: doc.id,
      name: data['name'] as String,
      colorValue: data['colorValue'] as int,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      memberIds: List<String>.from(data['memberIds'] as List? ?? []),
      clubId: data['clubId'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'colorValue': colorValue,
        'createdAt': Timestamp.fromDate(createdAt),
        'memberIds': memberIds,
        if (clubId != null) 'clubId': clubId,
      };
}

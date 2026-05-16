import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SessionModel {
  final String id;
  final String title;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String location;
  final String notes;
  final String clubName;
  final int clubColorValue;
  final List<String> groupIds; // ['all'] hoặc specific group IDs
  final String? clubId;
  final String? regionId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SessionModel({
    required this.id,
    required this.title,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.location,
    required this.notes,
    required this.clubName,
    required this.clubColorValue,
    required this.groupIds,
    this.clubId,
    this.regionId,
    required this.createdAt,
    required this.updatedAt,
  });

  Color get clubColor => Color(clubColorValue);

  // Text màu trắng hoặc đen tùy độ sáng background
  Color get clubTextColor {
    final luminance = clubColor.computeLuminance();
    return luminance > 0.4 ? Colors.black87 : Colors.white;
  }

  factory SessionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SessionModel(
      id: doc.id,
      title: data['title'] as String,
      date: (data['date'] as Timestamp).toDate(),
      startTime: data['startTime'] as String,
      endTime: data['endTime'] as String,
      location: data['location'] as String,
      notes: data['notes'] as String? ?? '',
      clubName: data['clubName'] as String? ?? '',
      clubColorValue: data['clubColorValue'] as int? ?? 0xFF1565C0,
      groupIds: List<String>.from(data['groupIds'] as List? ?? ['all']),
      clubId: data['clubId'] as String?,
      regionId: data['regionId'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'date': Timestamp.fromDate(date),
        'startTime': startTime,
        'endTime': endTime,
        'location': location,
        'notes': notes,
        'clubName': clubName,
        'clubColorValue': clubColorValue,
        'groupIds': groupIds,
        if (clubId != null) 'clubId': clubId,
        if (regionId != null) 'regionId': regionId,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  SessionModel copyWith({
    String? title,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? location,
    String? notes,
    String? clubName,
    int? clubColorValue,
    List<String>? groupIds,
    String? clubId,
    String? regionId,
  }) {
    return SessionModel(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      clubName: clubName ?? this.clubName,
      clubColorValue: clubColorValue ?? this.clubColorValue,
      groupIds: groupIds ?? this.groupIds,
      clubId: clubId ?? this.clubId,
      regionId: regionId ?? this.regionId,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
